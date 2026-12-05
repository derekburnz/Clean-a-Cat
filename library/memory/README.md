# memory

Empty in the template. During setup the coordinator writes two files here, and Sync-Agent keeps them word for word equal to the project's own:

- `project-instructions.md`: the project instructions as saved in the Claude project.
- `project-memory.md`: the project memory index (`MEMORY.md`).

Each memory topic gets its own file beside them, linked from `project-memory.md`.

Why: a Claude project can be lost or remade. These copies let a new project start where the last one stopped. Never save a secret here.

## Topic files

Since 2026-12-05 the new project's MEMORY.md is a short index, so `project-memory.md` is that index and the key facts live in the two key-facts files.


The live memory page (`project-memory.md`) holds only current key facts, so this list indexes every topic file kept here (generated 2026-12-04 from each file's description). Older files hold history and can be out of date; the newest date wins.

- [key-facts-derek-calls](key-facts-derek-calls.md): Current stage, launch date and Derek's standing calls (project memory part 1, 2026-12-05)
- [key-facts-process](key-facts-process.md): Studio machine, publishing, switches, review rules and tooling facts (project memory part 2, 2026-12-05)
- [new-project-setup-2026-12-05](new-project-setup-2026-12-05.md): Progress of the move to the new project and what waits on Derek
- [project-memory-2026-12-04](project-memory-2026-12-04.md): The old project's full key facts page, kept as history; project-memory.md is now the new project's index
- [art-and-models](art-and-models.md): Clean a Cat art style, Derek's feedback on mud, baths, store art and the spa staff (Jo, Sam, Lou) and the review rules
- [back-wall-hotel-2026-11-27](back-wall-hotel-2026-11-27.md): Derek's 2026-11-27 calls on the back wall (VIP Room removed, one back door, tape with no pink), the Cat Hotel models and the customers' arm bug
- [before-live-checks](before-live-checks.md): What must happen before tubBuilds, crateShop, the gift stand and onboardingFunnel go on LIVE (Review-QA and Growth notes, 2026-11-25 ET)
- [bigger-spa-counter](bigger-spa-counter.md): Derek's 2026-11-26 ask for a bigger spa building and a counter window for waiting cats: the models, switches, sizes and spots (issue 746)
- [buy-pictures-1122](buy-pictures-1122.md): Derek's rule that no two buyable items share a picture (issue 1122, 2026-11-27), the audit, the 25 pictures and who wires them.
- [cat-faces-and-bows](cat-faces-and-bows.md): Derek's 2026-11-26 notes on the cat models: where a bow sits, the cream cat's mouth, round cheeks in place of the eye strips, carriers at the counter
- [chrome-icecloak-account](chrome-icecloak-account.md): Derek's rule for Claude in Chrome on Roblox pages: use the icecloak account, only for jobs he asked for, no uploads until the image gate passes
- [crate-pets-883](crate-pets-883.md): The eight crate pets remade for issue 883 (2026-11-27): names, PR, portrait ids, and the rename and old model removal order.
- [creampuff-group-brand](creampuff-group-brand.md): Where the Creampuff Games Roblox group banner and icon art lives and how it was made (2026-11-30)
- [customers-and-carriers](customers-and-carriers.md): Derek's 2026-11-25 asks to rework the customers (look and walk in) and the cat carrier, what was chosen and who does what
- [customers-floating-parts](customers-floating-parts.md): Why Clean a Cat customers drop body parts, and the Cat Cafe way that fixes it (issue 1390, 2026-11-30)
- [derek-evening-answers](derek-evening-answers.md): Derek's last plan page answers, 2026-11-25 5:51 to 6:09 PM ET, and his done tick - quests, visiting, group pet and asks, recap, HUD, bows, look, store art, first event, the four last questions
- [derek-money-answers](derek-money-answers.md): Derek's monetization answers (2026-11-25 on) - Robux crates, paid skips on any build, five passes incl. Extra Worker (brings Lou), pet slot pass, 72h starter pack
- [derek-nov26-answers](derek-nov26-answers.md): Derek's plan page answers of 2026-11-26, morning (starter pack 199, no helper XP, like row, like ask, icons A and E, dev passes first, group key) and afternoon (bow stays, purchase ask, no RbxSync)
- [derek-nov26-setup-answers](derek-nov26-setup-answers.md): Derek's plan page answers of 2026-11-26 5:17 to 5:23 PM ET - head piece bows smaller and on the top right corner, live notifications on promotion day, we make passes, products and store art uploads ourselves, private servers 50 or 25, questionnaire last
- [derek-nov27-last-round](derek-nov27-last-round.md): Derek's answers to the 12 "last round" plan page questions, 2026-11-27 8:02-8:12 AM ET, where they differ from our picks, and the issues filed.
- [derek-plan-answers](derek-plan-answers.md): Derek's gameplay answers on the plan page and in chat, 2026-11-24 and 11-25 ET - playstyle (busy spa plus collection), bench and pay, cats leave when the heart bar is empty, helpers and stations, steps, pets, staff rename
- [derek-playtest-notes](derek-playtest-notes.md): What Derek liked and disliked in his playtests of rival games (My Pet Salon, Capybara Onsen, the horse game, Clean Everything, Restaurant Tycoon 3, Barber Simulator, Puppy Spa, Pet Store Tycoon) and the game shape he leans toward
- [dev-state-ui-gate](dev-state-ui-gate.md): How to build the UI gate with every dev switch on at once, which CI does not do; found the 2026-12-01 phone UI issues 1459 to 1465
- [dev-switches-and-handoff-2026-11-26](dev-switches-and-handoff-2026-11-26.md): Dev switches turned on 2026-11-26, the notification string and key setup, and the Gameplay-Engineer handoff files
- [dev-switches-turn-on-themselves](dev-switches-turn-on-themselves.md): Since PR 1458 (2026-12-01) a new switch goes on in dev by itself on the next automatic publish; threads do not run the flags workflow by hand
- [feedback-no-engagement-questions](feedback-no-engagement-questions.md): Derek wants no "tell us in the comments" style questions in Creampuff Games group posts until the group is bigger
- [growth-role-notes](growth-role-notes.md): Growth-Agent's key lane rules and playbook map, so a fresh Growth thread starts fast
- [growth-voices-and-videos](growth-voices-and-videos.md): Derek's rule to use the voice studio repo for voices (not ElevenLabs) and where the 2026-11-24 video notes are
- [helper-portraits-shop-art](helper-portraits-shop-art.md): Helper portraits (smooth busts) and Robux shop card pictures of 2026-11-27 (issues 1036, 1030): ids, how they are made, gate lessons.
- [hud-revamp-2026-11-26](hud-revamp-2026-11-26.md): Derek's HUD revamp of 2026-11-26: tidy grid, pills, build window, helper popups, counter line, starter ad numbers
- [memory-archive-2026-12-01](memory-archive-2026-12-01.md): Clean a Cat memory: full detail before the 2026-12-01 slim-down
- [milestone-1-models](milestone-1-models.md): Model-Agent's milestone 1 work (issues 527, 670 and 688): what is merged, what is left, the order, and the standing calls from Derek, Review-QA and Motion-FX
- [model-agent-queue](model-agent-queue.md): Model-Agent's finished work held while Derek's account is moderated (2026-11-27): the PR order and where each piece waits.
- [model-qa-checks](model-qa-checks.md): Which checks every Clean a Cat model must pass, the EL4CTEO Blender skills Derek asked about on 2026-11-24, and the gap that was found
- [moderation-hold-2026-11-26](moderation-hold-2026-11-26.md): RESOLVED 2026-11-27 6:31 AM ET (appeal granted). Derek's Roblox account was suspended over our ThumbsUpFilled icon; image gate lessons stay
- [motion-hooks](motion-hooks.md): Moment names, attributes and model parts that Motion-FX's effects and sounds hook onto for the issue 528/529 moments (agreed 2026-11-25 ET)
- [my-pet-salon-likeness](my-pet-salon-likeness.md): Derek is fine with Clean a Cat playing like My Pet Salon and wants it done better; do not keep raising the likeness as a caution
- [no-events-before-launch](no-events-before-launch.md): Derek 2026-12-01: no advent, Christmas or live-event work until the game is out; close event PRs
- [open-asks-owner-2026-11-26](open-asks-owner-2026-11-26.md): Open asks on the owner as of 2026-11-26 6:12 PM ET (none), what is ours, what not to remind him of
- [plan-page-howto](plan-page-howto.md): How Planning-Agent reads, rebuilds, tests and republishes Derek's plan page and edits the one page design doc; database ids; lessons learned
- [planning-history](planning-history.md): History of how planning closed (2026-11-23 to 11-25 ET): the early design lean, the Design-Agent pause, playtests closed, playstyle picked, plan page done
- [planning-status](planning-status.md): Where planning stands - CLOSED 2026-11-25, game in BUILD; plan page v56 (new link 2026-11-26), all 78 questions answered, the four setup steps still Derek's and where every answer is saved
- [prepush-chain](prepush-chain.md): Never pipe prepush.sh into tail inside a && push chain: the pipe hides its failure and the push still runs.
- [process-choices-2026-12-03](process-choices-2026-12-03.md): Derek's option B on the twelve process ideas (2026-12-03): shared small PRs, Template line on decisions, idea sessions after launch
- [project-setup](project-setup.md): State of the Roblox game template setup (README "setup" flow), Derek's setup answers and what still waits on him
- [promo-no-fur-clumps](promo-no-fur-clumps.md): Derek's rule that the dirty cats' fur clumps and puffs stay out of ads, thumbnails, icons, videos and social images
- [reel-soysaucedev-polish](reel-soysaucedev-polish.md): Notes on the soysaucedev Instagram reel Derek sent 2026-11-26 (a polish checklist), what could and could not be read
- [reference-cat-cafe-repo](reference-cat-cafe-repo.md): Pointer to Derek's earlier cat cafe game repo, the reference he means when he says cat cafe
- [review-qa-working-notes](review-qa-working-notes.md): How Review-QA-Agent works in this project: verdict format, merge duty, visual QA rubric, where its files live
- [review-scope-non-author](review-scope-non-author.md): Which PRs any non-author thread may review (Derek option B 2026-12-03, issues 1533/1534); Review-QA keeps the rest
- [roblox-age-rules](roblox-age-rules.md): Roblox maturity rules for a cat spa (hangouts, private spaces) and the Kids and Select gate a new game must pass to reach players under 16, read 2026-11-23
- [roblox-research-howto](roblox-research-howto.md): How to read Roblox game stats from a cloud thread (search API through web fetch, tracker sites), since plain curl to Roblox is blocked
- [save-safety-and-guards-2026-12](save-safety-and-guards-2026-12.md): Save safety across old and new servers (last live build, fixture script, saveKeep, promotion-day rule) and the live-run guards merged 2026-12-01
- [special-cats-and-dirt-levels](special-cats-and-dirt-levels.md): Model-Agent's drafts from Derek's 2026-11-25 playstyle pick: dirt levels on the dirty cats, six special customers' cats and their built-in pieces, the finished VIP Room
- [starter-pack-contents](starter-pack-contents.md): Starter pack contents and look as of 2026-11-27: Golden Sponge out, Second Builder in, Midas golden pet hero, 199 Robux, true saving from live prices.
- [store-art-dev-ids](store-art-dev-ids.md): Asset ids of the store icon and four thumbnails uploaded to the dev game page on 2026-11-26.
- [store-art](store-art.md): Clean a Cat store icon and thumbnails: the look Derek picked, where the files are, his thumbnail order of 2026-11-26 and what still waits on him
- [studio-blocks-dev-publish](studio-blocks-dev-publish.md): An open Studio window on Clean-a-Cat-Dev (even Play only) makes the automatic dev publish fail with HTTP 409 "server is busy"
- [studio-open-blocks-dev-publish](studio-open-blocks-dev-publish.md): An open Studio window on the dev place makes the automatic dev publish fail with HTTP 409 "Server is busy"
- [studio-pc-remote-control](studio-pc-remote-control.md): Which device entry to use when starting Remote Control for Studio; the project's default folder is on the laptop, not the Studio PC.
- [studio-switch-store](studio-switch-store.md): Studio playtests of the dev copy read their own switch store (CleanACat_Flags_dev); it must be kept in step with dev or Studio checks run a different game
- [studio-test-movement](studio-test-movement.md): How Studio test runs move the character without getting stuck on walls (Derek's ask 2026-11-26); path helper, banned methods, where the skill and helper live
- [suds-models](suds-models.md): Model-Agent's Suds and opening scene models, plot spots, the group portrait id, and two limits (Images cannot be archived, Model-Agent does not edit SpaLayout).
- [suds-opening](suds-opening.md): Derek's decisions of 2026-11-24 for the game's opening (a watched truck intro, a muddy kitten in a brown box, washing him is the tutorial, he becomes Suds) and Suds as a four legged mascot; what is built and what is still open
- [switches-2026-11-24](switches-2026-11-24.md): Feature switch log for 2026-11-24 ET: Derek's rule (off on live, on in dev for his testing) and which switches went on in dev that day
- [switches-2026-11-25](switches-2026-11-25.md): Feature switch log for 2026-11-25 ET: every switch turned on in dev that day (wash, customers, pets, builds, quests, passes, visiting) and what each waits on
- [switches-2026-11-26-evening](switches-2026-11-26-evening.md): Dev and studio switch changes from 6 PM ET on 2026-11-26 (washScreen, catWalkStand, trailBold, boxGuide, pillPointer) and the Studio scope copy.
- [switches-2026-11-26](switches-2026-11-26.md): Feature switch log for 2026-11-26 ET: the respawn camera retest, switches turned on in dev that day, and the ones still off or coming next (hudTidy, counterLine, bigSpa)
- [switches-2026-11-27](switches-2026-11-27.md): Log of every feature switch set in dev on 2026-11-27 (ET), one line per flags run.
- [switches-2026-11-28](switches-2026-11-28.md): Live switch changes on 2026-11-28 (ET), dev and live, with flags.yml run ids
- [switches-2026-11-29](switches-2026-11-29.md): Live switch changes on 2026-11-29 (ET), dev and live, with flags.yml run ids
- [switches-2026-11-30](switches-2026-11-30.md): Dev switch flips on the night of 2026-11-29 ET (Nov 30 UTC) by flags.yml run number, plus switches waiting on a publish
- [switches-2026-12-01](switches-2026-12-01.md): Dev switch state and the auto-on job after 2026-12-01 (hold list, what is off in dev on purpose, Studio store behind)
- [switches-2026-12-03](switches-2026-12-03.md): Dev switch changes on 2026-12-03; all split and A/B tests off on Derek's word
- [threads-roster-2026-11-26](threads-roster-2026-11-26.md): Roster and remake of the eight threads (2026-11-26): models, effort, handoff files, file cap
- [tools-deep-dive](tools-deep-dive.md): Result of the 2026-11-24 deep dive into open source Roblox tools and skills for UI and all-device quality; Derek's picks, the tasks opened (178 to 186) and what is parked
- [ui-icons](ui-icons.md): HUD icon style (Derek 2026-11-24), upload rules, and the 2026-11-27 image gate after Derek's account was suspended over a thumbs up icon.
