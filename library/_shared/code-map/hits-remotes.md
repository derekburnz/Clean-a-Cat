**If you change `games/clean-a-cat/src/shared/Remotes.luau`:** it is the one list of RemoteEvent names, client to server and server to client. `games/clean-a-cat/src/server/Services/NetService.luau` makes them at start and is the only place a client call comes in.
**Hits** (change or rerun with it):
- The handler. `NetService.on` and `NetService.fire` refuse a name that is not listed, so a new name comes with its `NetService.on` call in the service that owns it, with a rate limit and a check of every argument (`.claude/skills/remote-security-checklist/SKILL.md`), and with the comment beside the name that says the arguments and what the server checks.
- Specs that look a remote's name up here, one per rules module that names its remote (for example `games/clean-a-cat/tests/specs/PlusRules.spec.luau`): a renamed remote is renamed in both.
- The cloud checks that build every listed remote: `games/clean-a-cat/tools/cloudcheck/ringcheck.luau` and `games/clean-a-cat/tools/cloudcheck/buildercheck.luau` (`games/clean-a-cat/tools/prepush.sh` runs the ring check every time and the builder check when builder files change or with `--full`).
- The claim rule. A feature PR only adds its own lines; any other change is its own small PR with a "Claim work" issue (`.github/ISSUE_TEMPLATE/claim.yml`), and newest main is merged right before review (`library/vault/recurring/merge-conflicts-hot-files.md`).
**Does not hit** (do not open these for it):
- `games/clean-a-cat/default.project.json` or Studio: no instance is made by hand, NetService creates the folder.
- `games/clean-a-cat/src/shared/SaveSchema.luau`: a remote stores nothing. And rate limits are not in this file: they are the `limit` of each `NetService.on` call.
