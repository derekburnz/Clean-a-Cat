# Pictures drawn by Google Flow

For bright, glossy cartoon pictures that our Blender renders do not reach (issue 4753, the Shop's cards). Back to [model CONTEXT](../CONTEXT.md).

- **Start from our own render.** Give Flow the game's picture as the reference and ask it to redraw it, so the picture shows the model the player gets. Without a reference it invents one.
- **Ask for one flat ground:** "plain flat solid pure green #00FF00 background", or magenta when the thing is green. `assets/clean-a-cat/blender/shop_cutout.py` cuts it out.
- **Ask for no letters.** Its letters differ each time. The script sets "x2" and "+1" in the Shop's font.
- **Fix with an edit, not a new try.** Give it its own last picture, say "keep the art style, the outline and the background", then name the one thing to change. A new try changes everything.
- **For a second picture in the same look,** give a finished one as the style reference. Without it the wagon of coins came out as a 3D render.
- **People:** say no arms, no hands and no blush, a wide bust with a flat bottom edge, and hair low at the side. A bun on top of a round body makes the knob shape the image gate fails. Ask for a slim build, a slender neck and narrow shoulders: from our round busts Flow draws a very wide person, and Derek sent that back (issue 5175). Long sleeves to the flat edge, so no bare arm is cut off.
- **A golden block with square holes reads as cheese.** Small round pores and white foam make it a sponge.
- **Check at 96, 48 and 24 px and as a black shape** before the pull request.
- **Close up beats whole:** Derek called small, whole, plain views "plain looking ones that add nothing" (issue 5177). The head and the prize fill the frame, on a strong ground with rays: `assets/clean-a-cat/blender/pass_closeups.py`.
- **Vary the cats and the grounds** in a row of cards. A pale cat on a pale room is what made the old ones dull.
- **Look for a part of ours that Flow reads as a hand.** The scarf's striped fringe under the chin came back as a fist. Name it and ask for it gone.
- **A room or roof look:** edit it to a close up first, then crop. A large pink wall fails the gate: the script turns it violet.
- A call that fails or times out saves nothing: try again, one at a time.
- An image cost 0 credits on 2026-12-28. The answer says what each one used, so read it. Video is a different price: ask first.
- The tool's answer shows the account's address. Never copy it into a file, an issue or a message.

## The same look with no image tool
`assets/clean-a-cat/blender/pack_closeups.py` (issue 5178) gets close to it from the game's own models alone: rounded edges, a glossy skin, ink from a second render with one flat colour per piece, light rays and sparkles. Use it when the picture must show the exact model, or when Derek's PC is off. Its traps: rounded wedges show grooves where they meet, a lit gold renders brown, and a head turned apart from the body is what lets a back piece show.
