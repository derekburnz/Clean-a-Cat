# Audit of Derek's asks since the last audit (2026-12-22 5:37 PM to 2026-12-24 9:57 PM ET)

Issue 4351. Written overnight 2026-12-25. It follows [the audit of 2026-12-22](2026-12-22-asks-audit.md). Live was not touched: it stays on version 118.

Derek's words that started it (2026-12-24 9:57 PM ET): "continue going on with any quality checks/review overnight that can be done without my pc being online or checking things that might be useful".

## How it was checked

- Every message Derek wrote in the coordinator chat in that time was read and matched to an issue by his words.
- Each issue was matched to its merged pull request, and the pull request's "limits" were read against his words.
- For each game ask the code that ships was read, with the switches as they are in live, not the issue's state. The order of the first goals was played through in a test with live's real switches.
- Switch state: `flags.yml` compare (run 51713364729, 2026-12-24 9:58 PM ET). Live's code: version 118, main 90546232. No game file differs between it and main 937e3737, so dev and live run the same game.
- Not checked here, because it needs the PC: how each one looks and feels in the running game.

## Result in short

- **143 issues carry an ask of his from this time or come straight from one.** All 143 are closed and shipped. None is waiting.
- **Dev and live match.** 1235 switches, 1231 the same. On in dev only, on purpose: starterAlways, ownerTest, figureWatch (test tools) and firstSure (waits until no live server runs an old build). On in live only: none.
- **Two real gaps, both in live 118 too.** Each was a fix that covered the case he saw and not the ones beside it.
- Nothing he asked for was undone by a later change, other than by his own newer word (the muddy cat goal, the special visitor goal and the before and after picture).

## Gaps found

| Issue | Gap | His words |
|---|---|---|
| 4364 (PR 4373, merged; switch `crateOneLine`) | One crate still showed two or three pop ups. The three earlier fixes each covered one giver (the Daily card, a town gift, a special visitor). A bought crate, the group gift crate, the 30 minute crate, the welcome back crate, a Snow Crate and a calendar door still showed it twice, and Suds's card could say it once more. The words also sent the player to "your spa floor" or "your tub", where no crate has stood since crates moved to Pets. | "after clicking claim it pops up twice its repetitive only needs 1" (2026-12-23), "just make it one" (2026-12-24) |
| 4365 (switch `stuckAfford`) | After 45 seconds with nothing done, the big idle hand pointed at Build for a goal the player can't pay for. The yellow arrow had learned to wait, the hand had not. | "don't keep showing arrow pointing to build for cat hotel unless they can afford it" (2026-12-24) |

## Small things seen, not gaps

- A customer goes home with an empty carrier when a wash is given up while the counter is full (limit noted in PR 4215).
- The goals "Open a crate" and "Open 1 crate" are nearly the same goal, some steps apart.
- The CatPass tab's card in the Shop shows a Robux price and opens the CatPass window, not Roblox's prompt. Derek asked for the prompt at once on the x2 coins button and the Starter Pack (issues 4135, 4139), not here. Left as it is: that window shows the 30 rewards being sold.
- One rainbow cat video from before his call of 2026-12-23 ("stop using same rainbow") is still scheduled on YouTube for 2026-12-26 4 PM ET; it went out on Instagram and TikTok on 2026-12-23. All ten scheduled captions name the game, as he asked.
- Parked leftovers now settled: the heart shaped hidden mark (issue 3437) and the late labels in the wash (issue 3438) were fixed already; codes tab first and the notify ask are on in live. The doubled step words (issue 3226) still need a look on a real phone.

## Every ask

"Half" means it shipped and left a gap, fixed by the issue named.

| Issue | Ask | Pull request | Switch | State in live 118 |
|---|---|---|---|---|
| 4003 | Give the Index the same scroll bar as the other windows | 4046 | - | done |
| 4004 | Line up the goal card with the coin pill (it still sits left) | 4041 | `goalSnug` | done |
| 4005 | Hide the Spa button while a menu is open and rename it Teleport Spa | 4043 | `teleportSpa` | done |
| 4006 | Make the crate Open button smaller so it clears the % button | 4039 | `openRoom` | done |
| 4007 | Full check red: map check still expects the old second back doorway | 4015 | - | done |
| 4008 | Fix advent doors highlighted before their day | 4044 | - | done |
| 4009 | Fix the wash 2 muddy cats goal stuck on 1/2 | 4033 | - | done |
| 4010 | Add a goals funnel: see which goal players stop at | 4025 | `goalFunnel` | done |
| 4011 | Stop the wash camera moving to the side on a click | 4057 | `viewSteady` | done |
| 4012 | Remove the lag on a helper's Level up | 4036 | `levelSnappy` | done |
| 4013 | Keep maxed tools and the bow showing in the Tools tab | 4040 | `toolsMaxed`, `toolSteep` | done |
| 4014 | Make tool upgrades cost more, later levels most | 4040 | `toolsMaxed`, `toolSteep` | done |
| 4016 | Fix the second builder standing stuck beside the first | 4048 | `builderOne` | done |
| 4017 | Spa decor Shop: show wallpaper prices red when coins are short | 4045 | `shortEvery` | done |
| 4019 | Fix the cat not turning in the scrub when the front is clean | 4055 | `turnSure`, `brushTurn` | done |
| 4020 | Make the cat turn while brushing too | 4055 | `turnSure`, `brushTurn` | done |
| 4021 | Play an upbeat song during the wash | 4027 | `washMusic` | done |
| 4022 | Remove the Index stamp pop ups | 4026 | `stampQuiet` | done |
| 4023 | Make in progress builds more obvious in the Build window | 4059 | `buildNow` | done |
| 4024 | Make the open crates goal 1 crate and point at Pets only with a crate | 4033 | - | done |
| 4028 | Fix the event start notification: it never sends, and live has no message string | none | - | fixed by a message string in Creator Hub, no PR |
| 4029 | Final test run on the PC: see every 2026-12-22 fix working on dev, then live | none | - | run done on the PC |
| 4030 | Turn on codes tab first and paid crate sales on live, as Derek was told | none | - | both switches on in live now |
| 4031 | Find and fix lag that builds up in Pets, Index and Build over a long session | 4064 | `leakQuests` | done |
| 4049 | Let the Second Builder pass run any two builds at once | 4058 | `anyTwoBuilds` | done |
| 4050 | Show a second builder working at the second build | 4061 | `builderTwo` | done |
| 4052 | Show a whole pet tile and its Fuse pill in Pets on a small phone | 4063 | - | done |
| 4053 | Fill the blank under a short pet tile that shares a row with a tall one | 4063 | - | done |
| 4054 | Make the free pet for joining the group obvious with a big sign board | 4062 | `freePetSign` | done |
| 4065 | Research: review Instagram post Dgbh0ZTkXSo and save what is useful | 4066 | - | done |
| 4072 | Add the skill finder skill (find-skills) so threads can look for a skill a task needs | 4074 | - | done |
| 4073 | Clean up the library: delete old files, only CLAUDE.md at the top, update the md pages | 4086 | - | done |
| 4075 | Research: review icm-architect and list where our design and process can improve | 4081 | - | done |
| 4076 | Add read cost and dead path report scripts for the library | 4081 | - | done |
| 4077 | Add a walk test, read budget and dead path check to the 3 day tidy pass | 4093 | - | done |
| 4078 | Cut the preference pages each area reads by default | 4095 | - | done |
| 4079 | Write "if you change this" notes for the six hot shared files | 4094 | - | done |
| 4087 | Copy the reel's method for studying similar viral content and run it once | 4090 | - | done |
| 4091 | Test video with the similar content study changes (one muddy cat to fluffy) | 4265 | - | done |
| 4102 | Check Studio, dev and live match after the live push and test PC, phone and controller | 4111 | - | done |
| 4104 | Add the Instagram skill pack learnings to our video and social guides | 4105 | - | done |
| 4106 | Make one moving words video as a draft (new style test) | 4122 | - | done |
| 4107 | Growth: set the Instagram profile to the playbook's setup (name field, three pins, covers) | none | - | set in his browser; pins and covers are phone only |
| 4108 | Add message, comment and story tactics to the Instagram playbook, read the Python engine reel | 4112 | - | done |
| 4113 | Read the video agent skills repo and save what is useful | 4115 | - | done |
| 4118 | Vet the lostandlucky ICM reel and write down the grain of salt rule | 4119 | - | done |
| 4121 | Study Instagram reels in our niche and make a close-up draft with a new cat | 4122 | - | done |
| 4126 | Story video draft with the fire cat, and save the cooler cats call | 4127 | - | done |
| 4129 | Fix two arrows on the photo camera step | 4150 | `photoOneArrow` | done |
| 4130 | Fix Suds's hop into the tub not showing in the tutorial | 4149 | `sudsHop` | done |
| 4131 | Fix the three blotches on muddy Suds in the tutorial result card | 4157 | - | the before picture is gone (4173), so the blotches are too |
| 4132 | Story video draft with Comet, and correct the which cat rule | 4133 | - | done |
| 4134 | Shorten the first goal to 2 cats washed | 4152 | `firstTwo` | done |
| 4135 | Make the x2 coins menu button open the buy prompt right away | 4147 | `boostBuyNow` | done |
| 4136 | Fix open daily gift goal: open the Daily page and let today's gift be claimed | 4155 | `dailyGoal`, `cratePopOnce` | done |
| 4137 | Fix daily gift prize pop up showing twice after Claim | 4155 | `dailyGoal`, `cratePopOnce` | **half**: only the Daily card, see 4364 |
| 4138 | Show the Starter Pack in the Passes tab's top row while it is on offer | 4156 | - | done |
| 4139 | Make the Starter Pack card's price button open the buy prompt, info opens the window | 4156 | - | done |
| 4140 | Fix tap outside a Shop sub window so it goes back to the Shop | 4154 | `tapOutBack` | done |
| 4141 | Use only the top bar for building and finish in the Build window | 4158 | `buildOne` | done |
| 4142 | Fix the first build's finish scene: nothing drops in, lights up or hammers at the tub | 4153 | `finishShow` | done |
| 4144 | Clear the Find your gift arrow at once when the gift is claimed | 4151 | - | done |
| 4145 | Show one pop up when a gift lands on a crate | 4151 | - | **half**: only a town gift, see 4364 |
| 4146 | Make every Pets box the same size and close the gaps between slot bars | 4161 | `petEven` | done |
| 4159 | Check every build's finish for the tub faults: no drop, no light on landing, no builder | 4163 | `finishEvery` | done |
| 4160 | Get the "in this world" trend voice for free | 4162 | - | done |
| 4164 | Cap the camera's zoom out a little closer | 4174 | `zoomNear` | done |
| 4165 | Show the bow in pictures of washed cats | 4254 | - | done |
| 4166 | Fix camera showing the middle of the map during a wash | 4184 | `introNoWash` | done |
| 4167 | Make an early goal buy and use Bubble Shampoo | 4232 | - | done |
| 4168 | Point new players to Equip Best in the Pets window | 4230 | `bestPoint` | done |
| 4169 | Fix Give up button that sometimes does nothing | 4215 | - | done |
| 4170 | Fix waiting customer who stays after a Give up | 4215 | - | done |
| 4171 | Keep town stand names showing when the HUD is in front | 4189 | `titleStay` | done |
| 4172 | Add a free first Market item to the Market goal | 4218 | `marketFree` | done |
| 4173 | Show only the clean picture on the result card, no dirty to clean wipe | 4197 | - | done |
| 4175 | Rename goal to Main Quest everywhere players see it | 4219 | `mainQuest` | done |
| 4176 | Show a very gentle fur ripple where the blow dryer blows | 4193 | `furRipple` | done |
| 4177 | Make build finish drops land cleanly: the counter looks janky | 4208 | `dropClean`, `ghostGone` | done |
| 4178 | Fix nothing loading after skipping the loading screen | 4238 | `skipNow` | done |
| 4179 | Make the wash start transition bubbly, not a plain blue screen | 4220 | `bubbleVeil` | done |
| 4180 | Fix free pet stand words once only the 30 minute crate is left | 4204 | `freePetWait` | done |
| 4181 | Fix the x2 coins button gone for 3 minutes after every rejoin | 4229 | - | done |
| 4182 | Put the Index reward goal much earlier, with a first reward to claim | 4232 | - | done |
| 4183 | Speed up customer patience bars 30% and fix low tier bars that stand still | 4191 | - | done |
| 4185 | Remove the Top Players board, What's new board and Fuse three pets goals | 4232 | - | done |
| 4186 | Add Equip now button to prize pop ups for new looks | 4222 | `equipNow` | done |
| 4187 | Fix the pink bow icon so it reads as a bow | 4224 | - | done |
| 4188 | Shorten the Cat Hotel build to 10 seconds | 4201 | `hotelQuick` | done |
| 4190 | Remove the sparkling gold round the Starter Pack | 4216 | `starterPlain` | done |
| 4192 | Keep counter mats always shown, one per counter place | 4207 | `emptyMatHide`, `matStay` | done |
| 4194 | Fix helpers taking cats nobody can see that stack on one spot | 4221 | `helperReach` | done |
| 4195 | Fix customers walking off before the helper has their cat | 4221 | `helperReach` | done |
| 4196 | Make the Fuse all menu better | 4239 | `fuseAllClear` | done |
| 4198 | Post group announcement for the game release and Winter Bells | none | - | post made from his browser, no PR |
| 4200 | Make special visitor patience bars 30% faster too | 4217 | `barsFaster` | done |
| 4202 | Teach the first expedition after the Cat Hotel opens | 4233 | `tripTeach` | done |
| 4203 | Show the amount of each supply beside Use | 4227 | `supplyCountByUse` | done |
| 4205 | Move the Spa Level checklist to a bar on the left side of Build | 4259 | `spaSide` | done |
| 4210 | Take the blue copy of a ready build out: it flickers against other models | 4208 | `dropClean`, `ghostGone` | done |
| 4212 | Make the price under the x2 coins button stand out as a price tag | 4229 | - | done |
| 4213 | Ember and Comet stories in the picked voice | 4214 | - | done |
| 4225 | Judge the NVIDIA NOCA repo for our processes | 4228 | - | done |
| 4235 | Read the stefan_in_tech reel on three rules for agent code | 4237 | - | done |
| 4236 | Script more of the vault checks: go through the 28 lines no script catches | 4240 | - | done |
| 4244 | Write into the repo: no done thread sits idle, a thread stuck on Fable moves to Opus 5.6 | 4246 | - | done |
| 4245 | Find and fix repeating problems, and make the pass repeat | 4251 | - | done |
| 4247 | One line that says if dev, live and Studio are on the same version | 4267 | - | done |
| 4248 | Keep a full check pass ready so a live push takes minutes | 4256 | - | done |
| 4250 | Add the root cause part of the systematic-debugging skill for repeat bugs | 4252 | - | done |
| 4270 | Switch social accounts to the half muddy cat profile picture | none | - | set on all three accounts |
| 4271 | Speed up the screen check before a UI pull request | 4328 | - | done |
| 4272 | Go through Instagram post DhU86UrDHoe, all slides | 4275 | - | done |
| 4273 | Cap how much a window builds per open in the leak check | 4312 | - | done |
| 4274 | Read player feedback every day as routine upkeep | 4276 | - | done |
| 4277 | Hide the Take the cat arrow until the cat is on the counter | 4306 | `takeSat` | done |
| 4279 | Remove the extra brown strip in front of the spas | 4309 | - | done |
| 4280 | Remove the wash a special visitor's cat goal | 4307 | - | done |
| 4281 | One pop up when a special cat leaves a crate | 4302 | `visitorPopOnce` | **half**: Suds still said it a second time, see 4364 |
| 4283 | Fix the blank strip on the right of the Supplies window | 4323 | - | done |
| 4284 | Stop the blow dry finishing by itself when the player waits | 4313 | `dryOwn` | done |
| 4285 | Make the Index redraw build far less | 4326 | `indexKeep` | done |
| 4286 | Make the Build window open build far less | 4330 | `buildKeep` | done |
| 4287 | Make the Snow Globe window open build far less | 4334 | `globeKeep` | done |
| 4288 | Make the Market window open build far less | 4327 | - | done |
| 4289 | Build Spa Level 2 in 30 seconds, not 5 minutes | 4310 | `spaQuick` | done |
| 4290 | Point to the Gift Crate in the Crates window with side arrows | 4333 | `shelfPages` | done |
| 4291 | Remove the wash 2 muddy cats goal | 4307 | - | done |
| 4292 | Fix the Go arrow pointing at an empty counter mat | 4307 | - | done |
| 4293 | Move the Bubble Shampoo goal earlier and add a goal to buy it in Supplies | 4319 | `shampooEarly` | done |
| 4294 | Remove the blank bar under the Starter Pack cat | 4315 | - | done |
| 4295 | Hide the Go arrow at Build until the player can afford it | 4321 | `goAfford` | **half**: the yellow arrow only, see 4365 |
| 4296 | Show achievements in Quests from the start, not after an hour | 4308 | `awardsEarly` | done |
| 4297 | Make finished Main Quests wait for a tap on Claim | 4324 | - | done |
| 4298 | Move the x2 coins offer beside the money counter | 4332 | `boostBeside` | done |
| 4299 | Take the Cat Hotel's building wall down and open the door on finish | 4318 | `doorOpens` | done |
| 4300 | Stop the yellow arrow flashing in the Expeditions window | 4317 | `arrowHold` | done |
| 4301 | Hide 3x Coins in the Shop until 2x is bought | 4316 | - | done |
| 4303 | Turn off Jingle's bell sound when he walks | 4311 | `winterFx` | done |
| 4304 | Show 3x Coins in the same spot once 2x is bought | 4332 | `boostBeside` | done |
| 4305 | Fix Jingle's gold bell left floating in the spa | 4314 | - | done |
| 4337 | Cut the useless wait after every scene in the full check | 4342 | - | done |
| 4338 | Make three ad test campaigns with 12 new ad pictures | none | - | three ads running since 2026-12-24 evening |
