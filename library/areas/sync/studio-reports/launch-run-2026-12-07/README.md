# Launch run, stopped early (Studio, main 5b0e7c3, 2026-12-07)

The run was stopped when Derek took over Studio playtesting. It covers only the first join up to carrying the kitten to the tub.

Setup:
- Local `rojo build` place of main 5b0e7c3 on a fresh save.
- The dev switch set: all on except exampleFeature, streetLoadTest, strays, spaVisitors, benchGrow, recapSide, bubbleBath, pawdicure, proBrush, liveEvents, toolCursor, starterNoClock, openingReplay, the split tests, holdout, coinOffer, catVariants and catPassPaid.
- Nothing saved or published. Live not touched. Nothing bought.

## Findings

| # | What | Kind | Capture |
|---|---|---|---|
| 1 | First join is clean: "1/3 Open the box" with an arrow and an "E Open!" prompt on the box. | pass | `01-first-join.png` |
| 2 | After opening: "2/3 Pick him up". After the pick up: "3/3 Wash him". | pass | `02-box-opened.png`, `03-carrying-kitten.png` |
| 3 | Clutter in the first minute. A new player who has not washed a cat yet already sees all of this: the Next goal card "Wash 2 cats" with a big Go, a "Big Tips Day" or "Next event" pill, a red badge on More, and Shop, Build and Settings. | unclear | `01-first-join.png`, `03-carrying-kitten.png` |
| 4 | **Blocker:** the yellow trail line to the tub runs under the shop's front window (x -4 to -2), not through the door (x -14 to -6). A player who follows the line walks into the wall and stops. The door is a few steps to the right. | stuck | `04-trail-line-into-window.jpg`, `05-stuck-on-wall.jpg` |
| 5 | Console at join: `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`, 3 times. The id is not in the repo's text files, so it is in a binary model or comes from Roblox. | console | none |

Studio only, not game bugs:
- A NotifyService stack from MemoryStoreService, which an unpublished place does not have.
- The camera stayed fixed on the street after the opening. Studio's test tool reset it to Scriptable during a long check. Not a game bug.

Not reached: first wash, customers, build, pets, hotel, CatPass, store, look and feel, rejoin.
