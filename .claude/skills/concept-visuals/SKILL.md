---
name: concept-visuals
description: "Use for rough visuals before a build: style options, a Studio graybox, one Blender hero asset, an HTML or SVG HUD mockup, a comparison page to vote on. Not for finished models (asset-pipeline)."
---

# Concept visuals

Claude does not paint. Rough visuals come from the real tools: Roblox Studio generation tools for grayboxes, Blender for one hero asset, HTML or SVG for UI mockups. This doubles as a test of the pipeline.

## 1. Style options
Offer three named styles in words before building anything. For each: a palette with 5 hex codes, the shape language (rounded, chunky or angular), the camera (third person over the shoulder or raised), the lighting mood and one reference word. Record the winner in `docs/decisions/` and write it up as `docs/art/style-guide.md`. Keep the other two as alternates.

## 2. Studio graybox (style neutral until a style is picked)
One hero area: the place where the core loop happens, plus the first place the player travels to.
- Build with the Studio generation tools and plain Parts. Name everything `PH_<Thing>` so the engineer can hook gameplay to it and the artist can swap it later.
- Scale check against a Roblox avatar (about 5 studs tall): a counter about 3 studs high, a door about 7.
- Lighting: one `Lighting` preset per style option (ClockTime, Ambient, OutdoorAmbient, one key light) saved as a snippet in `docs/concepts/clean-a-cat/lighting.md`, so the looks can be compared on the same graybox.
- Capture 3 or 4 angles: from the entrance, from the player's usual spot, from outside looking in and top-down. Save as `docs/concepts/clean-a-cat/<date>-graybox-<n>.png`.

## 3. One Blender hero asset
The thing players will see most (the main character, creature or prop). Follow asset-pipeline for scale, pivot and naming. Bring it into the graybox and screenshot it next to its `PH_` stand-in so the size reads.

## 4. HUD mockup (ui-designer)
An HTML or SVG page at `assets/clean-a-cat/ui/hud.html` showing the two or three numbers the player needs, the main buttons and one toast. Phone portrait and landscape at minimum. Real copy, the style palette, 44 px touch targets. Screenshot to `docs/concepts/clean-a-cat/<date>-hud-<device>.png`.

## 5. Comparison page for the vote
`docs/concepts/clean-a-cat/comparison.html`: the three style options side by side, each with its palette, the graybox under its lighting preset, the hero asset and the HUD recoloured. One sentence per option on what it would cost to maintain (textures against flat colours). The owner shares it; the vote result goes in `docs/decisions/`.

## 6. Rules
- Original art only. Never placeholder characters or art lifted from another game in a render or mockup.
- Every picture shows scale with one of the game's own characters or props.
- Check every picture small: about 150 px wide for a thumbnail, 48 px for an icon. If the subject does not read, make it bigger.
- Check sheets and before and after pictures go in the shared folder `work/<issue>-<name>/`. A picture goes in `docs/concepts/clean-a-cat/` only when a guide page names it, and leaves when none does.
