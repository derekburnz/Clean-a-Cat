---
name: switches-and-studio
description: Live switch rules, analytics funnels, Studio on the PC and its traps
---

## Switches
- A new switch turns on in dev by itself on the next publish. Keep one off by adding it to tools/opencloud/dev-switch-hold.txt with a reason.
- Since 2026-12-08 the PR that adds a switch also adds its go-live line (no Growth thread to send keys to); Review-QA checks with the sweep in the library areas/growth/CONTEXT.md.
- Issue 2246 (PR 2249, then a stage 2+3 PR): GitHub ignores merge=union, so append-only lists are one file per entry: switch src/shared/LiveFlagSwitches/<key>.luau, go-live line docs/growth/go-live/<key>.md, code map library/_shared/code-map/<feature>.md, UI gate scene tools/cloudcheck/uigate-scenes/<Name>.luau. Old lists are closed; never append to them.
- Only gameplay or tools threads run the flags workflow by hand. Others may run read-only show.
- Live switches go on only on Derek's word. Test switches stay off on dev.
- Analytics (issue 2634, PR 2638, switch leaveTrack): wash_v3 funnel (every wash step) replaces wash_v2 while on; session_end event per leave (activity, wash step or window, minutes band). Read guide in library/areas/growth/playbooks/funnels.md. Roblox limits: 10 funnels, 100 event names, 3 fields, 8000 field combos.
- Funnel review 2026-12-13 (issue 2985, PR 2989): live return_v2 day steps and returned_day_2 never fire until createdStamp is on live (live saves have createdAt 0; it backfills). eventFunnel adds event_v1 (7 funnels). tools/event-names-check.sh fails over 95 custom event names (80 in code then).

## Studio
- STOP (Derek 2026-12-11 15:25 UTC): no thread opens Studio on his PC until he says so again. 2026-12-12 8:55 PM ET Derek allowed a Studio phone emulator and console QA test (one thread).
- Studio runs only on the PC DESKTOP-DFOGFG7 via Sync-Agent Remote Control. Derek 2026-12-19 8:02 PM ET: Remote Control card asks for the approved Downloads folder (a card for the roblox\Clean-a-Cat subfolder hung on Allow), but the session works only inside Downloads\roblox\Clean-a-Cat. PC work folder: C:\Users\Derek\Downloads\roblox\Clean-a-Cat. PC must be on with the Claude app open. Screen control needs Derek to press Allow on the PC. Only computer use prompts ("Allow app access" per app, "full screen control"); each lasts one session, nothing longer exists and settings files can't pre-allow them (2026-12-20). Derek wants "always allow": not possible, so batch all screen work into one session.
- Studio open on the dev place makes the dev publish fail (HTTP 409). Close Studio, then rerun publish.yml for dev. A green publish run may be a skipped one: check its jobs before saying a change is on dev.
- Studio reads its own switch store (CleanACat_Flags_dev). Compare with dev (flags show) before trusting a Studio test. If different, run new-on for studio. openingReplay is off in dev on purpose.
- Roblox web APIs are unreachable from cloud threads. Derek's Chrome (Claude in Chrome, signed in) reaches them and Creator Hub; he OKed store text edits there 2026-12-08. Promo text field max 25 chars; event subtitle max about 25. Event date fields only take the picker. Winter Bells event: roblox.com/events/3751914399756059298.
- Derek does most Studio playtesting himself to save usage (2026-12-07). Sync-Agent uses Studio only for placement and publishing work; send test checklists to Derek via the coordinator instead.
- Trap (issue 3166, 2026-12-15): MetSteps can't tell a new player. joinQuiet fills scrub, brush, bow, photo for any save past 2:45 play with a star, so Studio seeds (stars 60) and returning kids read as met. kidWords' 1.5 s early hint used it and never showed; washUiFixes counts the visit's first 3 washes instead (PR 3174).
