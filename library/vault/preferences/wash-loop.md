---
name: wash-loop
description: Derek's calls on the core wash loop and how play should feel. Read before any wash, tool, guide or customer work.
tags: [vault, preferences, gameplay, wash]
areas: [gameplay, design, vfx, animation, sound]
match: ["wash", "scrub", "scrubbing", "rinse", "sponge", "mud", "shampoo", "towel", "bubble", "dryer", "customer", "task list", "tutorial", "first session", "guide arrow", "tap target"]
---
# The wash loop and game feel

One call per line, with its date. His exact words: [history](../history/wash-loop.md). Open that only to settle what a line means.

- **The wash loop is the most polished part of the game.** (2026-12-15)
- **Washing is by hand, never a wait.** The player does every step, the blow dry too. (2026-11-24, 2026-12-16) No step finishes itself while the player waits (2026-12-24, issue 4284, switch `dryOwn`); a stuck player gets the pointer tip instead.
- **No yellow highlights in the minigames:** no dot, glow, outline, ring or arrow on the cat, the claws, the bow or the camera. How to play shows only after 5 seconds with no progress. (2026-12-30, issue 5341, switch `calmTips`; replaces the highlights and the 2 second tip asked for from 2026-12-16 to 2026-12-22)
- **The dryer and the perfume work from both sides** of the cat and point at the spot they act on; the step's picture is that tool, never another's (no water drop for the dryer). (2026-12-21, issue 3736, switches `toolSides`, `dryBadge`)
- **Every step has its pointer tip** (the finger doing the motion, e.g. on the camera's red button), shown after the 5 seconds above. (2026-12-17, issue 3502; 2026-12-30, issue 5341)
- **Goals ask for little and point only at what the player can do now:** the crate goal is 1 crate, and its arrow is on Pets only while a crate is held. (2026-12-22, issue 4024, switch `crateGoal`)
- **No goal asks for a special visitor.** They still come, but no goal waits on one. (2026-12-24, issue 4280, switch `visitorGoalGone`)
- **No muddy cat goal, and an arrow is never on an empty spot.** Go on a wash goal points only at a cat that is really on the counter. (2026-12-24, issues 4291 and 4292, switches `muddyGoalGone`, `goRealCat`)
- **No "Open 1 crate" main quest.** The earlier "Open a crate" stays, since "Give Jo a pet" needs its pet. (2026-12-25, issue 4592, switch `crateGoalGone`)
- **An arrow points at a cat only while the current Main Quest needs one,** and goes the moment that quest is done; the first cats of the opening keep theirs. Never while the tutorial cat is still in its crate. (2026-12-25, issue 4584, switch `questArrow`; 2026-12-24, issue 4277, switch `takeSat`)
- **Early goals mix it up:** not a run of build goals. Buying in Supplies and using shampoo come before the first builds, and buying means the Supplies tab, not the Market. (2026-12-24, issue 4293, switch `shampooEarly`)
- **The Buy bubble shampoo quest leads to the Shop,** never to a cat. The first one costs about 10 coins, so it can always be bought. (2026-12-25, issue 4700, switch `shampooFirst`)
- **Bubble Shampoo that is bought is on at once,** with no press on Use (this replaces "Use comes before the window closes"), and the player sees and feels that it works: the foam and the tool in the hand take its colour. (2026-12-29, issue 5159, switch `shampooOn`)
- **A muddy cat goal counts any cat that looks muddy** (dirt level 2 and up, washed by hand); helpers leave one waiting and Go points at it; the goal itself went on 2026-12-24, the line above. (2026-12-22, issue 4009, switch `mudSure`)
- **Special cats come often enough to be met in a short visit:** one within minutes of joining, then every few minutes. (2026-12-25, issue 4703, switch `moreSpecials`; more often still, and a scripted one in a new player's first two minutes, 2026-12-29, issue 5214, switch `specialSoon`)
- **Using a Catnip Bubble Bomb shows no pop-up.** (2026-12-25, said twice, issue 4691, switch `bombQuiet`)
- **Dirt is the hook:** cats look clearly dirty and mud takes real scrubbing, never clears at once. (2026-12-09)
- **The starter tools take their time, and every side is worked on:** scrub, foam and rinse take about half as long again, upgrades are felt, and holding one spot is much slower than going round him. A new save's first three cats keep the short wash. Each step can always be finished: he faces the side that still needs work. (2026-12-29, issue 5160, switch `washThorough`)
- **The blow dry is worked over the whole cat:** damp fur and water drops show where he is still wet, drying there fills the bar fast, staying on one spot is slow, and he turns to the side that is still wet. It always finishes. (2026-12-29, issue 5186, switch `dryPatches`)
- **Dirt comes off only where the player scrubbed,** in patches drawn in that dirt level's style, not as one fade over the whole cat. (2026-12-16)
- **In the scrub the cat turns the moment no mud the player can see is left in front,** every time, to show the mud on another side; mud under the tub water or rubbed nearly see-through does not keep him at the front, and he never turns away from a patch under the sponge. (2026-12-21, issue 3788, switch `turnClean`; 2026-12-22, issue 4019, switch `turnSure`)
- **The cat turns during the brush too,** so his back is brushed, not only the front. (2026-12-22, issue 4020, switch `brushTurn`)
- **Steps show one way only: the side task list** at the left (picture, word, tick), the same on every device and every step; no step line on top, no mix of forms. (2026-12-16, 2026-12-17, issue 3496, switch `oneList`)
- **Nothing tedious:** no step drags on, no same swipe three times in a row, no long list of steps. The brush was too long once. (2026-11-23, 2026-12-09)
- **Tools answer at once.** A rinse, scrub or dryer that starts late reads as broken. (2026-12-16, playtester)
- **The cat is always in view** between steps; it never blinks out after the photo or anywhere else. (2026-12-16, playtester)
- **The player can see what the step needs** (claws through the water, the print coming out). (2026-12-09, 2026-12-15)
- **Effects never sit over a menu:** the big photo print pops up, then is gone before the "Nice wash!" recap shows. (2026-12-17, issue 3500)
- **The photo prints out of the back of the camera,** not its top. (2026-12-22, issue 3901, switch `printBack`)
- **The score card follows the photo a little sooner:** the print is seen, then the card, with no long wait and never over at once. (2026-12-22, issue 3901, switch `cardSooner`)
- **The photo never looks stuck:** it moves a little the whole time it is up, and nothing slow runs while it shows. (2026-12-29, issue 5192, switches `payLight` and `photoMove`)
- **Foam covers the whole cat** except eyes and mouth, with no gaps in the same places. (2026-12-16, issue 3336)
- **Claws:** every nail shows through the water, none highlighted. (2026-12-16, issue 3324; 2026-12-30, issue 5341)
- **Guide arrows update at once.** An arrow for something the player no longer needs goes the same moment; after any cat is picked up the arrow points at the tub. (2026-12-16)
- **Wash arrows are the game's real arrow picture and never outlive their step:** the bow's and the camera's are gone when the step or wash is done or given up. (2026-12-22, issue 3918, switch `tapArrow`)
- **No goal card after the fixed goals.** No endless "Wash N cats" card or arrow once the guide's goals are done. (2026-12-21, issue 3734)
- **Tutorial tips stop after the first cats.** "Take the cat" does not pop up again past the first goal, and not on a hire step; there the arrow leads to Helpers, then Hire, until tapped. (2026-12-21, issues 3798, 3806)
- **At the first Hire Jo quest the screen dims slightly round the Helpers button,** with the arrow on it, until Helpers is opened. It never blocks play and never shows during a wash or over a menu. (2026-12-25, issues 4708 and 4709, switch `hireSpot`)
- **A finished Main Quest pays by itself,** on every device: Done! shows, the coins fly in plain view and the next quest comes up, with nothing to tap. (2026-12-25, issue 4575, switch `mainQuestPays`; replaces the tap on Claim of 2026-12-24, issue 4297, switch `questTapClaim`). At once, never after a wait: paid within half a second of being done, also under a recap or a menu. (2026-12-27, issue 4722, switch `mainQuestNow`) The daily and weekly quests already pay by themselves; the award stars in the Quests window keep their Claim.
- **A goal done in a window closes it,** so the goal card shows it done and the next goal at once. (2026-12-21, issue 3807)
- **Tap targets are easy, not just bigger:** put the button by the thing it acts on (Take sits on or right under the cat) and make it easy to see. (2026-12-16)
- **Take shows only when close:** the Take button comes only a few steps from the counter cat and goes when the player walks away; never from across the spa. (2026-12-17, issue 3491; again 2026-12-19, issue 3568)
- **Take goes to the cat in front of the player:** the Take button moves to the counter cat the player steps in front of and faces, not the last one. (2026-12-21, issue 3732, switch `takeFace`)
- **The patience bar stops when the wash starts;** waiting cats do not leave while the player washes or reads a card. (issue 1247, 2026-12-15)
- **A cat whose patience bar is as good as empty leaves,** also during a wash. (2026-12-25, issue 4633, switch `emptyLeaves`; the exception to the line above)
- **A build's finish scene is skipped only by a Skip button at the bottom right,** never by a tap on the screen, so nobody skips it by accident. (2026-12-27, issue 4737, switch `sceneSkipButton`)
- **No unskippable cutscene, no camera or cat turning by itself** against the player. (2026-11-23)
- **The wash camera holds still while the player works:** it never shifts a moment after a click or a tap. (2026-12-22, issue 4011, switch `viewSteady`)
- **On phones the wash camera is close to the cat,** and still shows everything the step needs. (2026-12-25, issue 4629, switch `washNear`)
- **Rarer cats pay more, but no tier dwarfs the rest.** (2026-12-09)
- **Cleaner cats get a shorter wash, dirtier and rarer cats more steps.** Scrub, bow and photo are on every wash; the dry, the claws and the perfume are extras that come with dirt. (2026-12-21, issue 3804, switch `dirtSteps`)
- **The perfume comes before the bow, and it is plain that it has started:** the bottle floats beside the cat and puffs until the first press, as the blow dryer waits. (2026-12-22, issue 3905, switch `sprayFirst`) It starts fast: the first circle to tap comes up as the step begins, and the bow comes soon after the bar is full. (2026-12-29, issue 5193, switch `perfumeQuick`) The bottle visibly sprays at the circle with every tap. (2026-12-29, issue 5213, switch `perfumeJet`)
- **The wash has its own upbeat song,** like the store page video's, not the calm spa music. (2026-12-22, issue 4021, switch `washMusic`)
- **Hints are on by default.** They already are (`SettingsRules.DEFAULTS`); a guide mark missing for him means his own Hints setting is off, so ask that first. (2026-12-22, issue 3904)
- **More than one customer,** so the player picks who is next. (2026-11-23, his lean, built)
- **A cat picked from the recap's waiting faces is only picked up,** never walked to the tub by itself; the player carries it there. (2026-12-17, issue 3503)
- **Patience bars run faster and every bar moves,** lower tier cats too, about 30% faster. (2026-12-23, issue 4183, switches `barsFaster`, `barsMove`)
- **Give up always works and clears the waiting customer too.** (2026-12-23, issues 4169, 4170, switches `giveUpSure`, `giveUpClear`)
- **The first wash goal is 2 cats in all,** the tutorial cat and one more. Four was too repetitive for a start. (2026-12-23, issue 4134, switch `firstTwo`)
- **The goals are called Main Quest.** (2026-12-23, issue 4175, switch `mainQuest`; the name was the thread's pick)
- **The Main Quest is about ten short quests that teach the game,** not a run of washing cats, on a card of one size with a progress bar. After the last one a quick final scene shows a busy, dressed up spa going up to Level 3 with "Make the best spa!", never the player's own spa changed, and then the player does what they like. Skip there fills up for 3 seconds before it works. (2026-12-27 and 2026-12-29, issue 5136, switch `finaleShow`; issues 4758 to 4761, switches `questTen`, `questBar`, `questFinale`; Spa Level 2 is the first big unlock, issue 4765, switch `spaEarly`)
- **The Market goal ends with an item in hand,** the first one free. (2026-12-23, issue 4172, switch `marketFree`)
- **One arrow per step,** the camera step of the tutorial too. (2026-12-23, issue 4129, switch `photoOneArrow`)
- **A new part is taught when the player reaches it,** with a short pointer: Equip Best the next time Pets opens after the first crates (issue 4168, switch `bestPoint`), expeditions once the Cat Hotel opens (issue 4202, switch `tripOnce`). (2026-12-23)
- **No floor line to the expeditions, ever:** the yellow arrow over the stand shows once, when the hotel unlocks, never on a rejoin. (2026-12-27, issue 4719, switch `tripOnce`)
- **No blank moment on the way into the wash:** the tutorial kitten hops into the tub as every customer cat does (issue 4130, switch `sudsHop`), and the wash opens with a quick scene, never a plain blue screen (issue 4179, switch `bubbleVeil`). (2026-12-23)
- **The blow dry shows a very gentle ripple in the fur,** never jittery. (2026-12-23, issue 4176, switch `furRipple`)
- **The steps new players stop at do themselves or point at themselves:** the first box opens as the player walks up and then it is one tap on Take (issue 4724, switch `boxWalkOpen`), the big arrow comes back for the second cat (issue 4725, switch `secondTake`), and the play gift quest leads to its Claim (issue 4726, switch `giftLead`). His words: "make them more obvious for those steps". (2026-12-27)
- **Pets walk without a jingle.** (2026-12-24, issue 4303, no switch)
- **Playable on every device:** phone, PC and controller, each with its own button guides. (2026-12-16)

## The bar the polish rounds used
Not Derek's words; the pass mark the polish thread set (2026-12-15): nothing blocks a child, and no wait in the loop is over 1 second. A change to the loop is timed against it. Method and numbers: project memory `wash-loop-polish`.
