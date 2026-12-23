**If you change `games/clean-a-cat/src/shared/LiveFlags.luau` or a file in `games/clean-a-cat/src/shared/LiveFlagSwitches/`:** these are the live on and off switches. `games/clean-a-cat/src/server/Services/LiveFlagService.luau` reads them from one DataStore entry a minute and copies each to an attribute the client reads.
**Hits** (change or rerun with it):
- A new switch is a new file (copy `games/clean-a-cat/src/shared/LiveFlagSwitches/exampleFeature.luau`), never a line in `LiveFlags.luau`: its lists are closed (issue 2246). `games/clean-a-cat/tools/vault-checks.sh` fails a PR that adds a key there, and a switch file with no go-live file in `docs/growth/go-live/` or no code-map line.
- The switch tools read the names straight from these files: `games/clean-a-cat/tools/opencloud/flags.sh`, `games/clean-a-cat/tools/opencloud/switch-list.sh`, `games/clean-a-cat/tools/cloudcheck/switch-list.mjs`, `.github/workflows/flags.yml`. Keep one key per line in the shape the file shows.
- Dev. A merged switch turns on in dev when its publish lands unless `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` holds it, and the UI gate's dev sizes then draw every scene with it on (`games/clean-a-cat/tools/cloudcheck/uigate-checks.mjs`): a new switch can redden old scenes there.
- About 400 files call `LiveFlags.isOn`: `isOn`, `resolve` and the attribute prefix keep their meaning. Spec: `games/clean-a-cat/tests/specs/LiveFlags.spec.luau`.
**Does not hit** (do not open these for it):
- Turning a switch on or off: that is a run of `.github/workflows/flags.yml`, not a code change (on live with the live push, `rules.md` section 5).
- `games/clean-a-cat/src/server/Services/DataService.luau`: the switches' store is not the players' saves.
