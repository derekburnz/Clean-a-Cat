---
name: save-safety-and-guards-2026-12
description: Save safety across old and new servers (last live build, fixture script, saveKeep, promotion-day rule) and the live-run guards merged 2026-12-01
metadata:
  type: project
  modified: 2026-12-01T17:45:21.009Z
---

Continues [[switches-2026-12-01]].

- Last build on live: commit aefda21e72ebf7bafd645d364b0172faf0bd9f56 (publish run 48174296894, 2026-12-08, live version 87, issue 2300). Check the publish runs before trusting this; it changes with each promotion.
- After every promotion to live, run `bash games/clean-a-cat/tools/live-save-fixture.sh <promoted sha>` and commit the fixture, so the SaveCompat spec tests against the build that is really live (issue 1447, PR 1480 merged 2026-12-01). The script prints a note when CrateRules.luau differs from the live build's: then check `renamed` and `RENAMED` are unchanged.
- Issue 1447 walk-through (2026-12-01): the build on live keeps new save fields, but erases entries it does not know: Cat Index stamps of new cats, window cats, running builds of new items, hotel stays with new cats. Fix is switch `saveKeep` (issue 1469, PR 1481 merged 2026-12-01, on in dev, server-start check passed with it on). It only protects from the first live build that has it on.
- **Promotion-day rule until then (proposed to Review-QA for issue 893, my interpretation not Derek's word):** switches that write new cats or new build items (`moreCats`, `buildCatalogue`) go on in live only when no older-version server is left.
- Guards merged 2026-12-01 (PR 1472, issue 1438): `publish`, `flags` (not `show`) and `restart-servers` on target live stop red unless input `owner_go_ahead` holds Derek's own words. A git pre-push hook (installed by prepush.sh) refuses pushes to main and pushes that drop commits unless `OWNER_GO_AHEAD` is set. `games/clean-a-cat/tools/newbranch.sh` restarts a thread branch after its PR merged, with no force.
- Nightly headless check of dev merged 2026-12-01 (PR 1468, issue 1437): workflow `nightly`, 09:23 UTC, opens one issue "Nightly dev check is failing" when it fails and stays green.
- Speed budget's six-customer row measured 2026-12-01 (PR 1474): 8,012 parts (pass line 8,000, fail 9,000); stress fill 12,386, report only.
- A cloud thread's auto-mode check refuses marking ready, arming or merging a PR the thread did not open (seen 2026-12-01 on PR 1470). The PR's own thread arms it.
- PR 1482 (2026-12-01, from the go-live dry run, issue 1450): the same `owner_go_ahead` stop now also covers `store-setup` (live with confirm yes), `notify-key` (live install or string) and `events` (live add, remove, tidy). `asset-permissions` on live is left open on purpose. `flags show` reads one entry (22 s job, was 1 min 42 s); `flags.sh show old` compares the older per-switch entries.
- Dry run timings on dev: publish about 1 min 40 s, a set of five switches 31 s, store-setup list and notify-key check about 22 s each. Do not read `show` while a publish's last job is turning new switches on (it can print them as off).
- Hidden second cat (issue 1475): with counterLine and counterCrate each waiting customer holds a 111-part cat in a hidden carrier. Server half is switch `carrierOneCat` (PR 1485, on in dev 2026-12-01): the six-customer row went from 8,012 to 7,346 parts and the stress fill from 12,386 to 10,100. The walk-in path still needs a Studio check. The street count's "one door customer" line (PR 1478) shows the cats per customer on every publish.
