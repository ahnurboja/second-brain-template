#!/usr/bin/env bash
#
# Wire this second-brain into Claude Code.
#
# Installs the SessionStart reminders hook and the SessionEnd autocommit hook,
# and merges the second-brain entries into ~/.claude/settings.json
# (permissions + SessionStart/SessionEnd hooks). Safe to re-run: existing
# second-brain entries are detected and left alone. An older install's
# SessionStart entry (the one that cat'ed the rules and the whole TODO.md) is
# replaced by the reminders hook.
#
# Usage:
#   ./setup/install.sh              # vault is ~/second-brain
#   VAULT=~/notes ./setup/install.sh
#
# Set DRY_RUN=1 to print the merged settings without writing anything.

set -euo pipefail

VAULT="${VAULT:-$HOME/second-brain}"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
SETTINGS="$CLAUDE_DIR/settings.json"
HOOKS_DIR="$CLAUDE_DIR/hooks"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN="${DRY_RUN:-}"

command -v jq >/dev/null || { echo "error: jq is required (brew install jq)" >&2; exit 1; }

VAULT="${VAULT/#\~/$HOME}"
[ -d "$VAULT" ] || { echo "error: no vault at $VAULT — clone it there first, or set VAULT=" >&2; exit 1; }
[ -f "$VAULT/.claude/rules/capture.md" ] || { echo "error: $VAULT doesn't look like a second-brain (no .claude/rules/capture.md)" >&2; exit 1; }

# 1. The hooks.
mkdir -p "$HOOKS_DIR"
if [ -z "$DRY_RUN" ]; then
  for hook in second-brain-session-start.sh second-brain-autocommit.sh; do
    install -m 755 "$SCRIPT_DIR/hooks/$hook" "$HOOKS_DIR/$hook"
    echo "installed $HOOKS_DIR/$hook"
  done
fi

# 2. settings.json. Absolute paths for the permission rules, ~ for the hook
# commands (they run through a shell, and stay portable across machines).
mkdir -p "$CLAUDE_DIR"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Both hooks default to ~/second-brain; a vault elsewhere is passed in.
if [ "$VAULT" = "$HOME/second-brain" ]; then
  START_CMD="$HOOKS_DIR/second-brain-session-start.sh"
  END_CMD="$HOOKS_DIR/second-brain-autocommit.sh"
else
  START_CMD="SECOND_BRAIN_VAULT='$VAULT' $HOOKS_DIR/second-brain-session-start.sh"
  END_CMD="SECOND_BRAIN_AUTOCOMMIT_VAULT='$VAULT' $HOOKS_DIR/second-brain-autocommit.sh"
fi

MERGED="$(
  jq \
    --arg vault "$VAULT" \
    --arg start_cmd "$START_CMD" \
    --arg end_cmd "$END_CMD" '
    def has_sb($path; $needle):
      [getpath($path) // [] | .[]? | .hooks[]? | .command // ""]
      | any(contains($needle));

    .permissions.allow = (
      (.permissions.allow // []) + [
        "Read(//" + ($vault | ltrimstr("/")) + "/**)",
        "Edit(//" + ($vault | ltrimstr("/")) + "/**)",
        "Bash(git -C " + $vault + " *)",
        "Bash(cd " + $vault + " && git *)"
      ] | unique
    )
    # The old SessionStart entry injected the rules and the whole TODO.md.
    | if .hooks.SessionStart then
        .hooks.SessionStart |= map(select(
          [.hooks[]? | .command // ""] | any(contains("/.claude/rules/capture.md")) | not
        ))
      else . end
    | if has_sb(["hooks","SessionStart"]; "second-brain-session-start.sh") then .
      else .hooks.SessionStart = ((.hooks.SessionStart // []) + [{
        matcher: "",
        hooks: [{ type: "command", command: $start_cmd }]
      }]) end
    | if has_sb(["hooks","SessionEnd"]; "second-brain-autocommit.sh") then .
      else .hooks.SessionEnd = ((.hooks.SessionEnd // []) + [{
        matcher: "",
        hooks: [{
          type: "command",
          command: $end_cmd,
          timeout: 120,
          statusMessage: "Auto-committing second-brain notes"
        }]
      }]) end
  ' "$SETTINGS"
)"

if [ -n "$DRY_RUN" ]; then
  echo "--- would write $SETTINGS ---"
  printf '%s\n' "$MERGED"
  exit 0
fi

cp "$SETTINGS" "$SETTINGS.bak.$(date +%Y%m%d%H%M%S)"
printf '%s\n' "$MERGED" > "$SETTINGS"
echo "updated $SETTINGS (previous version saved alongside as .bak.*)"

cat <<EOF

One manual step left: paste the section from
  $SCRIPT_DIR/global-claude-md-snippet.md
into $CLAUDE_DIR/CLAUDE.md, so Claude reaches for the second-brain in sessions
outside the vault. Then start a new Claude Code session to load the hooks.
EOF
