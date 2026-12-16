# Store page readiness (Growth-Agent, 2026-12-01, issue 1444)

Status of every game page item before Derek says go live. Nothing here has a price, sales or player number. "Derek" means a step only the owner can do (Creator Hub account steps); the rest is done or can be done by a thread.

| Item | Status | Where it is | Next step |
|---|---|---|---|
| Icon (512 by 512) | Ready, passed the image gate | `store-page-uploads/1-icon` in the Growth-Agent shared folder, README says which file | Derek uploads icon A with the title; alternate icon E is held for an Experiments test after launch |
| Detail page images (eight, 16 by 9) | Ready, passed the image gate | `store-page-uploads/2-detail-page-images`, README has the order | Derek uploads in the README order |
| Home page thumbnails (four) | Ready, passed the image gate | `store-page-uploads/3-homepage-thumbnails` | Derek uploads all four; Roblox keeps the best per group |
| Description | Rewritten 2026-12-08 (issue 2254) after reading top games; search words added 2026-12-15 (issue 3097) | `assets/clean-a-cat/store/description-2026-12-10.txt`, notes in `store-copy-2026-12-08/description.md` | Derek pastes it in Creator Hub and re-reads the saved page |
| Title and genre | Title is `Clean a Cat: Wash and Bathe Cats` with the tag in front (issue 3097; not on the page until Derek pastes it). Genre: Simulation with Tycoon as the subgenre unless Creator Hub lists an animal or pet care subgenre | `description-research-2026-11-29.md` | Derek picks in Creator Hub |
| Maturity label (questionnaire) | Answers written, expected label Minimal | `docs/growth/maturity-questionnaire-answers.md` | Derek fills it in; it must be in before `crateShop` goes on live |
| Paid random item odds | Shown in words before Buy (rule 9) | Crate window, `oddsLook`; policy check in `docs/reviews/` | Recheck the policy file once the live ids exist (go-live checklist 0.2) |
| Server size | Six | `docs/growth/owner-settings.md` | Derek sets it in game settings |
| Private servers | Price set once on promotion day | `docs/growth/private-servers.md` | Derek |
| Group and social links | Not yet checked for secrets or wrong links | The game page | Derek checks no private text; Growth-Agent reads the page back |
| Passes and products on live | Not created until Derek's word | store-setup workflow, live target | Gameplay-Engineer after his go ahead |
| Group art (Creampuff Games banner and icon) | Drafts by Model-Agent | `Model-Agent/group-brand-2026-11-30/` | Derek uploads; not part of the game page |
| Uploads load in the live game | Not yet checked on live | Rule 18 | After promotion: check each image loads on dev, then live |

## Wording rule (issue 3089)
- [ ] No other game's name, character or look in the title, description, tags, thumbnails or ads (original IP; plain words only).

## Walk-in spa before launch (Derek's decisions page, 2026-12-06)
The walk-in spa (issue 1890) ships before launch, so the four Home thumbnails, the detail images and the page video must show the new spa. Once 1890 is on dev, Model-Agent recaptures any picture that shows the old spa front, each passes the image gate again, and the page video (issue 1798) is cut from the new spa.

## Open for Derek (account steps)
Uploads (icon, eight detail images, four thumbnails), maturity questionnaire, server size, private server price, links check, genre pick. Everything else waits on his go ahead to live.

## What I will do next
Once Derek has uploaded the art, read the game page back and tick the rows. If Gameplay sets the newer description, read it back and compare it with the text in `description-research-2026-11-29.md`.

## Derek's launch answers (2026-12-02)
- Launch sale keeps the crossed-out regular price, with a planned end date.
- The Starter Pack countdown stays (per player, time limited); `starterNoClock` is not on at launch.
- The free gift pet rewards a group join only, for now (`giftGroupOnly` with `giftStand`).
