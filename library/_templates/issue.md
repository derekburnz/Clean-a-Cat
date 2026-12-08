# Issue body (how the coordinator writes a small task)

Every task is an issue on `derekburnz/Clean-a-Cat` in the shape of its "Task" form. A good issue is one PR of work for one fresh thread: one area label, one feature or one batch of tiny same-area fixes, done in a day. Filed through `gh api repos/derekburnz/Clean-a-Cat/issues -f title=... -F body=@file -f 'labels[]=<area>'`, the body uses the form's headings:

```
### What was asked
"<Derek's words>" (Derek, <date ET>)

### Area
<one of: ui, animation, gameplay, model, sound, vfx, store-art, tools, qa, design>

### Details and done when
- <what a player sees, or what file holds what>
- <switch name for a feature; "behind an off switch" if it touches the first session>
- Out of scope: <what the thread must not do here>
- Tiny fixes in this batch (same area only): [ ] <fix 1>  [ ] <fix 2>

### Where it stands
<new | depends on #n | a spec exists at docs/design/clean-a-cat/...>

### Folders and files
<paths, Config keys, numbers looked up from Config or tuning.md>
```

Title: a verb and the thing in Derek's words ("Fix bubble button on small phones"). Labels: the one area label; add `launch-blocker` when it blocks launch and `needs-owner` only when it truly waits on Derek.

Split it when it needs two area labels, two PRs, a spec first (file a `design` issue and write "depends on" in the build issue), or a file another open issue also changes. Work on a shared file (`Services/DataService.luau`, `src/shared/SaveSchema.luau`, `Remotes.luau`, the design document) or multi-PR work also gets a "Claim work" issue first (game `CLAUDE.md` rule 15).
