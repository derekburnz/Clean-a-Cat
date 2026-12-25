# A single map file for Claude Code, tested (Instagram reel)

- Creator: cristiancruz, 57 s, talking to camera with slides
- URL: https://www.instagram.com/reel/Dg6JCnTiw3O/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and frames every 1.5 s. Issue 4538.
- Trust: better than most. He says what he ran (6 runs, a 15 file demo app) and shows a small result as small. Still far too few runs to prove a speed.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| Keep one map: each screen, its main buttons, the file that owns it | Have it | `library/_shared/code-map.md` and one file a feature in `library/_shared/code-map/` |
| With the map: 1 or 2 searches in place of 3, right file 3 of 3 both ways, 11.0 s against 11.8 s | Half true | Fewer searches, no better result, on an app 50 times smaller than ours. No reason to rebuild our map |
| Claude keeps the map up to date by itself | Have it, by script | `vault-checks.sh` fails a new switch with no code-map line |
| The slide he took it from (Lauren Tan's feature map) has three parts: what features exist, how users reach them, **what proves it works** | **Take** the third | 123 of our 562 code-map files name no spec, gate scene or check. A new switch's line now has to name one that is there, or say "By eye:" and how it was looked at (`vault-checks.sh`, check `proven`) |

The way in (the second part) goes in the pull request's Proof lines, not in the map: the map is for finding files, and 562 lines grow long fast. The 123 old lines stay as they are; a thread that touches one adds its proof.
