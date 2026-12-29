# Game page description rewrite (issue 2254, 2026-12-08)

Derek made the game public and asked for a description that better matches what top Roblox games do. Final text: `assets/clean-a-cat/store/description-2026-12-08.txt` (714 characters, limit 1,000). It replaces the 2026-12-07 text on the live page.

## What top games do (SEEN, public game API, read 2026-12-08)
Read: Grow a Garden, Adopt Me!, Blox Fruits, Brookhaven RP, Dress To Impress, Steal a Brainrot, 99 Nights in the Forest, Pet Simulator 99.
1. **First line is the whole game in verbs.** Adopt Me: adopt, raise, trade, collect, build, roleplay in one line. Brookhaven: one sentence of what you do. This line shows in search and before "read more".
2. **The live event sits right under the pitch**, as a short headline and two or three emoji lines of what to do in it (Adopt Me's Christmas block, Brookhaven's update line), plus a Notify ask (Adopt Me: "Be FIRST ... by pressing NOTIFY").
3. **A "How to play" list** with one emoji per line and one action per line (Grow a Garden, Steal a Brainrot, Dress To Impress).
4. **One "comes back to you" line** (Grow a Garden: the garden grows while you are offline).
5. **A device line** (Steal a Brainrot) and a like and favourite line.
6. **Short wins.** Most are 400 to 900 characters; the biggest are often shorter. Pet Simulator 99 is under 130.
7. **Event tag in the title** while the event runs: "[🎄] Grow a Garden", "[DAY 8 🎁] Adopt Me!".

Skipped on purpose: "FREE GIFT" in the title, player count or "3,000+ pets" style number claims we cannot back, like goals, team credits and group links.

## What changed from the 2026-12-07 text
- Second line now asks a question (what coat is under the mud) to pull the tap.
- The Christmas line says what players will do (Winter Bells, advent calendar, festive looks), in Adopt Me's event-block style, with a Notify ask.
- "How to play" header and one action per line, in the order a player meets them.
- New line: builds keep going while away (BuildService finishes builds by end time, also on join).
- Dropped "Rescue stray kittens found in boxes" (switch `strays` state on live not checked) and "your own street" (the town map is changing).

## Promise check
Every line is in the game code today: scrub by hand, rinse, bow, coins and tips (SpaService), more tubs and upgrades (BuildService), helpers (WorkerService), Cat Index special cats (IndexService), crates with each pet's chance shown before opening (CrateShopService, rule 9), builds finish offline. The Christmas line names the start day Derek picked (Saturday 2026-12-12, his words 2026-12-08); `christmasEvent` and `advent` are built and off on live. On the start day change the event headline to "🎄 CHRISTMAS EVENT: ON NOW!" and the title tag to [🎄]; after the event ends (2027-01-04), remove the event block.

## Title
Replaced 2026-12-16: the title stays `[NEW] Clean a Cat` exactly, with no event tag and no search words (Derek's call, `library/vault/preferences/game-and-store.md`). Old plan, no longer followed: "[🎄] Clean a Cat" while Christmas is on live.

## How it goes up
Store settings are Derek's: he pastes the text in Creator Hub (Experience, Configure, Basic settings, Description) and re-reads the saved page, because long emoji text can save short. Open Cloud can also set it (Place PATCH with updateMask=description, scope `universe.place:write`), but no workflow or key here has that scope today.

## Final text
Every item is one short line, as top games do (Derek, 2026-12-08: "1 line per thing"). The longest line is 48 characters so it stays on one line on a phone.
```
🛁 Scrub muddy cats in your own cozy cat spa!
🎀 Every cat hides a surprise coat under the mud!

🎄 CHRISTMAS EVENT: Wednesday, Dec 23!
🔔 Earn Winter Bells by washing cats
🗓️ Open an advent door each day to Dec 24
🎅 Shop for festive outfits and spa looks
👉 Tap Notify Me to be first!

⭐ HOW TO PLAY
🧽 Pick a muddy cat and scrub it by hand
🫧 Rinse off the bubbles and tie on a bow
🪙 Earn coins and tips from customers
🏗️ Build more tubs and upgrade your spa
🧼 Hire helpers who wash cats with you
✨ Find rare special cats for your Index
🎁 Open crates for pets (odds shown first)

⏰ Builds keep going while you are away!
👫 Run your spa next to your friends
📱 Play on phone, tablet or PC

❤️ Like and ⭐ Favorite for more updates!
```

## Promotional text (Derek asked 2026-12-08 to replace his placeholder)
```
🎄 Christmas event Dec 23
```

## Experience Event listing (Derek creates it in Creator Hub: Experience, Engage, Events)
- Title: `Winter Bells Christmas Event`
- Subtitle: `Earn bells, open the advent calendar and shop for festive looks`
- Start: Saturday 2026-12-12, the same minute the game's event starts (the code thread sets it). End: 2027-01-04 00:00 UTC (Sunday 2027-01-03 7 PM ET).
- Category: Seasonal (or Special Event if Seasonal is not offered).
- Description:
```
🎄 Winter Bells is here! Wash muddy cats to earn Winter Bells.
🗓️ Open an advent calendar door each day until Christmas Eve.
🎁 Spend bells in the Christmas Shop on festive outfits and spa looks.
🔔 Visit the Event Booth in town for a daily gift.
Bells turn into coins when the event ends, so nothing is lost.
```
- Picture: one festive Clean a Cat scene from the game, 16 by 9, through the image gate.
No group post until Derek says the game is announced.

## What went up (2026-12-08, set in Creator Hub from Derek's browser on his word)
- Description: the final text above, read back in full from the public games API (736 UTF-16 units).
- Promotional text: `🎄 Christmas event Dec 12`. The field holds 25 characters at most, so the longer draft was cut.
- Event: https://www.roblox.com/events/3751914399756059298, public, category Festival, name `Winter Bells Christmas`, subtitle `Wash cats to earn bells!` (the form refused the longer drafts), Sat Dec 12 10:00 AM to Sun Jan 3 7:00 PM ET, description as drafted, no picture yet, not submitted for featuring. No group post.
- Still to do: add a festive in-game picture to the event once one passes the image gate; on Dec 12 switch the headline to ON NOW and the title tag to [🎄].

## Codes block (issue 2722, 2026-12-10)
Derek: "No need to say codes or free gifts, etc. Just say like codes in our description. And then update our description also." The Shop's Codes tab now says only "Codes in description", and the page text is `assets/clean-a-cat/store/description-2026-12-10.txt`: the 2026-12-08 text plus a short CODES block after the event block. The block lists only codes that work on live (`codes.yml` action show, target live) and says what each gives, nothing more. When a code is added, removed or ends, change the file in the same change and run `store-setup.yml` action description on dev and live (live with Derek's words). Proposed launch codes: CLEANCAT (250 coins) and BUBBLES (1 Bubble Crate), both through 2027-01-31. On 2026-12-10 neither dev nor live had any code yet.

## Official start moved to Friday Dec 18 (issue 2899, 2026-12-11)
Derek: "move the event back from this saturday to the 18th for now". The game's own event clock (`ChristmasRules.START`) has run since Thu 2026-12-10 00:00 UTC as the unofficial start and stays as it is, so bells, the booth, advent and the holiday spa music (`xmasSpaMusic`) keep going. What moves is the start players are told about: the page text above (`assets/clean-a-cat/store/description-2026-12-10.txt`), the promotional text `🎄 Christmas event Dec 18` and the Roblox event listing, now Fri Dec 18 10:00 AM ET (15:00 UTC) to Sun Jan 3 7:00 PM ET. The ON NOW headline swap moves to Dec 18 too.
Set on live 2026-12-11 about 15:38 UTC from Derek's browser on his ask: the event listing start is Fri Dec 18 10:00 AM ET (Creator Hub shows "in 7 days"; the public event page may show the old date until its cache clears), the promotional text, and the description (read back from the public games API, 807 UTF-16 units, the file above exactly). Dev's page text was not changed; `store-setup.yml` action description on dev picks the file up any time.

## Official start moved to Wednesday Dec 23 (issue 3489, 2026-12-17)
Derek: "move the Christmas event to december 23rd for now". Same reading as issue 2899: `ChristmasRules.START` (Thu 2026-12-10 00:00 UTC) stays, so the game keeps running the event. What moves is the start players are told about: the page text (`assets/clean-a-cat/store/description-2026-12-10.txt`, event line `🎄 CHRISTMAS EVENT: Wednesday, Dec 23!`), the promotional text `🎄 Christmas event Dec 23` (24 characters, under the 25 limit) and the Roblox event listing start, now Wed Dec 23 10:00 AM ET (15:00 UTC); the end stays Sun Jan 3 7:00 PM ET. The ON NOW headline swap moves to Dec 23 too; the title does not change (it stays `[NEW] Clean a Cat`, Derek 2026-12-16). The texts above show the new date.
Set on live 2026-12-17 about 23:50 UTC from Derek's browser on his ask: event listing start Wed Dec 23 10:00 AM ET (Creator Hub shows "in 6 days"), promotional text, and the description. The live description had been changed in Creator Hub outside the repo (shorter 17 line text, title `[NEW] Clean a Cat` per Derek 2026-12-16), so only its event line was edited, and the page text file now holds the live text exactly (read back from the public games API, 556 characters). Dev's page text was not changed.

## Search words in the title and description (issue 3097, 2026-12-15)
From the search read in `docs/growth/search-words-2026-12-13.md` (issue 3088): kids type "clean a", "wash a" and "bath", so those words go in the title and in the line that shows in search. Derek's title pick was still open; the thread went with the recommended title (project rule: never wait, go with the recommendation). The plain name `Clean a Cat` stays the fallback if he prefers it.

**Title** (replaced 2026-12-16: Derek keeps `[NEW] Clean a Cat` exactly, search words go in the description only; the two blocks below are history, not a plan):
```
[NEW] Clean a Cat: Wash and Bathe Cats
```
Old plan for the event, dropped:
```
[🎄] Clean a Cat: Wash and Bathe Cats
```

**Description.** Two lines changed in `assets/clean-a-cat/store/description-2026-12-10.txt`, every other line as before:
- Line 1: `🛁 Wash and clean muddy cats in your cat spa!` (was `🛁 Scrub muddy cats in your own cozy cat spa!`)
- How to play, line 1: `🧽 Pick a muddy cat and give it a bath` (was `🧽 Pick a muddy cat and scrub it by hand`)

Promise check: washing, the tub, rinse and bows are in the spa loop today (SpaService); "scrub" is no longer in the text and "muddy" still is. Nothing says free, no numbers claimed.

Ready to paste (Creator Hub: Experience, Configure, Basic settings; re-read the saved page, long emoji text can save short). Set on live 2026-12-15 about 23:56 UTC from Derek's browser on his ask ("you can prob do pasting in my claude in chrome"): name `[NEW] Clean a Cat: Wash and Bathe Cats` and the description below, read back in full from the public games API (805 characters, nothing cut). Dev's page text was not changed.
```
🛁 Wash and clean muddy cats in your cat spa!
🎀 Every cat hides a surprise coat under the mud!

🎄 CHRISTMAS EVENT: Wednesday, Dec 23!
🔔 Earn Winter Bells by washing cats
🗓️ Open an advent door each day to Dec 24
🎅 Shop for festive outfits and spa looks
👉 Tap Notify Me to be first!

🎟️ CODES (Shop, Codes tab)
CLEANCAT: 250 coins
BUBBLES: 1 Bubble Crate

⭐ HOW TO PLAY
🧽 Pick a muddy cat and give it a bath
🫧 Rinse off the bubbles and tie on a bow
🪙 Earn coins and tips from customers
🏗️ Build more tubs and upgrade your spa
🧼 Hire helpers who wash cats with you
✨ Find rare special cats for your Index
🎁 Open crates for pets (odds shown first)

⏰ Builds keep going while you are away!
👫 Run your spa next to your friends
📱 Play on phone, tablet or PC

❤️ Like and ⭐ Favorite for more updates!
```

## Christmas event taken out of the description (2026-12-28)
Winter Bells left the live game with version 127 (switch `bellsGone`, issue 4744), so the page text no longer names it. Derek said yes to taking the Dec 23 line and the Winter Bells words out. Two lines went from `assets/clean-a-cat/store/description-2026-12-10.txt`: `🎄 CHRISTMAS EVENT: Wednesday, Dec 23!` and `🔔 Earn Winter Bells, open advent doors and shop festive looks`. The words "open advent doors" had already gone from the live page earlier that day. "Shop festive looks" went too, because those looks now come from the Cosmetic Crate, which is earned and never sold. Set on live with `store-setup.yml` action description; the title is not touched.
