# Second Brain

A personal knowledge base made of plain Markdown files, maintained by [Claude Code](https://claude.com/claude-code) and browsable in [Obsidian](https://obsidian.md).

This repo is the **template**: the folder structure, the conventions Claude follows, and the machine setup that lives outside the vault. It contains no notes — clone it, run the installer, and start capturing.

## The idea

Most note systems fail because writing notes is work and finding them later is more work. This one inverts the effort: **Claude is the primary author.** You have a conversation; Claude decides what was worth keeping, writes it as a linked note, and searches those notes before answering you next time. You read and browse.

That's the **LLM-Wiki pattern**. Three rules make it work:

- **Search before answering.** Every session, in every repo, Claude looks here first and cites what it finds — so a thing you explained once doesn't get re-derived from scratch a month later.
- **Capture what isn't discoverable.** The bar is *"could Claude have found this anywhere other than by being told?"* Decisions and their rationale, solved problems and their diagnosis, your preferences and setup, the people around you. Not routine operations, not anything already in the code.
- **Link directly.** Two notes are linked when one actually involves the other, and a link always points at a note that exists. The value compounds — each new note makes the existing ones more findable — but only if a link means something, so there's no padding a note with links to its neighbours' neighbours.

Every note opens with a short `## For future Claude` summary, so a later session can scan fifty notes and read only the ones that matter.

There's no `index.md` and no `log.md`. Git history is the audit trail; `git log` and `grep` are the navigation.

## What's in here

```
.
├── .claude/
│   ├── CLAUDE.md              # The conventions Claude follows inside the vault
│   └── rules/
│       ├── capture.md         # When and how to capture, and when to promote to a new note
│       └── todo.md            # How the TODO list and its reminders are worked
├── .obsidian/                 # Obsidian config: plugins, graph and sidebar colours by folder
├── setup/
│   ├── install.sh             # Wires the vault into Claude Code
│   ├── settings.snippet.json  # What install.sh merges, if you'd rather do it by hand
│   ├── global-claude-md-snippet.md  # Section to paste into ~/.claude/CLAUDE.md
│   ├── hooks/
│   │   ├── second-brain-session-start.sh  # SessionStart: date + the reminders due now
│   │   └── second-brain-autocommit.sh     # SessionEnd: commits and pushes your notes
│   └── tests/
│       └── test-session-start.sh          # Tests for the reminders hook
├── .gitattributes             # TODO.md merges by union, so two machines never conflict
├── TODO.md                    # Running task list, with a Reminders section
├── career/  people/  projects/  research/  topics/  travel/
└── README.md
```

## Setup

### Prerequisites

- [Claude Code](https://claude.com/claude-code)
- `git`, `jq` (`brew install jq`), and `timeout` (built into Linux and current macOS; on older macOS, `brew install coreutils`)
- The [GitHub CLI](https://cli.github.com) (`gh`), for creating your private repo in step 1. Any private Git remote works instead.
- [Obsidian](https://obsidian.md) — optional; the notes are plain Markdown and read fine in any editor

### 1. Clone it as your vault

```bash
git clone https://github.com/YOUR-USERNAME/second-brain-template.git ~/second-brain
cd ~/second-brain
rm -rf .git && git init && git add -A && git commit -m "Initial vault"
```

The `rm -rf .git` matters: you want your own history, not the template's, and you do **not** want to accidentally push personal notes back to the template's remote.

Then create your own **private** repo and point at it:

```bash
gh repo create second-brain --private --source=. --remote=origin --push
```

> Keep it private. Even with the privacy rules in `.claude/CLAUDE.md`, this fills up with your decisions, your finances, your people. Treat it like a journal.

### 2. Wire it into Claude Code

```bash
./setup/install.sh
```

That does two things:

- copies `second-brain-session-start.sh` and `second-brain-autocommit.sh` into `~/.claude/hooks/`
- merges the second-brain permissions and hooks into `~/.claude/settings.json` (backing up the old one first)

It's safe to re-run — it detects entries it already added and leaves them alone. If you installed an earlier version of this template, re-running it replaces the old SessionStart entry (the one that injected the rules and the whole TODO.md) with the reminders hook. `DRY_RUN=1 ./setup/install.sh` prints the merged settings without writing. A vault somewhere other than `~/second-brain` works too: `VAULT=~/notes ./setup/install.sh`.

To do it by hand instead, merge `setup/settings.snippet.json` into `~/.claude/settings.json` yourself (replacing `/Users/YOU` with your home directory) and copy both hooks across.

### 3. Add the global instruction

Paste the section from [`setup/global-claude-md-snippet.md`](setup/global-claude-md-snippet.md) into your global `~/.claude/CLAUDE.md`.

This is the step people skip, and it's the one that makes the system work outside the vault. The vault's own rules only load in sessions started inside it, and the hook only adds the date and your reminders. Without this section, nothing tells Claude to *search the second-brain before answering*, or to read the capture rules before writing a note, while you're deep in some unrelated repo.

If your vault isn't at `~/second-brain`, change the paths in the section to match, and the `vault=second-brain` in its Obsidian link to your vault's folder name.

### 4. Open it in Obsidian (optional)

Obsidian → *Open folder as vault* → `~/second-brain`. The `.obsidian/` config here turns on backlinks, the graph, and the tag pane, and colours each top-level folder the same in the graph and the file sidebar (the sidebar colours come from the `folder-colours` CSS snippet). Obsidian's own local state (`workspace.json`) is gitignored.

When Claude writes a note you need to read before the next step, such as a draft for your approval or options to decide between, it opens the note in Obsidian for you.

### 5. Restart Claude Code

Hooks load at session start. Open a new session and check the top of it: you should see the date, and any reminders that are due. You can run the hook on its own to see the same thing: `~/.claude/hooks/second-brain-session-start.sh`.

## How the pieces fit

Three layers, each doing one job:

| Layer | Lives in | Loaded when | Job |
|---|---|---|---|
| Global instruction | `~/.claude/CLAUDE.md` | Every session | Tells Claude the second-brain exists and to search it first |
| Reminders hook | `~/.claude/hooks/second-brain-session-start.sh` | Every session, at SessionStart | The date, and the TODO reminders due now; not-yet-due ones are left out |
| Vault conventions | `<vault>/.claude/CLAUDE.md` and `.claude/rules/*.md` | Sessions started inside the vault | Note types, frontmatter, folder rules, privacy policy, the capture bar, the TODO workflow |

Outside the vault, the rules files don't load. The global instruction tells Claude to read `capture.md` before it writes a note from another repo. The point is to keep every session's context small: a long TODO list and two rules files in every coding session cost tokens and attention, and reminders that weren't due yet tended to get mentioned anyway.

The reminders hook also fast-forwards the vault first (`git pull --ff-only`, silent on failure), so a reminder added from your phone or another machine shows up.

Plus one hook at the other end: **SessionEnd autocommit**. When a session ends, if the vault has uncommitted changes, a Claude Haiku one-shot writes a commit subject from the diff, and the script commits, rebases onto anything another machine pushed, and pushes. You never think about committing notes. If the rebase hits a conflict, it backs out and leaves the commit local for you to sort out.

```
                    ┌──────────────────────────────────────┐
   SessionStart ───►│  pull → date + reminders due now     │
                    └──────────────────────────────────────┘
                                     │
                        ... your session happens ...
                                     │
                    ┌──────────────────────────────────────┐
   SessionEnd   ───►│  diff → Haiku writes subject → push  │
                    └──────────────────────────────────────┘
```

Run the reminders hook's tests with `./setup/tests/test-session-start.sh`, or see what it would inject on a given day:

```bash
SECOND_BRAIN_NOW="2027-03-01 09:00" SECOND_BRAIN_NO_PULL=1 ~/.claude/hooks/second-brain-session-start.sh
```

Test the autocommit hook without it committing anything:

```bash
SECOND_BRAIN_AUTOCOMMIT_DRY_RUN=1 ~/.claude/hooks/second-brain-autocommit.sh
```

## The folders

| Folder | For |
|---|---|
| `topics/` | Permanent notes — concepts, sources, MOCs, decisions. The bulk of the vault. |
| `people/` | Individuals, and named groups (a friend group, a team). |
| `projects/` | Ongoing work — *doing* something. Goals, status, decisions. |
| `research/` | Investigating a question. Projects link to research rather than embedding it. |
| `career/` | Job, employer, team, work tech. |
| `travel/` | Travel logs, one folder per year. |

Rename or drop any of them — just update the folder table at the bottom of `.claude/CLAUDE.md` to match, since that's what Claude files new notes against. Adding a folder works the same way; to colour it too, add it to `colorGroups` in `.obsidian/graph.json` and to `.obsidian/snippets/folder-colours.css`.

## A note on other people's privacy

`.claude/CLAUDE.md` carries a privacy policy for `people/` notes, and it's the part worth reading before you start. In short: every person note is tagged `close` or `contact`; close people get contact details, relation, birthday, and shared context and *nothing else* — no personal details, opinions, or struggles, even if they come up in conversation. Claude asks before writing any note about anyone but you.

Notes about other people are the part of a system like this that can actually hurt someone. The default is deliberately conservative; loosen it knowingly if you loosen it at all.

## Using it

Mostly you don't do anything — you talk to Claude and the notes accumulate. What's worth knowing:

- **Ask it things.** "What did I decide about X?" searches the notes before answering.
- **`TODO.md` is live.** Tasks get added as they surface in conversation and ticked off in place (`- [x]`, not deleted).
- **Reminders come first.** The `## Reminders` section at the top of `TODO.md` is raised at the start of every session, before your request, once each. A reminder can be gated: `- [ ] (from 2027-03-01) Ask how the trial went` stays invisible until that date (the hook doesn't even show it to Claude), and `(from 2027-03-01 18:00)` until that minute. Anything else in the brackets, like `(only when at the desk)`, is a condition Claude judges. When nothing is due, Claude says nothing about reminders at all. When Claude writes an open item into a note that waits on a date or event, it adds a reminder for it at the same time.
- **Notes stay atomic.** A list whose entries grow details (an address, a verdict) gets split into one note per entry; a big addition to a note with its own reasoning becomes its own note, linked from the parent. Links are direct only — no linking A to C just because both link to B.
- **Commit history is the index.** `git log --oneline` reads as a log of what you learned and when.
- **Lint now and then.** Ask Claude to lint the second-brain: it fixes broken links, finds orphan notes and missing frontmatter, and lists the largest notes, which are usually ones that should be split.
- **Prune.** Claude proposes; you delete. Nothing here is precious.

### On more than one machine

Clone your private vault repo on each machine (at `~/second-brain`, or anywhere with `VAULT=` as in step 2), then run steps 2, 3 and 5 there. Each session starts by fast-forwarding the vault and ends by rebasing and pushing, so the machines stay in step. `TODO.md` merges by union (`.gitattributes`), so tasks added on two machines at once both survive instead of conflicting. Prose notes still conflict normally; that's on purpose, as a union merge would garble them.

## Customizing

- **Your name.** `.claude/CLAUDE.md`, the rules files and the global snippet say "the user" — swap in your name so Claude addresses you directly.
- **The capture bar.** Too many notes, or too few? `capture.md` is where the threshold lives.
- **Autocommit model.** `MODEL` at the top of `second-brain-autocommit.sh` — Haiku is used because it's cheap and a commit subject is an easy job.
- **Turn autocommit off.** Delete the `SessionEnd` block from `~/.claude/settings.json`. Everything else keeps working; you just commit by hand.
- **Turn the start-of-session pull off.** Add `SECOND_BRAIN_NO_PULL=1 ` before the SessionStart command in `~/.claude/settings.json`.

## Removing it

```bash
rm ~/.claude/hooks/second-brain-session-start.sh ~/.claude/hooks/second-brain-autocommit.sh
```

Then delete the second-brain `permissions.allow` entries and the `SessionStart`/`SessionEnd` blocks from `~/.claude/settings.json`, and the Second Brain section from `~/.claude/CLAUDE.md`. Your notes are just Markdown files and stay readable with or without any of this.

## Acknowledgments

Built with [Obsidian](https://obsidian.md) and [Claude Code](https://claude.com/claude-code). The LLM-Wiki pattern this follows was popularized by [Andrej Karpathy](https://github.com/karpathy).
