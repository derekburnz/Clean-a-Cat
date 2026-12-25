---
name: game-and-store
description: Derek's calls on game feel, money, prices, odds and live. Read before gameplay, store or growth work.
tags: [vault, preferences, gameplay, store]
areas: [gameplay, design, growth, tools, qa]
match: ["price", "robux", "coins", "odds", "sale", "game pass", "gamepass", "catpass", "store page", "economy", "payout", "badge", "leaderboard", "looks pack", "bells", "buff", "upgrade", "reward amount", "a/b test"]
---
# Game and store

- **Fair to players:** odds always shown before a paid random item (also when bought with a currency Robux buys), no dark patterns, young audience. Maturity label Minimal. UI works from pictures alone. No other game's names, characters or art is Roblox's rule, not a taste of his. (2026-12-25)
- **Players are usually not young** (2026-12-23, issue 4108, said about social posts): "also no need to leave anything out since our players are young", then "our players are actually not usually young". No social tactic (keyword comments, messages, stories, commenting on other accounts) is left out for age: `library/areas/growth/playbooks/instagram-posts.md`. No dark patterns still stands. The in-game rules above (pictures alone, the maturity label) are unchanged until he says so.
- **First-session changes** ship behind an off switch, no exception. (CLAUDE.md rule 16) Check: [switch-rules-missed](../recurring/switch-rules-missed.md)
- **Prices:** clean amounts only (2x 25/5 sale, 3x 50/20, 4x 100/50, Golden Sponge 99/25, others half; Every Pass under all passes on sale). The sale tag shows the real % off and keeps the crossed out regular price; a sale end date is set on launch day and never extended. (2026-12-10) Check: [store-sale-mistakes](../recurring/store-sale-mistakes.md)
- **Every looks pack costs 199 Robux,** a new one too, the same on dev and live: "make all packs 199 robux not whatever they are prices on dev" (2026-12-22, issue 3998; Stylish, Royal, Adventure and Dreamy). A pack made on dev is made on live in the same live push: "certain packs and things are on dev but not live". The Spa Starter Pack keeps its launch sale (199, 99 on sale).
- **Featured passes** are the ones players buy (starter pack, extra builder, 2x money, extra worker), not ones the screen already shows. (2026-12-09)
- **Goals never repeat an early tutorial goal later,** and counts climb gently (5 to 10 washes, helper washes count); the cat hotel is the first goal after Spa Level 2 (2026-12-16, issue 3368) and can be built as soon as that level is: "make cat hotel unlock able to be done at tier 2". (2026-12-22, issue 4000, switch `hotelEarly`)
- **The Cat Hotel builds in 10 seconds:** "lower the cat hotel upgrade to 10 seconds it unlocks a fun part of the game that gets players to stay". A build that opens a fun part of the game is not a long wait. (2026-12-23, issue 4188, switch `hotelQuick`)
- **Spa Level 2 builds in 30 seconds:** "make spa level 2 30 seconds". (2026-12-24, issue 4289, switch `spaQuick`)
- **Event extras are obvious:** after the tutorial, the first event currency a player gets plays a quick scene showing where it is spent. (2026-12-16, issue 3393)
- **Decor is easy to get:** Decor Crates a player can earn, hold and open (odds shown like every crate); the travelling stall may sell them. "make decor crates something you can get and open so its easier to get decor" (2026-12-19, issues 3582, 3576)
- **Reward words are honest:** a reward the player cannot get (a bow they all own) is never shown as a prize. (2026-12-19, issue 3572)
- **Cosmetics are looks only;** owning many gives a collection bonus; no luck is sold. (2026-12-08)
- **Store title** stays "[NEW] Clean a Cat" exactly; search words go in the description only. (2026-12-16)
- **Rewards feel worth it:** no build skips as daily gifts ("kinda lame"); a player's first town gift is a crate or better; reward screens sell coming back with honest numbers. (2026-12-16) Screens: [menu-screens](menu-screens.md)
- **Bonus things stay a bonus:** map gifts and side offers never nag or read as a must. (2026-12-16) Marks: [world-and-town](world-and-town.md)
- **Leaderboards:** playtime in place of Top Washers. (2026-12-16)
- **How play feels** (the wash loop, guides, tap targets): [wash-loop](wash-loop.md).
- **Badges:** 10 at most, each high quality; more feels like bloat. (2026-12-12)
- **Rarity pay:** rarer cats pay more, but no tier dwarfs the rest, so every cat feels worth washing. (2026-12-09)
- **No A/B or split tests;** split switches stay off. (2026-12-07)
- **Friend or other bonuses** live in the money boosts card, not as HUD chips. (Cat Cafe, 2026-11-13)
- **Stats:** report first-session drops, funnel steps and playtime; early 7-day stats do not matter in the first week of ads. (Cat Cafe, 2026-11-13) A funnel follows the goals, to see which goal players stop at: "make a funnel that follows the goals to see what goal people stop at" (2026-12-22, issue 4010, switch `goalFunnel`) A funnel that only counts goes to live at once. (2026-12-25)
- **After launch:** update every week; every trial runs one week, then ask keep or remove. (2026-12-05)
- **Public repo:** no money figures, sales numbers or account status in docs, issues or the library. Check: [public-repo-leaks](../recurring/public-repo-leaks.md)
- **Store page video:** follow the repo steps ([gameplay-take](../../areas/motion-fx/video-tools/page-video/gameplay-take.md): HUD on, game camera, 1x, real 1920x1080, under 45 s) and record only after the in-shot fixes are in. "make sure next time pc is online that it is recorded properly" (2026-12-19, issue 3567)
- **Social videos copy what works:** before a new video style, study similar posts that did well and copy what they do. "copy what he did for the checking other similar content and what they do that blows up" (2026-12-22, issue 4091)
- **A different cat in each social video:** do not keep using the Rainbow cat; the log in [videos](../../areas/growth/videos/README.md) shows which were used. Again: study reels in the niche before a new draft. "this one is mid study other reels that do well in my niche, and stop using same rainbow" (2026-12-23, issue 4121)
- **Videos show the cat as the game has it:** never add fluff or shapes to a cat model for a video. "the fluffy model looks weird fix" (2026-12-23, issue 4121)
- **Cooler cats in story videos:** build each story round a different striking cat. A cat he names is an example of the look, not the one to use, and the pink and Rainbow cats are not repeated. "start using some of the cooler cats for stories like the fire one" (2026-12-23, issue 4126); "i meant use cool cats similar to the ember story... not use ember", "just stop using pink and rainbow ones over and over" (2026-12-23, issue 4132)
- **Story video voice:** every voiced story uses the "adam clean" voice: Kokoro `am_adam` through [voice6.py](../../areas/growth/videos/engine/voice6.py) (`--voice am_adam --semis 3 --pace 1.17`, the script's default), with no compressor on the voice in the mix. Why and the samples he heard: [trend voice notes](../../areas/growth/trend-voice-2026-12-23.md). "the voice still sounds like a little reverbed and not proper english talking", then "number 2 adam clean for voice", "use that from now on" (2026-12-23, issue 4160)
- **No caps on bells buys:** players buy as many event items as their bells pay for. "don't put a cap on buying" (2026-12-21, Snow Crate, issue 3751, switch `snowNoCap`)
- **A free first taste:** one free Snow Globe roll the first time, with a red "!" on Open until it is used (2026-12-21, issue 3752, switch `globeGift`)
- **Tub look upgrades are instant**, no timer or bar, and **construction never shows in the wash view**: "make these type of tub upgrades no timer", "make sure construction areas never ruin minigame scene" (2026-12-21, issue 3729, `tubNow`, `washNoSite`)
- **Few buffs per pet:** Common 1, Uncommon and Rare 2, Epic at most 3, all five only on a Legendary; each rarity still better than the one below. "not every pet has to give like all 5 buffs save that for mainly legendary", "tone down uncommon->epic pets to only be like 2-3 buffs max" (2026-12-22, issue 3873, switch `petTrim`)
- **Tool upgrades are expensive, the later levels most:** "make the tool upgrades more expensive" (2026-12-16, issue 3362, `toolRows`), again "also make tools upgrades (later ones especially more expensive)" (2026-12-22, issue 4014, switch `toolSteep`; numbers in `tuning.md` section 6a). The first Sponge buy stays cheap.
