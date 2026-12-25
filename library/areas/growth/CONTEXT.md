# Growth: stats, funnels, store copy, go-live list, research and social video

One job: answer one growth ask (are players finding the game, are they staying, what should change next) as a saved file and a few plain lines, or keep one growth doc in `docs/growth/` correct.

## Inputs
- Working: the issue or the coordinator's ask; `docs/growth/` (go-live checklist, soft-launch plan, launch plan, events spec).
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/game-and-store.md`, `library/vault/preferences/models-and-art.md`. Every other page by subject (issue 4078): the ones this issue's Read first names or the vault comment on it lists; table in `library/vault/README.md`.
- Reference, by kind of work (playbook index: `playbooks/README.md`):
  - Home rows, icons, thumbnails, store page: `playbooks/home-recommendations.md`, `playbooks/store-copy-and-event-cards.md`, skill `roblox-publishing-discovery`
  - funnels and events: `playbooks/funnels.md`, `funnel-spec-onboarding-v1.md`, `past-work/events-spec-2026-11-25.md`, skills `roblox-analytics-instrumentation`, `roblox-analytics-liveops`
  - a benchmark, a read or go or no-go: `benchmark-sheet.md`, `playbooks/benchmark-sheet.md`, `playbooks/go-no-go.md`, `scheduled-tasks.md`
  - prices, passes, anything sold: `monetization.md`, `past-work/monetization-calls-2026-11-26.md`, skills `monetization-policy`, `roblox-policy-compliance`
  - research on other games or creators, reading a reel or video: `research.md` (section 5 is how to read one), the `transcripts/<date>/` notes
  - short video or post: `videos/README.md` (the log of every script we made: search it first), `social-video.md`, `playbooks/reels-study.md` first, `playbooks/short-video-format.md`, `playbooks/instagram-posts.md` (hook check, script timing, Instagram caption limits, results read), `playbooks/video-edit-checks.md` (the finished cut: still sheet, sound, cover, export; measuring another video's edit with ffmpeg), `playbooks/buffer-posting.md`, `story-kit/README.md`
  - ads: `playbooks/ads-basics.md` (Derek runs them)
  - other games' ads and posts, before ads or a video round start: `playbooks/competitor-ad-breakdown.md`
  - what similar videos that blow up do, before a new round of social videos or when ours sit flat: `playbooks/similar-content-study.md` (last runs: YouTube `similar-content-study-2026-12-23.md`, Instagram `similar-content-study-instagram-2026-12-23.md`)
  - player feedback, bug reports from players, update notes: skill `roblox-community-ops` (each item becomes an issue through the coordinator)
  - any store copy, update note or post, as the last pass before it is saved or sent: skill `unslop` (read `.claude/skills/unslop/SKILL.md`; about 30 short rules against AI sounding text)
  - the go-live checklist: section "Go-live list" below

Do NOT load: code, other areas' folders, playbooks the ask does not need.

## Owns
`docs/growth/` in the game repo. Each switch PR adds its go-live line as a new file `docs/growth/go-live/<key>.md` (`library/_shared/rules.md` section 5), never an edit of the checklist; a growth thread fixes what the sweep finds.

## Process
1. Write thresholds before any test or read, never after.
2. Save every read as a file (`reads-<date>/` here, or the shared folder `work/<issue>-<name>/` when it holds our own numbers), then send the coordinator the answer first and the two or three numbers behind it.
3. A change the numbers call for becomes a `design` issue with the number that motivates it.

## Go-live list
After any merge that adds a switch, run from the game repo root; no output means every key has its go-live line (the old closed list in the checklist, or a file in `docs/growth/go-live/` for each switch file since issue 2246):
```
f=games/clean-a-cat/src/shared/LiveFlags.luau && awk '/^LiveFlags.KEYS/,/^}/' $f | grep -o '^\s*"[A-Za-z0-9]*"' | tr -d '\t "' | while read k; do grep -q "\`$k\`" docs/growth/go-live-checklist.md || echo "MISSING $k"; done
for p in games/clean-a-cat/src/shared/LiveFlagSwitches/*.luau; do k=$(basename $p .luau); [ -f docs/growth/go-live/$k.md ] || grep -q "\`$k\`" docs/growth/go-live-checklist.md || echo "MISSING $k"; done
```
Take each key's needs from the switch file's comment (or, for an older key, the comment above it in `LiveFlags.luau`), never from an author's message (counterSeat was wrong, 2026-12-03).

## Check
Every percentage has its player count and says when too few to trust; official sources marked apart from creator opinion, with dates; no money numbers in a repo.

## Rules of the lane
- Read by device: phones, tablets, computers and consoles behave differently.
- Money numbers stay private: sales, revenue and our player counts go only in the shared folder and to Derek through the coordinator, never in a repo, issue, commit or memory.
- Ads Manager, prices and store settings are view only. Nothing posted or uploaded without Derek's say. Never "free" in store text or ads, no countdown pressure, no promise the first minutes do not show.
- No A/B or split tests (Derek, 2026-12-02). Never dispatch publish, restart or upload workflows; read-only workflows are fine.
- Our own store page media: Derek uploads, after he has watched or seen it.
- Every Roblox event we create has its own event picture, never the default (Derek, 2026-12-08): `playbooks/store-copy-and-event-cards.md`, Event cards.

## Known traps
- **Analytics lag** about a day, acquisition more. Lead with first-session drops, funnel steps and D1 in the first week. Dashboard day labels can be UTC or shifted: check before comparing.
- **A funnel whose steps changed is a new funnel;** a later step can fill in a missed earlier one.
- **Custom events** send only a few fields; an extra one is dropped silently. A missing event is more often a logging bug.
- **Website purchases never reach a game server.** Count sales from the transactions page.
- **Restarts and big merges change the numbers.** Log the minute of every switch, publish and restart beside the benchmark.
- **Ads do not count toward Home ranking.**
- **Long text with emojis can save silently short,** group filters block ordinary words, and script typing into Creator Hub may not save: re-read the saved page.
- **A switch that changes timing moves events:** calmStart fires `pack_offer_shown` later. `supply_earned` can carry value 0: sum values.
- **YouTube and Instagram cannot be fetched from the cloud** (curl and web fetch are blocked). An Instagram reel is read through the PC's Chrome when it is connected; a YouTube transcript is read on the PC signed out, by any PC thread in the app's own browser pane or by Sync-Agent. Steps for both: `research.md` section 5. Full transcripts stay on the PC, short notes in our words come here. Never install a reader tool or use a paid scraping plugin for this.
- **Public Roblox pages** work through web fetch; a plain curl to Roblox is blocked. Mark every claim OFFICIAL, SEEN, DEV opinion or JUDGMENT.
- **Passes cannot be deleted:** create each after the code is merged. A countdown is fair only if accurate, server owned, never restarting and gone at zero.

## Files here
Playbooks and helper pages above; `store-page-uploads/` (the launch store set, `GATE-STATUS.txt`); `story-kit/` (video engine); `videos/` (one folder per social video: script, post text, where it went, the log of every script, and the page engine that films them; add a log line before a new script); `transcripts/<date>/` (research notes; a new day's notes go in a new dated folder there); `past-work/` (dated one-off notes and drafts: the Instagram and video studies of December 2026, the Roblox recommended signals check, the countdown reel drafts that still need Derek's go, the released group post `group-post-4506/`). A new dated one-off goes in `past-work/`, never beside this page.
