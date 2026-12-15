#!/usr/bin/env bash
#
# SessionStart hook: the current date and time, plus the reminders in TODO.md
# that are due now.
#
# Reads the open items (`- [ ] ...`) under TODO.md's `## Reminders` heading and
# leaves out any whose `(from YYYY-MM-DD)` or `(from YYYY-MM-DD HH:MM)`
# constraint hasn't come yet, so Claude never sees a reminder early. A
# plain-English condition (`(only when at the desk)`) is passed through for
# Claude to judge. Items inside an HTML comment are ignored. With nothing
# due, only the date line is printed.
#
# First it fast-forwards the vault, so reminders added from another machine
# show up. That pull is silent: offline, diverged or unauthenticated, it gives
# up and the reminders come from the copy on disk.
#
# Environment:
#   SECOND_BRAIN_VAULT  vault path (default ~/second-brain)
#   SECOND_BRAIN_NOW    "YYYY-MM-DD HH:MM", to test against a fixed time
#   SECOND_BRAIN_NO_PULL=1  skip the git pull

set -uo pipefail

VAULT="${SECOND_BRAIN_VAULT:-$HOME/second-brain}"
TODO="$VAULT/TODO.md"

if [ -z "${SECOND_BRAIN_NO_PULL:-}" ] && [ -d "$VAULT/.git" ]; then
  GIT_TERMINAL_PROMPT=0 git -C "$VAULT" \
    -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 \
    pull --ff-only --autostash --quiet >/dev/null 2>&1 || true
fi

if [ -n "${SECOND_BRAIN_NOW:-}" ]; then
  NOW="$SECOND_BRAIN_NOW"
  WEEKDAY=""
else
  NOW="$(date '+%Y-%m-%d %H:%M')"
  WEEKDAY=" ($(date '+%A'))"
fi
echo "Current date and time: $NOW$WEEKDAY"

[ -f "$TODO" ] || exit 0

# Due reminders: open items in the Reminders section whose (from ...) date, or
# date and time, is not after now. Dates compare as strings because both sides
# are zero-padded ISO.
DUE="$(
  awk -v now="$NOW" '
    # Skip HTML comments, such as the commented-out example in a new TODO.md.
    in_comment {
      if (index($0, "-->")) in_comment = 0
      next
    }
    /^[ \t]*<!--/ {
      if (!index($0, "-->")) in_comment = 1
      next
    }
    /^##[ \t]/ {
      heading = $0
      sub(/^##[ \t]+/, "", heading)
      sub(/[ \t]+$/, "", heading)
      in_reminders = (heading == "Reminders")
      next
    }
    !in_reminders || !/^- \[ \][ \t]/ { next }
    {
      item = $0
      sub(/^- \[ \][ \t]+/, "", item)
      sub(/[ \t]+$/, "", $0)
      if (match(item, /^\((from[ \t]+)?[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]([ \t]+[0-9][0-9]:[0-9][0-9])?\)/)) {
        from = substr(item, 2, RLENGTH - 2)
        sub(/^from[ \t]+/, "", from)
        gsub(/[ \t]+/, " ", from)
        # A bare date is due from the start of that day.
        limit = (length(from) == 10) ? substr(now, 1, 10) : now
        if (from > limit) next
      }
      print $0
    }
  ' "$TODO"
)"

[ -n "$DUE" ] || exit 0

TODO_LABEL="${TODO/#$HOME/~}"
cat <<EOF

## Open reminders — from $TODO_LABEL

Raise each of these at the start of this session, before the actual request.
Reminders whose (from ...) date has not come yet were already left out, so
every one here is due. One with a plain-English condition in parentheses is
raised only when that condition is met; when it is not, say nothing at all
about it. See the todo rules for the full protocol. They are for the main
conversation: a subagent, which sees this context too, ignores them.

$DUE
EOF
