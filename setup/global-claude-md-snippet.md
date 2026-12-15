<!--
Paste this section into your global ~/.claude/CLAUDE.md.

It is what makes Claude reach for the second-brain in sessions that have
nothing to do with the vault — a coding session in another repo, a question
about a restaurant, anything. Outside the vault, the SessionStart hook only
injects the date and the due reminders; this section is the only standing
instruction to search before answering, and to read the capture rules before
writing a note.
-->

## Second Brain

A personal knowledge base lives at `~/second-brain/` — plain Markdown files for capturing reusable knowledge across sessions. A SessionStart hook injects the current date/time and the open TODO reminders that are due (a `(from …)` reminder is left out until its date); it does not inject the rules files.

**Call it the second-brain, never "the vault."** It's just files on disk; Obsidian is one way to view them, VS Code is another. The tool isn't the thing.

**When to use it:** Search the second-brain before answering from general knowledge. Write notes when you learn something the user would otherwise have to repeat in a future session.

**When a note needs the user to read it, open it in Obsidian for them.** The test is whether the next step waits on them reading it: a draft for their approval, a note laying out options for them to decide between, or a note they asked to see. **Don't open notes you wrote as a side effect of other work** — research findings, a status update, a captured fact, a TODO line; mention the path and leave it at that. Run `open "obsidian://open?vault=second-brain&file=<path relative to ~/second-brain, without .md, URL-encoded>"` (on Linux, `xdg-open`), and give the path in the reply too.

**How it works:** Working inside `~/second-brain/`, its `CLAUDE.md` and `.claude/rules/` (`capture.md`, `todo.md`) are auto-loaded and carry the full querying and writing conventions. Outside it, none of that loads — this section is all you get, so read `~/second-brain/.claude/rules/capture.md` before writing or updating a note from another repo.

### TODO workflow

`~/second-brain/TODO.md` is a running personal task list — checkboxes, any kind of task, not just project work. It's a working part of every session:

- **Add proactively.** When an actionable task surfaces — stated directly, or falling out as a side effect of other work — add it as a `- [ ] ...` line. Keep it to one short sentence; put any real detail in its own note and link it with `[[wikilink]]`.
- **Check it during relevant work.** At the start of a task, glance at TODO.md for open items related to what's being worked on.
- **Close the loop.** Mark items `- [x]` in place when done, rather than deleting them.

Full rules: `~/second-brain/.claude/rules/todo.md` (auto-loaded inside the second-brain, same as `capture.md`).
