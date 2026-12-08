# Creampuff Games group art (Model-Agent, 2026-11-30)

A cat game studio look, not one game: no tubs, foam or spa. The cats are our own chibi cats rendered in Blender (plain coats, sitting), with cream puffs (the studio's name) and yarn balls. Words: "Creampuff" and "WE MAKE CAT GAMES" in Fredoka Bold (free font, SIL Open Font License, copy in source/).

Banners, 1920 x 608, words inside the middle 1200 px, cats along the floor:
- `CreampuffGames_Banner_A_WeMakeCatGames_1920x608.png`: warm cream with paw prints. **Pick.**
- `CreampuffGames_Banner_B_CatNight_1920x608.png`: night sky with a moon and stars, eight different cats.

Icons, 512 x 512, art inside the middle circle:
- `CreampuffGames_Icon_A_CreamPuffCat_512.png`: an orange tabby wearing a cream puff. **Pick**: it says the name and reads at 48 px.
- `CreampuffGames_Icon_B_WhiteCatWithPuff_512.png`: a white cat behind a cream puff on pink.
- `CreampuffGames_Icon_C_StarCatNight_512.png`: a dark star cat on a night sky, pairs with banner B.

`review-sheet.png` shows all five, plus each icon in a circle at 150 px and at 48 px.

To remake: `source/brand_art.py` renders the raw cats (Blender Python, run from the Clean a Cat repo's blender folder path), then `source/compose.py <raw> <out>` lays out the backdrops and words with Pillow.
