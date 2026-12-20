# Roblox pre-roll ads explained: the one fix to make

- Creator: oksitaine (Instagram reel, tagged "AI content" by Instagram)
- URL: https://www.instagram.com/reel/DhAp7ClybrS/
- Read: 2026-12-16 in Derek's PC Chrome, view only, from the caption and the burned-in captions (92 s)
- Trust: the reel matches Roblox's own announcement, checked the same day (sources below). Numbers here come from Roblox, not the reel.

## What the reel says
1. Roblox now plays a short video ad while a game loads. Creators cannot opt out.
2. Mobile (iOS and Android) players in free games first, more devices later. No ads in Paid Access games or for Roblox Plus members.
3. The creator gets 70% of the ad money, paid in Robux with no setup. No per-ad number yet: first reports mid January, first payouts January 25.
4. A player who quits during the ad is not counted against the game's recommendation numbers (play-through rate, bounce rate). Counting starts once the player is inside.
5. The catch: the server sees the player join (`Players.PlayerAdded`) while the ad still plays. A round, timer or scene that starts on join runs without the player.
6. The fix: wait until `player.Presence == Enum.PlayerPresence.Connected` (watch `player:GetPropertyChangedSignal("Presence")`), then start. Test in Studio with the Player Emulator's "Show Preroll Ad" toggle.
7. Deadline: February 15, 2027, ads start in games that still need the join fix.

## Checked against Roblox (2026-12-16)
- Announcement: https://devforum.roblox.com/t/pre-roll-ads-a-new-way-to-earn-on-roblox/5032249 (December 14, 2026). Rollout from December 15 to a small share of mobile players; skippable after 5 seconds; 70% share; reports in Creator Analytics mid January. Roblox also says: hold arriving players in a neutral state (loading screen, still camera), and give no gameplay advantage while they wait.
- `Player.Presence` is read only for game scripts (only the engine writes it): https://devforum.roblox.com/t/pre-roll-ad-documentation-incorrectly-marked-as-corescript-only-roblox-security-feature/5032575
- Press: https://gamesbeat.com/roblox-to-begin-serving-pre-roll-ads-to-players-on-december-15/
- Not said anywhere yet: whether ads play after a teleport, and whether younger players see them.

## What it means for Clean a Cat
- **Our join flow needs the fix before February 15.** A quick look at the code (2026-12-16, main) found things that start on join or on save load, before the player can see the game:
  - the first-session opening (truck, Suds box): `OpeningController` measures from the `JoinedAt` stamp `SpaService` sets on `PlayerAdded`. If it starts behind the ad, a new mobile player misses the first minute, the part we protect most.
  - playtime gifts (`PlayGiftService`) and the Top Players playtime board (`LeaderboardService`) start counting at load, so ad time would count as play. Roblox asks for no advantage while waiting.
  - leave and session tracking (`LeaveTrackService` `joinedAt`) would add the ad to session length and first-minute funnels.
  - follow-up: issue #3470 (gameplay, switch `adHold`).
- **Free money, no work:** 70% of pre-roll revenue lands as Robux. Nothing to set up. Read the first numbers in Creator Analytics mid January.
- **No harm to ranking from ad quits,** so no reason to fight the ads.
- **Reel format:** a talking avatar at a laptop, chapter counter (1/4 to 4/4), one big caption per beat, a recap grid at the end. A tidy way to explain a rule in 90 s. Our own reels show gameplay instead (`social-video.md`), so nothing to change.
