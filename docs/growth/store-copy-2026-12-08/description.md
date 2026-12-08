# Game page description rewrite (issue 2254, 2026-12-08)

Derek made the game public and asked for a description that better matches what top Roblox games do. Final text: `assets/clean-a-cat/store/description-2026-12-08.txt` (about 730 characters, limit 1,000). It replaces the 2026-12-07 text on the live page.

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
Every line is in the game code today: scrub by hand, rinse, bow, coins and tips (SpaService), more tubs and upgrades (BuildService), helpers (WorkerService), Cat Index special cats (IndexService), crates with each pet's chance shown before opening (CrateShopService, rule 9), builds finish offline. The Christmas line is "coming soon": `christmasEvent` and `advent` are built and off on live. When Derek turns Christmas on for live, change "COMING SOON" to "NOW ON" and the title tag to [🎄]; after the event ends (2027-01-04), remove the line.

## Title
Keep "[NEW] Clean a Cat" until Christmas is on live, then "[🎄] Clean a Cat".

## How it goes up
Store settings are Derek's: he pastes the text in Creator Hub (Experience, Configure, Basic settings, Description) and re-reads the saved page, because long emoji text can save short. Open Cloud can also set it (Place PATCH with updateMask=description, scope `universe.place:write`), but no workflow or key here has that scope today.

## Final text
```
🛁 Scrub muddy cats clean and run your own cozy cat spa!
🎀 Every cat hides a surprise coat under the mud. What will yours be?

🎄 COMING SOON: Christmas! Earn Winter Bells, open the advent calendar and shop for festive looks. Tap 🔔 Notify Me to be first!

⭐ HOW TO PLAY
🧽 Pick a muddy cat and scrub it by hand
🫧 Rinse off the bubbles and tie on a bow
🪙 Earn coins and tips from happy customers
🏗️ Build more tubs and upgrade your spa
🧼 Hire helpers who wash cats with you
✨ Find rare special cats for your Cat Index
🎁 Open crates for cute pets (the chance of every pet is shown first)

⏰ Builds keep going while you are away!
👫 Run your spa next to your friends
📱 Play on phone, tablet or PC

❤️ Like and ⭐ Favorite for more updates!
```
