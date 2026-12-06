# Pick the tool from the side table  (2026-12-06, Design-Agent, status: agreed, not built)

Issue 1752. Switch **`pickTool`**, off by default (first session, rule 16). Needs `bowTable` and `washScreen`. Numbers are in `tuning.md` section 21a.

Derek, 2026-12-04: "when switching between cleaning minigame points its not obvious what your holding maybe with the table make them click to pickup proper equipment and then do the activity that way they know what step it is".

**Hook (one sentence):** you grab the sponge yourself, so you always know what is in your hand and which step you are on.

**Core loop**
- Every step (about 5 s): the step's tool glows on the side table, the player taps it, it jumps to the hand and the step starts.
- Every wash: two to five picks, one per hand step (scrub, soap, rinse, claws, brush). The bow step keeps its own pick from the same table (`bowTable`); the picture step has no tool.
- Nothing new per session or week: no reward, no price, nothing saved.

**What the player sees (pictures only, no words)**

| Moment | What shows |
|---|---|
| A hand step starts | The table's three stands hold up to three tools from this cat's own wash: the right one and up to two others, as the 3D tool models (`CleanACat_Tool_Sponge`, `_Shampoo`, `_Shower`, `_Clipper`, `_Brush`). The right tool has the bows' pulsing yellow ring (`BowTableRules.RING`, 1.1 s) and bobs once. The others have no ring and are 30% see-through. The cat does not respond to rubbing yet and the step bar is empty. |
| Tap the right tool | It hops to the hand in 0.2 s, the held tool under the finger shows it (`toolCursor`, HUD/HeldTool), the other tools stay on the table dimmed, and the step's bar and show-how hint start. |
| Tap another tool | That tool wiggles side to side (0.25 s, 8 degrees) and the right tool's ring grows once. No fail, no sound of failure, no lost star, no words. |
| No tap for 4 s | The guiding paw (`showHand`, Icons `Hand`) points at the right tool and taps the air above it. It never picks for the player (tutorial rule). |
| The step ends | The tool hops back to its stand, then the next step's tool gets the ring. |

Which stand holds the right tool is the client's pick and changes from step to step, so the answer is the glow and the tool's shape, not a place to memorise.

**First session:** Suds's wash teaches it. On his first step the paw points at the tool from the start, with no 4 s wait. From his second step on, the 4 s rule holds. No card, no dim, no menu.

**Sizes and fit**
- Each tool's tap box is the bow's (`TAP_WIDTH` 1.2 by `TAP_HEIGHT` 1.4 studs) and never under 44 real px on touch, 36 with a mouse. Model-Agent measured all three stands in view on a 16:9 phone and a 4:3 tablet.
- Fallback, when `bowTable` is off, the prop is missing or a stand's tap box would be off screen or under 44 px: the same three tools as a row of round picture buttons at the bottom centre (60 design px each, 45 real px at the smallest scale, 12 apart), with the same ring, wiggle and paw. The tool tray is hidden today (`autoTool` is on), so the spot is free.
- Controller: the right tool has focus when the step starts, D-pad left and right moves over the three, A picks, and the button picture comes from the device. Keyboard and mouse: a click.
- Reduced Motion: the ring is steady, with no bob and no wiggle; a wrong tap only brightens the right tool's ring.

**Fair timing (server).** The pick is drawn and decided on the client; no new remote. The server already times each hand step for the score out of 5 (`FiveStarRules`). With `pickTool` on it takes a flat 1.5 s off each hand step's time before the score is worked out, never below zero. Reason: a pick takes about 1 s, so it does not cost a star, and a fixed number from a shared rule cannot be faked by a client the way a "my pick took this long" message could. Suds and the first two customers always score 5 of 5 anyway.

**Economy, odds and monetization:** none. Nothing is sold, nothing is random that the player gains or loses from, and pay does not move because the 1.5 s keeps the star times where they are. Workers skip all of it.

**Build scope**

| System | Smallest version | Size | Owner |
|---|---|---|---|
| Pure rules (`PickToolRules`, with specs) | Which tools show, which stand, the 4 s hint, the fallback test, the 1.5 s allowance | S | Gameplay-Engineer |
| Table and row | Tools on the stands with ring, wiggle and hop; the fallback row; step input held until the pick | S | Gameplay-Engineer |
| Score allowance | `FiveStarRules` takes the allowance off a hand step when the switch is on | S | Gameplay-Engineer |
| Hop, wiggle and a soft pick sound | Polish after the first version works | S | Motion-FX-Agent |

**Risks**
- An extra tap a step makes the wash feel slower. Mitigation: the switch, and Growth compares wash time and first-session drop with it on and off on a clean day.
- A child taps the dim tools again and again. Mitigation: the paw at 4 s, and the right tool's ring grows on every wrong tap.
- The table is hidden by a camera angle (the photo camera uses the other side). Mitigation: the fallback row.

**Out of scope for now:** dragging the tool to the cat, a tool menu, scoring the pick, a wrong-pick penalty, more than three tools on the table, new props or pictures.

**Open questions for the owner**
1. Should a wrong tap play a soft "boop"? Recommended: yes, one quiet neutral sound from Motion-FX, never a buzzer.
2. Three tools or only the right one on the table? Recommended: three, because a choice is what makes the step clear; go to one if playtests show little kids stuck.

**Decision line:** `2026-12-06: Each hand step of the wash starts with a tap on the right tool on the side table (switch pickTool, issue 1752). Why: Derek could not tell what he was holding between steps; picking it up makes the step plain without words.`
