---
name: versions-line
description: The one line on dev, live and Studio versions (issue 4247, PR 4267): how to run, traps
---
- Command: `bash games/clean-a-cat/tools/opencloud/versions.sh` (read only, about a minute; `--last-compare` about 10 s, `--line` only the line). First line goes in the post to Derek after every live push. On main once PR 4267 merges.
- Where it reads: dev from the artifact dev-publish-<sha>; live from the build job log of the newest publish.yml run that has the "Give live Use permission" job (hand runs show main's tip as head sha); switches from one flags.yml compare run it starts itself.
- Studio: the PC is never read. It uses the newest note left with `--record-studio <sha> [--at <UTC>]`, a comment by derekburnz on issue 4247 (closed issues still take comments), and prints the note's age. Sync-Agent notes the commit each time the PC clone moves. First note: 5980b238 at 2026-12-24T01:35Z, taken from project memory, not from the PC.
- "Same version" compares game files (check-inputs.sh hash), so commits that differ only in documents count as the same.
- Switches on in dev only on purpose are listed in tools/opencloud/dev-only-switches.txt (starterAlways, ownerTest, figureWatch); anything else on in dev only shows as a gap (firstSure on 2026-12-24).
- Traps: mawk has no {40} interval in regex, use grep -E; cloud clones are shallow, the script deepens main until it reaches the live commit; its selftest (`--selftest`) is not wired into check.yml.
- Issue 4226 (ShopRevampInfoGoldenSponge off screen) closed 2026-12-24 with no change: already fixed by PR 4231, scene passes at all six dev sizes on main 37ede073.
