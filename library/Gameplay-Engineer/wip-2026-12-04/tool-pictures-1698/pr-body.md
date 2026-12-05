
Closes #1698. Also the picture half of #1704 (closed; Design-Agent built the `handPicture` hint, Model-Agent drew the paw).

## Why

The four wash tools (sponge, brush, Bubble Bath, Pawdicure) had no picture in `Icons.IMAGES`, so the game drew a coloured stand-in tile. Sync-Agent's Studio run on dev `448b0bc` saw the sponge one as a yellow square over the cat's face in the show-how hint. They are the tools of the first wash, and Derek's rule is that little kids should understand everything from pictures.

The show-how hint's hand (`handPicture`, issue 1704) had the same gap: `ShowHow` draws the icon named `Hand`, which had only a stand-in glyph.

## What

Four lines in `Icons.IMAGES`: `Sponge`, `Brush`, `Smell` and `Claws` point at Model-Agent's pictures, uploaded under the group (upload runs 47410238186 and 47418513706) after Review-QA allow-listed them in PRs 1700 and 1709. A fifth line, `Hand`, points at the paw pointing up (`CleanACat_Icon_Hud_PawHand`, upload run 47425770134, allow-listed in PR 1712). No switch: the stand-in and the picture are the same icon in the same place.

## Test plan

- [x] `Icons` tests, strict types, UI gate, `prepush.sh`
- [ ] On dev, start a wash: the step line, the show-how hint over the cat and the tool under the finger show a sponge picture with a clear background, then a brush picture on the brush step. Neither is a coloured tile or a blank square.
- [ ] With `handPicture` on (it is on dev), the show-how hint over the cat shows the paw picture pointing up, bigger than the tool beside it, with a clear background. It is not the finger glyph.
- [ ] A cat that needs a Bubble Bath or a Pawdicure shows the bubbles and the paw picture on its need and its step.

## Rollback

Set the lines back to `""` (or take the `Hand` line out).

🤖 Generated with [Claude Code](https://claude.com/claude-code)

