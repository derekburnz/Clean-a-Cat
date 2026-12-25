# Speed budget (test phone: iPhone 12)

Owner: Review-QA. Issue #182. Every playtest report checks a build against this page. If a check fails, file a ticket with the numbers. Do not quietly change the budget.

## The test phone and what it cannot prove
The owner's weakest device is an **iPhone 12** (2020, 4 GB of memory). The owner said so on 2026-11-24. An iPad from about the same year is the second device. Both are mid-range devices, not low-end ones, so a pass on them does not prove the game runs on a cheap Android phone. Studio's device preview shows sizes only, not phone speed or memory. Four checks cover that gap:

1. **Layout:** Studio device presets (`rbx-device-simulator-lua`, see `playtest-report`). These prove sizes and safe areas only.
2. **Speed:** the iPhone 12 at Roblox's **lowest and highest** graphics quality. The game must hold 60 fps at both settings, with room to spare. Read it at the start and again after 20 minutes, because Roblox asks for 10 to 15 minutes of play to catch a phone slowing down as it heats.
3. **Memory as a trend:** client memory in the Developer Console (steps below) at the start and after 20 minutes of play. It must stay flat. Growth is a leak and fails, whatever the number.
4. **Real players later:** after launch, the Creator Hub performance dashboard shows the client crash rate. Look closer above 2 to 3 percent. Until someone has a cheap Android phone, this is the only true read on one.

If a weaker phone ever turns up, it becomes the test phone. Change only the line above.

## The budget
These numbers come from Roblox's performance pages (read 2026-11-24). Roblox calls them examples, not hard limits. We keep ours lower, because the iPhone 12 is not low-end.

| What | Budget | How to read it |
|---|---|---|
| Frame time | Roblox: 16.67 ms (60 fps). Ours, a rule of thumb and not Roblox's: in about 100 frames on the iPhone 12, 5 or fewer over 14 ms | On the phone: the MicroProfiler steps below. In Studio on the PC: `rbx-perf-profiling` (PC numbers only) |
| Draw calls, worst view | Roblox example: under 1,000. Ours, an interim flag reset after the first iPhone 12 run: 150, and a rise of 25 percent between milestones | `rbx-scene-analysis` on a full street (`streetLoadTest`) |
| Triangles, worst view | Roblox example: under 1,000,000. Ours, an interim flag reset after the first iPhone 12 run: 200,000, and a rise of 25 percent | same |
| One mesh | 20,000 triangles at most (Roblox's import limit). Props are far less, per `asset-pipeline` | Blender QA sheet |
| Images | 512 by 512 or smaller unless one is a hero picture. A 1024 image costs four times the memory | Model and UI handoff |
| Effects | the phone column of `animation-vfx` section 7 (particles, beams, trails, Highlights, tweens) | Effects handoff numbers |
| Client memory | flat over 20 minutes. Our own rule of thumb, not Roblox's: flag over 900 MB on the iPhone 12. The first run records its minute-0 value here; if the empty game already sits near 900 MB, the flag is reset openly in a PR | Developer Console > Memory (steps below) |

Reference points, 2026-11-24, PC numbers: the street's worst view was about 186,000 triangles and 106 draw calls. The draft backdrop (`worldBackdrop`) adds up to 71,900 triangles on its own, so it stays off live until it passes the iPhone 12 run.

## Numbers for the street (added by Growth-Agent, 2026-11-27; issue 182)
Counts are BasePart counts in the workspace from Sync-Agent's Studio runs and Review-QA's notes of 2026-11-26. They are PC and Studio counts, not phone results. The frame rate and memory rows below stay empty until the first iPhone 12 run.

| View | Parts | Source |
|---|---|---|
| Small spa street, six plots, first draft | 5,471 (about 980 on each customer plot) | street frame check, 2026-11-24 |
| `bigSpa` world (six plots) | 2,585, against 2,222 with the small plot | issue 773, PRs 753 to 765 |
| `wideStreet` on | 4,369 | Sync-Agent, 2026-11-26 |
| `wideStreet` on with six customers | 7,572 | Sync-Agent, 2026-11-26 |
| Stress fill: six plots with every station, 18 customers holding the three heaviest dirty cats | 13,718 (customers 7,594, everything else 6,124) | street count in a real server, publish run 46686019690, issue 1432 |
| Six customers, as the street count now reads it | 8,012: passed with a note, 12 over the 8,000 line | street count, 2026-12-01, issue 1432 |
| Six customers with `carrierOneCat` on (one cat per door customer, 211 parts each instead of 322) | **7,346: PASS** | dev run 46727441641, main eb5d94c, issues 1475 and 1432 |
| Stress fill with `carrierOneCat` on | 10,100 (report only) | same run |
| Six customers on live 103 and 104, the winter town standing and the customers counted again (issue 3653) | 9,199: over the 9,000 fail line (customers 1,552, town 1,784, winter town 1,686, the rest mostly six spa plots) | publish run 51085625017, commit 525a63d, 2026-12-22 |
| Six customers after issue 3913 | **7,976: PASS**, 24 under the line (customers 1,488, town 1,447, winter town 1,488, six plots 624 fewer). The customers are drawn at random, so this moves by some tens of parts between runs | dev publish run 51100461899, commit 3fb3937, 2026-12-22 |

## Headless measurement against this page (Gameplay-Engineer, 2026-12-01, issue 1443)
Read in a real Roblox server on dev with no renderer: publish run 46732886741, commit 5e21416, dev's own switches, six plots with every station, one customer at each door with the median dirty cat. Every publish prints these lines since PR 1489. They are server counts, not phone results.

| Budget row | Measured | Result |
|---|---|---|
| Parts, six customers | 7,346 | inside |
| Triangles, worst view | ceiling of about 507,000 for the whole street at full detail (blocks and wedges 64,752; 1,044 cylinders at an estimated 92 and 802 balls at 432); about 65,600 for one plot | **likely over** the 200,000 interim. Studio's scene analysis is the judge: issue 1490. PR 1491 took StreetWide from 212 balls to 129 (about 34,900 fewer). Main run 46994744434, after it: 719 balls, a ceiling of about 472,400 |
| Draw calls, worst view | not readable without a renderer. Inputs: 4 materials, 229 see-through parts, 6 labels in the world, 0 decals, 0 meshes, 0 textures | needs Studio |
| Effects | server side: 0 particle emitters, 0 highlights, 0 lights. The client adds its own while playing | server side inside; the client count is Motion-FX's handoff number |
| Frame time, client memory | not readable without a phone | waits on the iPhone 12 run |

**Not in the server count:** the backdrop (`worldBackdrop`, about 690 parts and 143 balls) is placed by each client, so the street count misses it (Model-Agent, issue 1490). Since PR 1499 the count adds it in its phone lines; the server total still leaves it out.

**Customers are built on each device** since `localCustomers` (issue 1579): the server keeps only records, so from about 2026-12-08 the six-customer count read "0 at the doors" and its total was the empty street. Since issue 3653 the street count builds the customers from those records with the device's own `Spa/LineFigure` and counts them, so the six-customer total is again the street with its customers; expect it to rise by the door customers' parts against the runs since then (211 parts each when the server last built them, issue 1475).

**Report-only row, parts held in ReplicatedStorage:** 28,222 parts (35,854 instances) that every phone holds without drawing (dev publish 51723070954, 2026-12-25 UTC, `stashMore` and `stashBack` on). By kind: cats 9,514 parts in 97 models (34 percent), props 6,049, pets 4,852, areas 2,744, customers 2,613, outfits 905, stations 886, tools 401, bows 135, decor 123. It was 26,500 on 2026-12-01 and had grown to 52,569 before those switches (`2026-12-24-lag-memory-join.md`). No gate. Flag a rise of 15 percent between milestones, and if the phone's memory read comes out high, look at the cat models first.

Other reads from the same run: 0 unanchored parts; 5,489 parts cast a shadow, and `shadowTrim` takes 1,705 of them; `Workspace.StreamingEnabled` is false.

**What "six customers" means (Review-QA, 2026-12-01, issue 1432).** The parts row is a usual busy street, not the stress fill: six plots, each with every station built, and one customer at each door carrying a dirty cat of median weight (the count picks it from every roster cat that has a dirty model, whether in the Assets folder or the stash, and names it: Starcoat, 111 parts, as of 2026-12-02; the stress fill uses the three heaviest, up to 250). The publish run's street count (`tools/opencloud/StreetCount.luau`) now reports this six-customer view first and the stress fill after it; compare the six-customer total with the 8,000. The iPhone 12 frame rate run stays the real gate.

**Which total the parts row judges (Review-QA ruling, 2026-12-02, PR 1499).** The row judges what the phone holds in its Workspace: the server's street plus anything each client places itself. With `worldBackdrop` on, that is 8,036 (dev run 46997549582): **passes with a note**, 36 over the 8,000 line and well under 9,000. With `worldBackdrop` off, the server's 7,346 stands. Since PR 1499 the street count prints the phone total as report-only lines, with the backdrop picked the way `BackdropController` picks it (wide, then big, then the default).

The floors we hold the iPhone 12 to. These are our own rules of thumb, not Roblox's (Roblox gives only 16.67 ms a frame and the example draw call and triangle sizes in the table above), and the first iPhone 12 run may reset them openly in a PR:

| Check | Pass | Flag |
|---|---|---|
| Frame rate in the wash (the most common view) | 60 fps, 5 or fewer frames over 14 ms in 100 | any minute below 45 fps |
| Frame rate on the full street with six customers (`wideStreet`, `bigSpa`) | 30 fps or better (Review-QA's gate for flipping them on live) | below 30 fps at any point, or a drop of more than 25 percent from the same view without them |
| Parts in the workspace, six customers | up to 8,000 | above 8,000 needs a note in the PR; above 9,000 fails until a cheaper version or a streaming plan exists |
| Parts, stress fill (every station, 18 heavy customers) | report only, no gate | a rise of 15 percent between milestones |
| Parts held in ReplicatedStorage (every phone holds them) | report only, no gate | a rise of 15 percent between milestones |
| Draw calls, worst view | 150 (the existing interim) | a rise of 25 percent between milestones |
| Triangles, worst view | 200,000 (the existing interim) | a rise of 25 percent between milestones |
| Client memory | flat over 20 minutes; flag over 900 MB | growth of more than 10 percent between minute 0 and minute 20 |

Run order for Derek's iPhone 12 test: lowest graphics quality first, the wash, then the full street with six customers, then the same at the highest quality; start and minute 20 each time. Record the build sha and the numbers in the playtest report's Speed line. Until that run exists, `wideStreet`, `bigSpa` and `worldBackdrop` stay off on live.

## How to read the numbers on the phone (plain steps)
**Memory (Developer Console):** in the game, type `/console` in the chat box and send it. Or open the Roblox menu (the Roblox logo, top left), go to Settings, find Developer Console and tap Open. Pick **Memory** in the dropdown, then **Client**. Take a screenshot of the list at the start and after 20 minutes and send both; Review-QA adds them up. For a quick single number, Settings > Performance Stats shows an overlay with FPS, memory and ping.

**Frame time (MicroProfiler):** the MicroProfiler is Roblox's frame timer.
1. In the game, open the Roblox menu, go to Settings and set **MicroProfiler** to On. The screen then shows an address with numbers and a port, for example 192.168.1.20:1338.
2. On a PC or Mac on the same Wi-Fi, type that address into a web browser. Add `/100` to the end so it captures 100 frames instead of the default 30.
3. Load the page while playing the wash, press **Save to file** on that page and send the file. Review-QA counts the frames over 14 ms from it; 5 or fewer passes. How the count is done is confirmed on the first run, and this step is then corrected.
4. Do it once at the start and once after 20 minutes, at the lowest and at the highest graphics quality (Settings, Graphics Quality; if the slider does not move, check whether Graphics Mode must be set to Manual first and note what you saw).

On a PC or in Studio, Ctrl+F6 opens the MicroProfiler and F9 opens the Developer Console. Those keys do not exist on a phone.

## Five causes of most phone lag, and the check for each
| Cause | Check on review or playtest |
|---|---|
| 1. Memory that grows through a session | Memory at 0 and 20 minutes stays flat. In code review: every `Connect` has a matching disconnect or a trove, and every clone is destroyed or reused |
| 2. Large or too many images | No new image over 512 by 512 without a reason in the PR. Count new image ids per screen |
| 3. See-through layers and heavy particles | Stacked transparent parts and full-screen effects are rare. Particle properties are written only when they change (#198). Depth of field and blur get a phone frame-time number before going live |
| 4. Every-frame scripts and connections that are never disconnected | A `RenderStepped`, `Heartbeat` or `BindToRenderStep` disconnects when its job ends. No work per move that creates instances. Flag our scripts in the profiler's top items |
| 5. Leftovers from players who left, and everything loaded from ReplicatedStorage | `PlayerRemoving` clears every per-player table. Client copies of Assets are cached or destroyed, never left unparented in a table |

## In each playtest report
Add a "Speed" line with:
- the build sha;
- the device (iPhone 12, or the PC with Studio, clearly labelled);
- graphics quality;
- frame time: frames over 14 ms out of about 100, at the start and at minute 20;
- worst-view triangles and draw calls;
- memory at 0 and 20 minutes;
- pass or fail against this page.

PC numbers are labelled as PC numbers. The owner's iPhone 12 run is the final gate before anything new goes live.
