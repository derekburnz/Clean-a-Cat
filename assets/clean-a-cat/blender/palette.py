"""Clean a Cat palette: the single source of color truth for every mesh.

Ported from Derek's asset library (the Cat Cafe generators, 2026-11-23): rows 0 to 15 are the studio's shared
swatches, kept as they are so the library's builders still find every name; rows 16 and up are Clean a Cat's own
(Bubble Pastel spa colours, mud and the ten Cat Index coats). Mirrors docs/art/style-guide.md section 2. Index = row * 8 + col, rows counted
from the top of the PNG. Edit the style guide first, then this list. The texture is 8 swatches wide and 16 tall
(256 x 512 px); rows 0 to 7 are the original 64, rows 8 and up were added on 2026-10-27 for per-cat coats, and new
swatches only ever go at the end so every existing index keeps its place.
"""

import bpy

GRID = 8          # swatches per row
ROWS = 32         # rows in the texture (a power of two); unused cells are black
SWATCH_PX = 32    # 256 x 1024 texture
TEXTURE_NAME = "CleanACat_Palette"

# Gold cats (features.md F42, formerly "shiny"; Derek, 2026-10-27: gold, gold-modeled, and called gold): each
# cat's coat colours map onto these three golds (gold.py), dark coats onto the deepest so nothing turns brown,
# and the golds are metal (METAL_SWATCHES).
GOLD_TONES = ("#FBE49A", "#F2C14E", "#C98F2A")
GOLD_DEEP = "gold_dark"           # what a near-black coat colour becomes
# Swatches that are metal: Material Metal on the Roblox Part models, metallic in the palette material (a mask
# texture, CatCafe_Palette_Metal.png). Only the golds, so only gold cats shine.
METAL_SWATCHES = ("gold_light", "gold_mid", "gold_dark")
# Swatches Roblox draws see-through, with their Transparency (#111): a soap bubble. The pictures draw them the same.
CLEAR_SWATCHES = {"bubble": 0.4}
# Gold that reads as gold in the spa (#4803, #4830). The metal golds mirror the grey blue room and go dark brown, and a
# plain gold goes olive by day and brown at night, so a gold piece that must read is lit: Neon in a deep gold, since
# Roblox shows a lit part's green about 3.3 times stronger (measured in #4830's Studio pictures: #C98F2A came out lemon,
# #B9762E orange). Build the piece in LIT_GOLD's plain swatches, so its cards stay gold, and give the game the lit look
# with rbx_export.SWATCH_LOOKS. LIT_SHOWN is what a lit gold looks like in the game, for pictures drawn from the export.
GOLD_PLAIN, GOLD_PLAIN_LIGHT = "coat_star", "coat_star_light"
LIT_GOLD = {GOLD_PLAIN: ("#C08042", "Neon"), GOLD_PLAIN_LIGHT: ("#C88F2A", "Neon")}
LIT_SHOWN = {"#C08042": "#FFCD28", "#C88F2A": "#FFF06A"}
# In the room (#4859, Studio look of 2026-12-28): what hangs in the spa takes GOLD_PLAIN with a deeper gold as its shade.
# The lighter lit gold came out lemon there.
GOLD_PLAIN_DEEP = "eye_amber"
LIT_GOLD_ROOM = {GOLD_PLAIN: LIT_GOLD[GOLD_PLAIN], GOLD_PLAIN_DEEP: ("#B9762E", "Neon")}
LIT_SHOWN["#B9762E"] = "#FDAD0C"
# The older metal golds in the spa (#4873): the builders and the pictures keep the metal swatches, and the game gets these.
# WORN is for small pieces on a cat or a pet, a shade under LIT_GOLD, which glowed bright yellow with a halo at night
# there (Studio look of 2026-12-28). CALM is for what stands in the room or is held near the camera: a softer
# lit gold in three tones, so a big face does not glare at night and keeps its edges without shading.
# PET is for the pets and for people: one gold, because WORN's deeper one read orange on a pet's socks and small stars.
# Midas takes CALM (gold in both lights, where metal was olive and brown), and Snooze's moon and stars MOON. Season 2's
# outfits take SEASON, since LIT_GOLD had a halo on them at night (Studio looks, #4916).
# Not here on purpose: the gold cats and the trim on special cats (metal is their look), and what stands in the town.
WORN_GOLD = {"gold_mid": ("#A0783F", "Neon"), "gold_light": ("#9A6A34", "Neon"), "gold_dark": ("#9A6A34", "Neon")}
CALM_GOLD = {"gold_light": ("#8C7C4C", "Neon"), "gold_mid": ("#807042", "Neon"), "gold_dark": ("#705E36", "Neon")}
PET_GOLD = {tone: CALM_GOLD["gold_mid"] for tone in ("gold_light", "gold_mid", "gold_dark")}
MOON_GOLD = {plain: CALM_GOLD["gold_light"] for plain in (GOLD_PLAIN, GOLD_PLAIN_LIGHT)}
SEASON_GOLD = {GOLD_PLAIN: CALM_GOLD["gold_light"], GOLD_PLAIN_LIGHT: CALM_GOLD["gold_mid"]}
VIP_GOLD = {**CALM_GOLD, "pastel_butter": CALM_GOLD["gold_mid"]}   # the door's frame and crown are plain butter
LIT_SHOWN.update({"#8C7C4C": "#E3AE3C", "#807042": "#D39B2E", "#705E36": "#B97F20"})
SPA_GOLD = {"CleanACat_" + n: WORN_GOLD for n in (
    *("Outfit_" + o for o in ("BellCollar", "CoolCap", "CozyCape", "Crown", "ElfHat", "ExplorerPack", "GoldChain",
                              "PearlCollar", "RoundSpecs", "SnowflakeCollar", "TopHat")),
    *(f"Bow_{c}{t}" for c in ("Pink", "Sky", "Mint") for t in ("Golden", "Royal")))}
SPA_GOLD.update({"CleanACat_" + n: CALM_GOLD for n in (
    "Build_Counter3", "Build_Counter4", "Build_CounterWall3", "Build_CounterWall4", "Build_Rinser1", "Build_Rinser2",
    "Build_Rinser3", "Build_Rinser4", "Build_TowelRack", "Build_GroomingRoom", "Build_CafeCorner", "Build_WaitSeats3",
    "Station_Tub", "Station_Tub_Gold", "Station_Tub_Marble", "Station_BrushTableUp", "Station_BubbleBath",
    "Station_Dryer", "Station_FrontDesk", "Station_Pawdicure", "Tool_BrushGolden", "Tool_ClipperGolden",
    "Tool_DryerGolden", "Tool_ShowerGolden", "Tool_SpongeGolden", "Tool_SpongeSparkle", "Tool_Perfume",
    "Theme_LitTree", "Theme_Wreath", "Area_WashRoom",
    # #4916: the crates, the Royal carrier, the gold sign and its trims, the round wall mirror's ring, the VIP room
    "Prop_CrateStar", "Prop_CrateRoyal", "Prop_CrateCorner", "Prop_CrateBubble", "Prop_CrateGarden", "Prop_CrateSnow",
    "Prop_PetCrate", "Prop_CarrierRoyal", "Build_SpaSign3", "Decor_SignGold", "Decor_SignFlowers",
    "Area_SpaPlot", "Area_SpaPlotBig", "Area_SpaPlotInside")})
SPA_GOLD.update({f"CleanACat_Area_Vip{n}": VIP_GOLD for n in ("Room", "Building", "Locked")})
SPA_GOLD.update({f"CleanACat_NPC_{k}_{n}": PET_GOLD for k in ("Customer", "Townsfolk") for n in ("Pearl", "Rex", "Vivi")})
SPA_GOLD.update({f"CleanACat_Prop_BowButton{c}{t}": WORN_GOLD for c in ("Pink", "Sky", "Mint") for t in ("Golden", "Royal")})
# The Warm Towel Rack's plain brass bars went dark at night (#4916): they take the gold of its finials.
SPA_GOLD["CleanACat_Build_TowelRack"] = {**CALM_GOLD, "brass": CALM_GOLD["gold_mid"]}
SPA = ("spa_cream", "spa_mint", "spa_bubblegum", "spa_sky", "mud")   # the five style guide colours

# (name, hex) in index order. Row comments match the style guide tables.
SWATCHES = [
    # row 0: cafe interior
    ("cream", "#F6EBDD"), ("caramel_wood", "#C98A4B"), ("dark_wood", "#5E4634"), ("mint", "#8FD3C1"),
    ("blush", "#E8A0A0"), ("offwhite", "#FFF9F2"), ("lamp_warm", "#FFD9A8"), ("floor_tile", "#E9D9C4"),
    # row 1: cat fur
    ("fur_orange", "#E9A24B"), ("fur_orange_dark", "#B8732B"), ("fur_black", "#2B2B35"), ("fur_white", "#F7F1E6"),
    ("fur_grey", "#8E96A3"), ("fur_cream", "#EFD9B4"), ("fur_brown", "#7A4F2E"), ("fur_golden", "#F2C14E"),
    # row 2: cat details and rarity
    ("eye_green", "#6FCF97"), ("eye_amber", "#F2B134"), ("eye_blue", "#5FA8FF"), ("nose_pink", "#E07A8C"),
    ("rarity_common", "#8E97B2"), ("rarity_rare", "#5FA8FF"), ("rarity_epic", "#C07CFF"), ("rarity_legend", "#FFC94D"),
    # row 3: alley
    ("brick", "#9C5F4F"), ("concrete", "#8B8F99"), ("concrete_dark", "#5B5F6B"), ("dumpster_green", "#3F6F5E"),
    ("metal", "#A9AFB8"), ("rust", "#7A4A2A"), ("cardboard", "#C9A273"), ("puddle", "#6E8FB3"),
    # row 4: customers
    ("skin_light", "#F3C9A2"), ("skin_tan", "#C98E6A"), ("skin_deep", "#7A4B32"), ("shirt_blue", "#3C7DD9"),
    ("shirt_red", "#D9483B"), ("shirt_green", "#4E9A3C"), ("pants_navy", "#2F3E5C"), ("hair_brown", "#5A3A22"),
    # row 5: items and food
    ("bowl_red", "#D94C3B"), ("kibble", "#B07B4F"), ("fish_blue", "#6EC1FF"), ("fish_belly", "#DDF2FF"),
    ("treat_tan", "#E3B77A"), ("choco", "#4A2E1F"), ("milk", "#FFFFFF"), ("leaf_green", "#5FB85A"),
    # row 6: extra plants and glass
    ("leaf_dark", "#3E7F4E"), ("terracotta", "#C47A58"), ("glass", "#CFE9E3"), ("sign_teal", "#1FA58F"),
    ("night_sky", "#1F2A44"), ("neon_pink", "#FF6B81"), ("sparkle", "#FFF4B0"), ("galaxy_blue", "#3B4C8C"),
    # row 7: v0.3 and v0.4 additions, then the gold coat tones (v0.5, renamed from shiny)
    ("rarity_mythic", "#FF5E7E"), ("fur_blue", "#9AA9C2"), ("aurora_violet", "#8E7CF0"), ("pastel_butter", "#F6DFA0"),
    ("pastel_lilac", "#C9B8E8"), ("gold_light", GOLD_TONES[0]), ("gold_mid", GOLD_TONES[1]),
    ("gold_dark", GOLD_TONES[2]),
    # row 8: coats, so every cat has its own colors (2026-10-27)
    ("fur_ginger", "#D9662E"), ("fur_charcoal", "#4A4F58"), ("fur_silver", "#CDD2DA"), ("fur_latte", "#C79F7A"),
    ("fur_sand", "#DDB46A"), ("fur_rose", "#F2BFCB"), ("fur_peach", "#EDBBA1"), ("fur_lavender", "#B9A3DE"),
    # row 9: eyes and noses for the coats
    ("eye_copper", "#E0782F"), ("eye_chartreuse", "#B9D84A"), ("eye_violet", "#9C7CF2"), ("nose_dark", "#4A4450"),
    ("nose_brick", "#C4675B"), ("fur_seal", "#3E2A22"), ("fur_apricot", "#F2B88A"), ("fur_smoke_light", "#8A8F99"),
    # rows 10 and 11: the Neighbourhood, Woods and Sewer cats (data-model 3c) and their props
    ("fur_slate", "#6E7E98"), ("fur_oat", "#E6CFA8"), ("fur_vanilla", "#FBF0D2"), ("fur_strawberry", "#F28FAA"),
    ("fur_hazel", "#A27A55"), ("fur_russet", "#8E4A2C"), ("fur_rust_red", "#C4512F"), ("fur_soot", "#625D59"),
    ("fur_mist", "#C3D0DE"), ("fur_copper", "#B5602F"), ("fur_teal_grey", "#7A9C9E"), ("fur_caramel", "#CF8F52"),
    ("bronze", "#80562E"), ("fur_emerald", "#2E9E6B"), ("pastel_sky", "#A8D8F0"), ("brass", "#B8913A"),
    # row 12: the twelve plain Commons of the Neighbourhood, Woods and Sewer (data-model 3c)
    ("fur_puddle", "#7A96B4"), ("fur_pepper", "#6B6C73"), ("fur_ink", "#363C4C"), ("fur_moss", "#8D9B6E"),
    ("fur_acorn", "#A0683A"), ("fur_bramble", "#6E5140"), ("fur_fern", "#A4C08F"), ("fur_ash", "#3A373C"),
    # row 13: the Town Square's paving and the four areas' compass colours (v3.1, the paw paths' colours)
    ("paving_light", "#F2E8D5"), ("paving_sand", "#E2CFAE"), ("paving_tan", "#D4BC96"), ("paving_grout", "#A7957C"),
    ("paw_park", "#68C45C"), ("paw_neighbourhood", "#F09640"), ("paw_woods", "#267040"), ("paw_sewer", "#566E96"),
    # row 14: the ten area-themed cats of F78 (data-model 3, v0.13), eight new coats
    ("fur_dusty", "#96918C"), ("fur_marmalade", "#E18C3C"), ("fur_indigo", "#2D236E"), ("fur_dune", "#D7B987"),
    ("fur_bubblegum", "#F7A8C8"), ("fur_toffee", "#8C5F3C"), ("fur_pewter", "#A5A5AA"), ("fur_gunmetal", "#69737D"),
    # row 15: the shop-only cats (#1191) and the Royal Crest sign: Sprinkles, King Croissant, Duchess Marzipan
    ("fur_custard", "#F8E4BE"), ("apron_pink", "#F6B9CB"), ("fur_croissant", "#E7A94E"), ("fur_croissant_dark", "#B9762E"),
    ("fur_lilac_silver", "#CBC4DB"), ("velvet_lilac", "#9479BE"), ("pearl", "#F4EEF6"), ("royal_berry", "#8E2A4A"),
    # row 16: Clean a Cat spa (Bubble Pastel, style guide section 2) and mud
    ("spa_cream", "#FFF6EC"), ("spa_mint", "#A8E6CF"), ("spa_bubblegum", "#FFB3C7"), ("spa_sky", "#8FD3FE"),
    ("mud", "#5A4632"), ("mud_wet", "#735A43"), ("foam", "#FDFEFF"), ("spa_tile", "#EEF4F6"),
    # row 17: Cat Index coats (Common and Uncommon)
    ("coat_muffin", "#EBA766"), ("coat_muffin_dark", "#B86A33"), ("coat_smudge", "#A3ABB6"), ("coat_smudge_dark", "#6B7380"),
    ("coat_inky", "#2F2D3B"), ("coat_cotton", "#FBF7F1"), ("coat_patches_ginger", "#E59A57"), ("coat_patches_black", "#3A3640"),
    # row 18: Cat Index coats (Rare, Epic and Legendary)
    ("coat_toffee", "#EDD6B4"), ("coat_toffee_dark", "#7D5539"), ("coat_marble", "#CDD2DA"), ("coat_marble_spot", "#545B66"),
    ("coat_lilac", "#CBB6EE"), ("coat_lilac_light", "#EDE3FB"), ("coat_star", "#F5C64A"), ("coat_star_light", "#FFF0B8"),
    # row 19: eyes, noses, bows and wood
    ("eye_mint", "#73DDB4"), ("eye_sky", "#5EBEFF"), ("eye_gold", "#F2B53A"), ("nose_bubblegum", "#F28DAE"),
    ("bow_pink", "#FF86AC"), ("bow_mint", "#5FD2A8"), ("bow_sky", "#64B2FF"), ("wood_light", "#E3C49C"),
    # row 20 (#22): dusty dried mud for dark fur, where the brown mud would vanish; the Uncommon badge colour; free
    ("mud_dust", "#A39683"), ("mud_dust_wet", "#877B6A"), ("rarity_uncommon", "#5FC98B"), ("water", "#3FAEF2"),
    # #155: on pale fur the brown mud read as a patched coat, so pale fur gets a duller, greyer mud no coat uses
    # ... and #214: the spa floor's second tile, a paler sky than spa_sky so the sky-blue tub still stands out on it
    ("bubble", "#BFE6FF"), ("mud_drab", "#6B6252"), ("mud_drab_wet", "#7E735F"), ("tile_sky", "#C2E3F4"),
    # row 21 (#3128): the filthy coat, a level 4 cat's caked mud, darker than the mud under it, and its raised clumps a
    # shade lighter; on dark fur a dried crust, and a middle brown on fur of middling darkness where the dark cake would
    # vanish
    ("mud_cake", "#45311F"), ("mud_cake_lump", "#6B5037"), ("mud_cake_drab", "#544A3C"), ("mud_cake_drab_lump", "#776B58"),
    ("mud_cake_dust", "#8B7D67"), ("mud_cake_dust_lump", "#A39580"), ("mud_cake_mid", "#7A604A"), ("mud_cake_mid_lump", "#8C735B"),
]
assert len(SWATCHES) % GRID == 0 and len(SWATCHES) <= GRID * ROWS

INDEX = {name: i for i, (name, _) in enumerate(SWATCHES)}


def idx(name):
    """Swatch index by name. Raises KeyError with a helpful message."""
    try:
        return INDEX[name]
    except KeyError:
        raise KeyError(f"unknown swatch {name!r}; add it to palette.py and the style guide") from None


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rgb_linear(name):
    """Linear RGB tuple for Blender material colors (Blender wants linear)."""
    return tuple(srgb_to_linear(c) for c in hex_to_rgb(SWATCHES[idx(name)][1]))


def lstar(name):
    """CIE L* (0 black to 100 white) of a swatch: how light it reads, for picking gold tones and line colours."""
    r, g, b = (srgb_to_linear(c) for c in hex_to_rgb(SWATCHES[idx(name)][1]))
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    return 116 * y ** (1 / 3) - 16 if y > 0.008856 else 903.3 * y


def uv_center(i):
    """UV of the center of swatch i. Row 0 is the TOP of the image."""
    col, row = i % GRID, i // GRID
    return ((col + 0.5) / GRID, 1.0 - (row + 0.5) / ROWS)


def _write_grid_png(path, name, value, colorspace):
    """A GRID x ROWS swatch texture where swatch i is value(i, hex) (an RGB tuple). Returns the bpy image."""
    w, h = GRID * SWATCH_PX, ROWS * SWATCH_PX
    img = bpy.data.images.get(name)
    if img is None:
        img = bpy.data.images.new(name, w, h, alpha=False)
    px = [0.0] * (w * h * 4)
    for o in range(3, len(px), 4):
        px[o] = 1.0
    for i, (sw, hx) in enumerate(SWATCHES):
        col, row = i % GRID, i // GRID
        r, g, b = value(sw, hx)
        y0 = (ROWS - 1 - row) * SWATCH_PX   # bpy pixel rows start at the bottom
        for y in range(y0, y0 + SWATCH_PX):
            base = (y * w + col * SWATCH_PX) * 4
            for x in range(SWATCH_PX):
                o = base + x * 4
                px[o], px[o + 1], px[o + 2] = r, g, b
    img.pixels.foreach_set(px)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    # Reload from disk so exporters see a real file path (and the right color space).
    img = bpy.data.images.load(path, check_existing=False)
    img.name = name
    img.colorspace_settings.name = colorspace
    return img


def write_palette_png(path):
    """Generate the palette texture and save it as PNG. Returns the bpy image."""
    return _write_grid_png(path, TEXTURE_NAME, lambda sw, hx: hex_to_rgb(hx), "sRGB")


# (#4628, #4657) The game paints the mud on every dirty cat a true brown (GrimeCoat.PIECE_BROWN, switch trueBrown). The
# swatches keep the shades the models are built in, because GrimeCoat finds a mud piece by them and `dirt._mud_for` picks
# a shade by its contrast; only a picture of a dirty cat is drawn in these. Change both together.
TRUE_BROWN = {"mud": "#5E3D20", "mud_wet": "#764E2A", "mud_drab": "#6B4626", "mud_drab_wet": "#7D5631",
              "mud_dust_wet": "#7A5432"}


# On these brown furs TRUE_BROWN is nearly the fur's own colour (Cocoa and Hazel: a colour difference of 3), so a cat with
# one of them as its main fur wears deep brown mud, as in the game (GrimeCoat.BROWN_FUR and PIECE_DEEP, switch deepBrown,
# #4899). Change both together.
BROWN_FUR = ("fur_brown", "coat_toffee_dark", "fur_toffee", "fur_bramble", "fur_acorn", "fur_russet", "fur_hazel")
DEEP_BROWN = {"mud": "#3F2813", "mud_wet": "#4A2F17", "mud_drab": "#3F2813", "mud_drab_wet": "#4A2F17",
              "mud_dust_wet": "#4A2F17"}


def write_brown_png(path, deep=False):
    """The palette texture as a dirty cat's picture shows it: the mud swatches in TRUE_BROWN, or in DEEP_BROWN."""
    browns = DEEP_BROWN if deep else TRUE_BROWN
    name = TEXTURE_NAME + ("_DeepBrown" if deep else "_Brown")
    return _write_grid_png(path, name, lambda sw, hx: hex_to_rgb(browns.get(sw, hx)), "sRGB")


def write_metal_png(path):
    """White where a swatch is metal (METAL_SWATCHES), black elsewhere; a Non-Color mask for Metallic."""
    return _write_grid_png(path, TEXTURE_NAME + "_Metal", lambda sw, hx: (1.0,) * 3 if sw in METAL_SWATCHES else (0.0,) * 3,
                           "Non-Color")
