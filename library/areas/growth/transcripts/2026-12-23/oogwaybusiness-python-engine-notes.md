# "How to build a Python engine with Claude, so your automations stop using up your Claude usage" (Instagram reel)

- Creator: oogwaybusiness, 115 seconds, talking to camera with cards above his head
- URL: https://www.instagram.com/reel/DhPDTcuh3D3/
- Read: 2026-12-23 in Derek's Chrome, view only (caption as page text, 82 frames in six grids for the burned-in captions). Issue 4108.
- Trust: a creator selling a follow (DEV opinion). His business is TikTok Shop videos for other people's products, made and posted by scripts. The money he shows is his own claim. The engine itself is not shown: "unless one of you pays me a lot of money". He names FastMoss, Kalodata and EchoTik (paid sites that list best selling TikTok Shop products) and ChatGPT and Google for pictures.

## What he says
1. Asking Claude to find, write, design, edit and post every time costs usage every time, until the limit hits.
2. So ask once for an engine: Python scripts that do the steps (captions, voice-over, sound mix, planning the post) with no model in the loop. Building it costs usage once; running it costs none.
3. Some steps still need the model, such as deciding which product to feature.
4. Before building, the engine has to know what works: he pulls the best sellers and best performing videos per country from a data site and feeds that in.
5. Claude cannot make pictures, so it writes the prompts for a picture tool ("old iPhone, front camera, real skin").
6. The same engine then makes new videos for every project.

## Against what we do
| His point | Us |
|---|---|
| Scripts for repeated steps, the model only for choices | Have it: `short-video-format.md` "Scripts save model time", the story kit (`engine/run.sh`), and for the December videos export, film, voice and mix scripts |
| Know what works before building | Have it: `playbooks/similar-content-study.md` |
| Steps still done by hand each time | **Gap.** Captions, the hook and timing checks, uploading and scheduling in Buffer, and the results read are redone by a thread for every video |
| One engine, many projects | The story kit is shared with Catch a Cat Cafe; the December scripts live only in the shared folder (`work/3870-simple-videos/`) |
| Realistic fake people holding products | Not for us: our videos are our own game and models, and nothing made up |
| Posting by script | Posts go through Buffer on Derek's say for each video |

## What to take
- **List the steps of one video and mark which still need a model.** For ours: the story, the hook and the look at a still need one. Export, filming, voice, mix, caption check and scheduling do not. The last two are still by hand.
- **Move the December video scripts into the repo** beside the story kit, so the next round starts from one command instead of a thread rebuilding its setup. A `tools` or `vfx` issue, not done here.
- **His own video follows the hook rules:** a money screenshot on screen at 0 s, the promise by 5 s, the problem at 17 s, one ask at the end (follow). The proof is on screen before he explains anything.
