# Decisions, one file each

Since 2026-12-28 (issue 4808) each new decision is a file of its own in this folder. The older ones are in [decisions.md](../decisions.md), which takes no new entries. Why: nearly every pull request added a line at the end of that one file, so each merge made the next pull request conflict and run its checks again.

- **Name:** `<date>-<issue>-<key>.md`, for example `2026-12-28-4808-one-file-each.md`. The key is the switch, or two or three words. The date is the day of the decision, so the folder lists oldest first.
- **Holds** one entry, the same line as before: `YYYY-MM-DD: (issue N, switch key) <decision>. Why: <reason>. Picks made by the thread: <picks>. Template: yes or no`. Add who decided, with Derek's words when they are his.
- **`Template: yes`** means it belongs in the open source game template too. Write such an entry so it reads for any game.
- **Proposed:** a note for another area, or a call that is not made yet, starts `YYYY-MM-DD: Proposed for <area>:`.
- **Never rewrite an old one.** When a decision changes, add a new file that names the one it replaces.

Newest: `ls docs/decisions | tail`. Search both: `grep -rn <word> docs/decisions.md docs/decisions/`.
