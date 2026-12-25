---
name: wash-loop
description: Derek's calls on the core wash loop and how play should feel. Read before any wash, tool, guide or customer work.
tags: [vault, preferences, gameplay, wash]
areas: [gameplay, design, vfx, animation, sound]
match: ["wash", "scrub", "scrubbing", "rinse", "sponge", "mud", "shampoo", "towel", "bubble", "dryer", "customer", "task list", "tutorial", "first session", "guide arrow", "tap target"]
---
# The wash loop and game feel

- **The wash loop is the most polished part of the game.** "The fun part of the game is meant to be the most polished frictionless experience iterate through it as much as needed." (2026-12-15)
- **Washing is by hand, never a wait.** The player does every step, the blow dry too. (2026-11-24, 2026-12-16) No step finishes itself while the player waits: "blow drying does it for you if you wait too long this shouldnt happen" (2026-12-24, issue 4284, switch `dryOwn`); a stuck player gets the pointer tip instead.
- **Show where to grab and drag:** each step highlights the thing to pick up and where it goes. (2026-12-16) The bow has a bold outline and a small arrow over it: "make it more obvious with a slight arrow on top" (2026-12-21, issue 3736, switch `bowPoint`)
- **The dryer and the perfume work from both sides** of the cat and point at the spot they act on; the step's picture is that tool, never another's (no water drop for the dryer). (2026-12-21, issue 3736, switches `toolSides`, `dryBadge`)
- **Every step shows its pointer tip** (the finger doing the motion, e.g. on the camera's red button) the first time, and again whenever the player has not acted within 2 s of the step starting. "lots of tasks are missing the mini tips like pointing to the cameras red button for first time and if players don't do it within 2 seconds of the minigame section starting" (2026-12-17, issue 3502)
- **One target at a time:** one claw glows, then the next. (2026-12-16)
- **Goals ask for little and point only at what the player can do now:** the crate goal is 1 crate, and its arrow is on Pets only while a crate is held. "for open 3 crates make it 1 crate (3 seems a bit much if they already used all) and dont point at pets men with an arrow for this goal unless they actually have the crates" (2026-12-22, issue 4024, switch `crateGoal`)
- **No goal asks for a special visitor.** They still come, but no goal waits on one. "remove the wash a special visitors cat goal" (2026-12-24, issue 4280, switch `visitorGoalGone`)
- **No muddy cat goal, and an arrow is never on an empty spot.** Go on a wash goal points only at a cat that is really on the counter. "remove wash 2 muddy cats goal not needed and it just points blanky to no cat" (2026-12-24, issues 4291 and 4292, switches `muddyGoalGone`, `goRealCat`)
- **No "Open 1 crate" main quest.** "remove the open one crate main quest. It just doesn't work well" (2026-12-25, issue 4592, switch `crateGoalGone`). The earlier "Open a crate" stays, since "Give Jo a pet" needs its pet.
- **An arrow points at a cat only while the current Main Quest needs one,** and goes the moment that quest is done; the first cats of the opening keep theirs. "stop randomly pointing arrows at cats to go pick up for the next step", "it just stays there forever" (2026-12-25, issue 4584, switch `questArrow`)
- **Early goals mix it up:** not a run of build goals. Buying in Supplies and using shampoo come before the first builds, and buying means the Supplies tab, not the Market. "put the use bubble shampoo goal earlier too many reptitive builds first, and make them buy something from the supplies section first" (2026-12-24, issue 4293, switch `shampooEarly`)
- **A muddy cat goal counts any cat that looks muddy** (dirt level 2 and up, washed by hand); helpers leave one waiting and Go points at it; the goal itself went on 2026-12-24, the line above. "wash 2 muddy cats goal doesn't work stuck on 1/2" (2026-12-22, issue 4009, switch `mudSure`)
- **Dirt is the hook:** cats look clearly dirty and mud takes real scrubbing, never clears at once. (2026-12-09)
- **Dirt comes off only where the player scrubbed,** in patches drawn in that dirt level's style, not as one fade over the whole cat. (2026-12-16)
- **In the scrub the cat turns the moment no mud the player can see is left in front,** every time, to show the mud on another side; mud under the tub water or rubbed nearly see-through does not keep him at the front, and he never turns away from a patch under the sponge. "cat not always turning even tho done all dirt on front side" (2026-12-21, issue 3788, switch `turnClean`); "sometimes zero dirt left on front but is on back but doesnt turn" (2026-12-22, issue 4019, switch `turnSure`)
- **The cat turns during the brush too,** so his back is brushed, not only the front. "make cat turn while brushing also" (2026-12-22, issue 4020, switch `brushTurn`)
- **Steps show one way only: the side task list** at the left (picture, word, tick), the same on every device and every step; no step line on top, no mix of forms. "just one consistent way of showing" (2026-12-16, 2026-12-17, issue 3496, switch `oneList`)
- **Nothing tedious:** no step drags on, no same swipe three times in a row, no long list of steps. The brush was too long once. (2026-11-23, 2026-12-09)
- **Tools answer at once.** A rinse, scrub or dryer that starts late reads as broken. (2026-12-16, playtester)
- **The cat is always in view** between steps; it never blinks out after the photo or anywhere else. (2026-12-16, playtester)
- **The player can see what the step needs** (claws through the water, the print coming out). (2026-12-09, 2026-12-15)
- **Effects never sit over a menu:** the big photo print pops up, then is gone before the "Nice wash!" recap shows. (2026-12-17, issue 3500)
- **The photo prints out of the back of the camera,** not its top. "the camera photo is supposed to print out back not top" (2026-12-22, issue 3901, switch `printBack`)
- **The score card follows the photo a little sooner:** the print is seen, then the card, with no long wait and never over at once. "the score card should popup slightly faster after photo pops up" (2026-12-22, issue 3901, switch `cardSooner`)
- **Foam covers the whole cat** except eyes and mouth, with no gaps in the same places. (2026-12-16, issue 3336)
- **Claws:** every nail shows through the water and one is highlighted at a time. (2026-12-16, issue 3324)
- **Guide arrows update at once.** An arrow for something the player no longer needs goes the same moment; after any cat is picked up the arrow points at the tub. (2026-12-16)
- **Wash arrows are the game's real arrow picture and never outlive their step:** the bow's and the camera's are gone when the step or wash is done or given up. "make the arrow better and actually dissapear when step or wash is done/give up on", "same with fixing camera arrow" (2026-12-22, issue 3918, switch `tapArrow`)
- **No goal card after the fixed goals.** No endless "Wash N cats" card or arrow once the guide's goals are done. (2026-12-21, issue 3734)
- **Tutorial tips stop after the first cats.** "Take the cat" does not pop up again past the first goal, and not on a hire step; there the arrow leads to Helpers, then Hire, until tapped. (2026-12-21, issues 3798, 3806)
- **A finished Main Quest pays by itself,** on every device: Done! shows, the coins fly in plain view and the next quest comes up, with nothing to tap. "All the main quests were supposed to be auto-claimed when finished, especially on mobile, instead of having to manually click." (2026-12-25, issue 4575, switch `mainQuestPays`; replaces the tap on Claim of 2026-12-24, issue 4297). The daily and weekly quests in the Quests window keep their Claim.
- **A goal done in a window closes it,** so the goal card shows it done and the next goal at once. (2026-12-21, issue 3807)
- **Tap targets are easy, not just bigger:** put the button by the thing it acts on (Take sits on or right under the cat) and make it easy to see. (2026-12-16)
- **Take shows only when close:** the Take button comes only a few steps from the counter cat and goes when the player walks away; never from across the spa. "it then sticks on screen from far away even if you walk away which it shouldnt should only show when close enough" (2026-12-17, issue 3491); again "take button sticks on to screen too far away" (2026-12-19, issue 3568)
- **Take goes to the cat in front of the player:** the Take button moves to the counter cat the player steps in front of and faces, not the last one. "the take button feels too sticky to last cat I am clearly infront of the one on the right but its still hovering the left" (2026-12-21, issue 3732, switch `takeFace`)
- **The patience bar stops when the wash starts;** waiting cats do not leave while the player washes or reads a card. (issue 1247, 2026-12-15) **Except a bar that is as good as empty: that cat leaves,** also during a wash. "Some cats hit 0 patience and they just get stuck on 0 patience. Make sure they actually leave." (2026-12-25, issue 4633, switch `emptyLeaves`)
- **No unskippable cutscene, no camera or cat turning by itself** against the player. (2026-11-23)
- **The wash camera holds still while the player works:** it never shifts a moment after a click or a tap. "sometimes camera slightly moved to side when clicked" (2026-12-22, issue 4011, switch `viewSteady`)
- **Rarer cats pay more, but no tier dwarfs the rest.** (2026-12-09)
- **Cleaner cats get a shorter wash, dirtier and rarer cats more steps.** Scrub, bow and photo are on every wash; the dry, the claws and the perfume are extras that come with dirt. "don't always give the full minigames for less dirty cats ... make the drying/perfume/nail clipping steps not mandatory" (2026-12-21, issue 3804, switch `dirtSteps`)
- **The perfume comes before the bow, and it is plain that it has started:** the bottle floats beside the cat and puffs until the first press, as the blow dryer waits. "the spray step should come before the bow and its also not obvious its started", "have the perfume bottle like floating in air waiting for start of step ... like how blow dryer does" (2026-12-22, issue 3905, switch `sprayFirst`)
- **The wash has its own upbeat song,** like the store page video's, not the calm spa music. "make a different music track play during the washing minigame not the same spa chill music make it more upbeat like the homepage video" (2026-12-22, issue 4021, switch `washMusic`)
- **Hints are on by default.** They already are (`SettingsRules.DEFAULTS`); a guide mark missing for him means his own Hints setting is off, so ask that first. (2026-12-22, issue 3904)
- **More than one customer,** so the player picks who is next. (2026-11-23, his lean, built)
- **A cat picked from the recap's waiting faces is only picked up,** never walked to the tub by itself; the player carries it there. (2026-12-17, issue 3503)
- **Patience bars run faster and every bar moves,** lower tier cats too: "make the patient bars like 30% faster and the lower tier cats don't seem to move at all" (2026-12-23, issue 4183, switches `barsFaster`, `barsMove`)
- **Give up always works and clears the customer too:** "if someone gives up the waiting customer stays which fills up all waiting spots" (2026-12-23, issues 4169, 4170, switches `giveUpSure`, `giveUpClear`)
- **The first wash goal is 2 cats in all,** the tutorial cat and one more: 4 was "a little too repetitive for start" (2026-12-23, issue 4134, switch `firstTwo`)
- **The goals are called Main Quest.** (2026-12-23, issue 4175, switch `mainQuest`; the name was the thread's pick on his "main quest, or storyline")
- **The Market goal ends with an item in hand,** the first one free: "make first item a scripted free one" (2026-12-23, issue 4172, switch `marketFree`)
- **An arrow points at a cat only when the current quest needs one,** and never while the tutorial cat is still in its crate: "wait until on counter" (2026-12-24, issue 4277, switch `takeSat`); "it's pointing at a cat when my next main quest is open a playtime gift, so it makes no sense" (2026-12-25, issue 4584, switch `questArrow`)
- **One arrow per step:** "no need 2 arrows for the camera tutorial step" (2026-12-23, issue 4129, switch `photoOneArrow`)
- **A new part is taught when the player reaches it,** with a short pointer: Equip Best the next time Pets opens after the first crates (issue 4168, switch `bestPoint`), expeditions once the Cat Hotel opens (issue 4202, switch `tripTeach`). (2026-12-23)
- **No blank moment on the way into the wash:** the tutorial kitten hops into the tub as every customer cat does (issue 4130, switch `sudsHop`), and the wash opens with a quick scene, "not just the plain blue screen for a second" (issue 4179, switch `bubbleVeil`). (2026-12-23)
- **The blow dry shows a "very gentle ripple in fur",** never jittery. (2026-12-23, issue 4176, switch `furRipple`)
- **Pets walk without a jingle:** "turn that off" (2026-12-24, issue 4303, no switch)
- **Playable on every device:** phone, PC and controller, each with its own button guides. (2026-12-16)

## The bar the polish rounds used
Not Derek's words; the pass mark the polish thread set (2026-12-15): nothing blocks a child, and no wait in the loop is over 1 second. A change to the loop is timed against it. Method and numbers: project memory `wash-loop-polish`.
