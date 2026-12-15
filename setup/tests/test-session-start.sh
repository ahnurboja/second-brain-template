#!/usr/bin/env bash
#
# Tests for setup/hooks/second-brain-session-start.sh. Run: ./setup/tests/test-session-start.sh

set -uo pipefail

HOOK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../hooks" && pwd)/second-brain-session-start.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FAILED=0

run_hook() { # $1: TODO.md contents, $2: now
  mkdir -p "$WORK/vault"
  printf '%s\n' "$1" > "$WORK/vault/TODO.md"
  SECOND_BRAIN_VAULT="$WORK/vault" SECOND_BRAIN_NOW="$2" SECOND_BRAIN_NO_PULL=1 bash "$HOOK"
}

check() { # $1: name, $2: expected, $3: actual
  if [ "$2" == "$3" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1"; echo "  expected: $2" | head -20; echo "  actual:   $3" | head -20
    FAILED=1
  fi
}

reminders_of() { sed -n '/^- \[ \]/p'; }

TODO_MD='# TODO

## Reminders

- [ ] (from 2026-10-05) yesterday
- [ ] (from 2026-10-06) today
- [ ] (2026-10-06) today, without "from"
- [ ] (from 2026-10-06 09:00) this morning
- [ ] (from 2026-10-06 10:30) this minute
- [ ] (from 2026-10-06 18:00) this evening
- [ ] (from 2026-10-07) tomorrow
- [ ] (only when at the desk) conditional
- [ ] undated
- [x] (from 2026-10-01) done already

### A subheading does not end the section

- [ ] under the subheading

## Inbox

- [ ] not a reminder'

check "due: past, today, this morning, this minute, conditional, undated; not tomorrow or this evening" \
"- [ ] (from 2026-10-05) yesterday
- [ ] (from 2026-10-06) today
- [ ] (2026-10-06) today, without \"from\"
- [ ] (from 2026-10-06 09:00) this morning
- [ ] (from 2026-10-06 10:30) this minute
- [ ] (only when at the desk) conditional
- [ ] undated
- [ ] under the subheading" \
"$(run_hook "$TODO_MD" "2026-10-06 10:30" | reminders_of)"

check "items inside an HTML comment are not reminders" \
"- [ ] (from 2026-01-02) real" \
"$(run_hook '## Reminders

<!-- Example:
- [ ] (from 2026-01-01) commented out
-->
<!-- - [ ] (from 2026-01-01) one-line comment -->
- [ ] (from 2026-01-02) real' "2026-10-06 10:30" | reminders_of)"

check "the first line is the date line" \
"Current date and time: 2026-10-06 10:30" \
"$(run_hook "$TODO_MD" "2026-10-06 10:30" | head -1)"

check "the date line alone when nothing is due" \
"Current date and time: 2026-10-06 10:30" \
"$(run_hook '## Reminders

- [ ] (from 2027-01-01) next year
- [x] done' "2026-10-06 10:30")"

check "the date line alone when there is no Reminders section" \
"Current date and time: 2026-10-06 10:30" \
"$(run_hook '## Inbox

- [ ] a task' "2026-10-06 10:30")"

rm -f "$WORK/vault/TODO.md"
check "the date line alone when there is no TODO.md" \
"Current date and time: 2026-10-06 10:30" \
"$(SECOND_BRAIN_VAULT="$WORK/vault" SECOND_BRAIN_NOW="2026-10-06 10:30" SECOND_BRAIN_NO_PULL=1 bash "$HOOK")"

check "a pull that fails (no remote) is silent" \
"Current date and time: 2026-10-06 10:30" \
"$(git init -q "$WORK/vault" && SECOND_BRAIN_VAULT="$WORK/vault" SECOND_BRAIN_NOW="2026-10-06 10:30" bash "$HOOK" 2>&1)"

exit $FAILED
