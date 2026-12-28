"""The pets (issue #527; the game's #511 and #512, switch `pets`): the eight cats a crate holds, one model each.

    CleanACat_Pet_<Name>    Common Clover and Ghost, Uncommon Ooze and Glitch, Rare Angler and Nebula, Epic Dragon,
                            Legendary Blaze (#883: Catch a Cat Cafe's secret cats and dragons; Design-Agent's names,
                            which CrateRules.PETS lists; they replaced Cozy, Scrubby, Pebble, Pickle, Koi, Bamboo,
                            Coral and Nimbus slot for slot)
    CleanACat_Pet_Starcoat  the gift stand's pet (#502, the game's #521), never in a crate: the roster's star coat
                            with a big pink present bow on its head and a small present on its back

A pet is the roster cat's body on all fours (cats.build_cat, body A) in a coat no customer's cat wears, with spa
pieces built on: a Common has one piece, an Uncommon two, a Rare two and a tail piece, the Epic a lit gem as well,
the Legendary a halo, wings and gems. The pieces are props.py pieces (PROPS, PROPS2, PIECES), registered here under
the pet's name, so they nest and follow exactly as a special cat's do.

The star up look (a pet fuses up to star 3): gold stars standing on the rump, two at star 2 and a third, taller one
with a small lit gem at star 3. They are the objects `_Star2` and `_Star3`, child Models with the attribute
`StarLevel`; the game removes every child Model whose StarLevel is above the pet's star. Every back piece keeps the
rump clear for them (BACK_END).

Root attributes: Pet true, PetId (the name), Rarity, PetScale (the game scales the model by it; a pet is a small
cat beside the player or a worker). Attachment `Burst` in the root's first part, over the head and its piece, where
the reveal's sparkle goes. Nothing collides (the game switches collision off on every part). No rules in the model.
"""
import math

from mathutils import Matrix, Vector

import cats
import palette
import props
import rbx_export
from common import Builder
from props import GOLD, NEON_GOLD, NEON_MINT, NEON_SKY, STAR, Pen, _heart, _rx, _ry, _rz, _tail_axes

PREFIX = "CleanACat_Pet_"
PET_SCALE = 0.7
BUDGET = 2400
BACK_END = 0.28             # a back piece ends here at the latest (the back frame's y): the stars stand behind it
STAR_Y = 0.36               # where the stars' plate lies across the rump, against the tail's root

PETS = {
    # Derek on dev, 2026-11-26 (#883): "make all the pet models really cool like dragon cat, phoenix cat, clover cat
    # ... the old secret cats from asset repo". Each grew from one of Catch a Cat Cafe's secret cats or dragons (his
    # own earlier game, Roblox-Asset-Library), in Bubble Pastel, and climbs in wow with its rarity: a Common wears
    # one piece with one small lit spot, an Uncommon two pieces, a Rare two with lit parts, the Epic and the
    # Legendary wings, lit parts and a tail piece. Names: Design-Agent, 2026-11-27.
    # a lucky mint green cat with cream spots and gold socks, a four leaf clover and a gold horseshoe on its head
    "Clover":  dict(rarity="Common", fur="eye_green", second="spa_mint", eyes="eye_gold", pattern="spots",
                    muzzle="spa_cream", socks="fur_golden", tip="spa_mint", nose="nose_dark", eye_k=1.1),
    # a pale lilac ghost cat fading to lavender, a curled tail, short legs, a crown of three little ghost flames
    "Ghost":   dict(rarity="Common", fur="coat_lilac_light", second="pastel_lilac", eyes="eye_sky", pattern="gradient",
                    muzzle=None, nose="nose_bubblegum", tip="pastel_lilac", curl=True, short_legs=True, lids=True,
                    inner_ear="fur_lavender", eye_k=1.12),
    # lime slime fading to mint, slime pooled on its head and dripping down, a jar of glowing slime on its back
    "Ooze":    dict(rarity="Uncommon", fur="eye_chartreuse", second="spa_mint", eyes="pastel_sky", pattern="gradient",
                    muzzle=None, nose="nose_dark", tip="spa_mint", socks="eye_green", eye_k=1.12),
    # mint with pink and ink pixel tiles, odd eyes, coming apart into pixels, a broken checker sprite on its back
    "Glitch":  dict(rarity="Uncommon", fur="eye_mint", second="fur_bubblegum", third="coat_inky", eyes="spa_bubblegum",
                    eyes2="eye_sky", pattern="solid", tiles=True, muzzle=None, nose="nose_dark", tip="fur_bubblegum",
                    toes=("fur_bubblegum", "coat_inky", "coat_inky", "fur_bubblegum"), eye_k=1.1),
    # from the deep end of the pool: sky to deep blue with lit mint spots, a lit lure over its brow and a sail fin
    "Angler":  dict(rarity="Rare", fur="pastel_sky", second="bow_sky", third="galaxy_blue", eyes="eye_mint",
                    pattern="gradient", muzzle=None, nose="nose_dark", socks="galaxy_blue", tip="eye_mint",
                    sprinkles=("eye_mint", "sparkle", "spa_sky", "eye_mint", "pearl"), eye_k=1.12),
    # its own little solar system: lilac and violet clouds with pink, a ringed planet orbiting its head, stars behind
    "Nebula":  dict(rarity="Rare", fur="velvet_lilac", second="aurora_violet", third="fur_bubblegum", eyes="eye_mint",
                    pattern="patches", sparkle=True, speck_out=(0.035, 0.035), muzzle=None, nose="nose_dark", tip="fur_bubblegum", eye_k=1.1),
    # a blossom dragon: bubblegum fading to pearl, pearl horns with blossoms, pink dragon wings, lit petal spines
    "Dragon":  dict(rarity="Epic", fur="fur_bubblegum", second="pearl", third="apron_pink", eyes="eye_violet",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_bubblegum", socks="pearl", tip="pearl",
                    tail_thick=0.3, scale=1.08, eye_k=1.1),
    # the phoenix cat, the showpiece: butter fading to apricot and pink, long fur, a fan of flame feathers on its
    # head, wide wings of fire and a burning plume on its tail. Sunrise colours, so it never reads as the special
    # customer's red Phoenix
    "Blaze":   dict(rarity="Legendary", fur="pastel_butter", second="fur_apricot", third="fur_strawberry",
                    eyes="eye_gold", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None, nose="nose_bubblegum", fluffy=True,
                    tail_thick=0.3, socks="fur_apricot", tip="fur_strawberry", scale=1.12, eye_k=1.1),
    # #1892 (the owner's playtest on 2026-12-06: "add more rarer pets to crates"; Design's names). The Bubble Crate's
    # second Epic and second Legendary.
    # a pearl diver's find: pearl fading to pale sky and lilac, a scallop shell crown round a big lit pearl, shell
    # wings with a lit pearl on every rib and a lit pearl on its tail
    "Pearl":   dict(rarity="Epic", fur="pearl", second="pastel_sky", third="coat_lilac", eyes="eye_violet",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_bubblegum", socks="fur_rose",
                    tip="fur_rose", tail_thick=0.3, scale=1.08, eye_k=1.1),
    # a little angel: long cotton white fur fading to butter, a lit gold halo over its head, wide white feather
    # wings with lit gold tips and a lit star on its tail
    "Halo":    dict(rarity="Legendary", fur="coat_cotton", second="coat_star_light", third="pastel_butter",
                    eyes="eye_sky", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None,
                    nose="nose_bubblegum", fluffy=True, tail_thick=0.3, socks="gold_light", tip="gold_light",
                    scale=1.12, eye_k=1.1),
    # The Garden Crate's pets (#1892, Design's names): things that grow. Commons and Uncommons first.
    # a seedling: cream fading to mint with leaf green socks, two big leaves on a stem on its head, a lit dew drop
    "Sprout":  dict(rarity="Common", fur="spa_cream", second="spa_mint", eyes="eye_green", pattern="gradient",
                    muzzle=None, nose="nose_bubblegum", socks="leaf_green", tip="leaf_green", eye_k=1.1),
    # a little branch come to life: acorn brown with oat stripes, two twig antlers in leaf, one lit berry
    "Twig":    dict(rarity="Common", fur="fur_acorn", second="fur_oat", eyes="eye_amber", pattern="stripes",
                    muzzle="fur_oat", nose="nose_dark", tip="leaf_green", eye_k=1.1),
    # a walking flower bed: peach with strawberry patches, a band of three blossoms on its head, petals down its back
    "Petal":   dict(rarity="Uncommon", fur="fur_peach", second="fur_strawberry", eyes="eye_mint", pattern="patches",
                    muzzle="spa_cream", nose="nose_bubblegum", tip="spa_cream", eye_k=1.12),
    # a bumblebee: butter with soot stripes and soot socks, short legs, two feelers with lit tips, pearl wings and
    # a honey pot on its back
    "Bumble":  dict(rarity="Uncommon", fur="pastel_butter", second="fur_soot", eyes="eye_amber", pattern="stripes",
                    stripes2=True, muzzle=None, nose="nose_dark", socks="fur_soot", tip="fur_soot", short_legs=True,
                    eye_k=1.12),
    # a fern from the shady corner: fern green fading to moss, three fronds on its head and two more arching off
    # its shoulders, lit dew on every frond and a lit bud on its tail
    "Fern":    dict(rarity="Rare", fur="fur_fern", second="fur_moss", third="spa_mint", eyes="eye_chartreuse",
                    pattern="gradient", muzzle=None, nose="nose_dark", socks="fur_moss", tip="spa_mint", eye_k=1.12),
    # a pond fish of a cat: cotton white with marmalade patches, a lily pad and a lit lotus bud on its head, a
    # marmalade fin down its back with lit pearls and a fan fin on its tail
    "Finn":    dict(rarity="Rare", fur="coat_cotton", second="fur_marmalade", third="fur_ginger", eyes="eye_sky",
                    pattern="patches", muzzle=None, nose="nose_bubblegum", tip="fur_marmalade", eye_k=1.12),
    # the rose bush's guard: emerald fading to berry, a bramble crown with pearl thorns and a red rose, wings of
    # thorned leaves with lit berries, a lit rose bud on its tail
    "Thorn":   dict(rarity="Epic", fur="fur_emerald", second="royal_berry", third="leaf_dark", eyes="eye_gold",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_dark", socks="royal_berry",
                    tip="royal_berry", tail_thick=0.3, scale=1.08, eye_k=1.1),
    # a water lily opened at dawn: pearl fading to rose and lilac, a lotus crown round a lit gold heart, wings of
    # big lotus petals with lit tips, a lit lotus on its tail
    "Lotus":   dict(rarity="Epic", fur="pearl", second="fur_rose", third="pastel_lilac", eyes="eye_mint",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_bubblegum", socks="fur_rose",
                    tip="pastel_lilac", tail_thick=0.3, scale=1.08, eye_k=1.1),
    # the whole garden in flower: long butter fur fading to bubblegum and lilac, a wheel of petals in every colour
    # behind its head, butterfly wings with lit spots and a lit blossom on its tail
    "Bloom":   dict(rarity="Legendary", fur="pastel_butter", second="spa_bubblegum", third="pastel_lilac",
                    eyes="eye_violet", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None,
                    nose="nose_bubblegum", fluffy=True, tail_thick=0.3, socks="spa_mint", tip="spa_mint",
                    scale=1.12, eye_k=1.1),
    # the longest day and the longest night: long indigo fur fading to violet and gold, a gold sun with lit rays
    # behind its head and a moon on its brow, wings of light from gold to sky, a lit star on its tail
    "Solstice": dict(rarity="Legendary", fur="fur_indigo", second="aurora_violet", third="fur_golden",
                     eyes="eye_gold", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None,
                     nose="nose_dark", fluffy=True, tail_thick=0.3, socks="fur_golden", tip="fur_golden",
                     scale=1.12, eye_k=1.1),
    # The Royal Crate's pets (#1892, Design's names): a little court. No Commons.
    # the page: sky blue with a cream chest and socks, a feathered cap worn to one side, a scroll on its back
    "Page":    dict(rarity="Uncommon", fur="pastel_sky", second="spa_cream", eyes="eye_amber", pattern="solid",
                    muzzle="spa_cream", nose="nose_bubblegum", socks="spa_cream", tip="spa_cream", eye_k=1.12),
    # the duchess: lilac fading to pearl, a small silver tiara with lit gems, a big satin bow on her back
    "Duchess": dict(rarity="Uncommon", fur="pastel_lilac", second="pearl", eyes="eye_violet", pattern="gradient",
                    muzzle=None, nose="nose_bubblegum", tip="pearl", lids=True, eye_k=1.12),
    # the knight: silver with slate socks, a helm with a berry plume and a lit visor slit, a shield with a lit
    # crest on its back and a pennant on its tail
    "Knight":  dict(rarity="Rare", fur="fur_silver", second="fur_slate", third="fur_mist", eyes="eye_sky",
                    pattern="gradient", muzzle=None, nose="nose_dark", socks="fur_slate", tip="royal_berry",
                    eye_k=1.12),
    # the jester: bubblegum with mint patches, odd eyes, a three horned hat with lit bells, a ruff of points on
    # its back and a lit bell on its tail
    "Jester":  dict(rarity="Rare", fur="spa_bubblegum", second="spa_mint", third="pastel_butter", eyes="eye_mint",
                    eyes2="eye_violet", pattern="patches", muzzle=None, nose="nose_dark", tip="pastel_butter",
                    toes=("spa_mint", "pastel_butter", "pastel_butter", "spa_mint"), eye_k=1.12),
    # the prince: deep blue fading to sky, gold socks, a gold crown with lit sky gems, a berry cape with pearl
    # trim and a lit gem on his tail
    "Prince":  dict(rarity="Epic", fur="galaxy_blue", second="pastel_sky", third="bow_sky", eyes="eye_gold",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_dark", socks="gold_light",
                    tip="gold_light", tail_thick=0.3, scale=1.08, eye_k=1.1),
    # the princess: bubblegum fading to pearl, a tall tiara with a lit heart, a gown bow with long ribbons and lit
    # hearts, a lit gem on her tail
    "Princess": dict(rarity="Epic", fur="fur_bubblegum", second="pearl", third="fur_rose", eyes="eye_sky",
                     pattern="gradient", sparkle=True, muzzle=None, nose="nose_bubblegum", socks="pearl",
                     tip="pearl", tail_thick=0.3, scale=1.08, eye_k=1.1, lids=True),
    # the king: long berry fur fading to gold, a great arched crown with lit gems, an ermine mantle with gold
    # wings rising from it and a lit orb on his tail
    "King":    dict(rarity="Legendary", fur="royal_berry", second="fur_rust_red", third="fur_golden",
                    eyes="eye_gold", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle="spa_cream",
                    nose="nose_dark", fluffy=True, tail_thick=0.3, socks="gold_light", tip="gold_light",
                    scale=1.12, eye_k=1.1),
    # the queen: long velvet lilac fur fading to pearl, a tall pearl crown with lit violet gems, an ermine mantle
    # with pearl wings and a lit heart on her tail
    "Queen":   dict(rarity="Legendary", fur="velvet_lilac", second="pastel_lilac", third="pearl",
                    eyes="eye_mint", pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), speck_shift=(0.0, -0.07),
                    muzzle=None,
                    nose="nose_bubblegum", fluffy=True, tail_thick=0.3, socks="pearl", tip="pearl",
                    scale=1.12, eye_k=1.1, lids=True),
    # The Snow Crate's pets (#2672, snow-crate.md; Design's names): winter things. Ice blue, snow white and knit
    # wool, never purple (the Royal Crate's colour). Frost, Sleet and Snowball are cats like every pet (the game
    # moves a pet by its cat pieces), drawn as a fox, an owl and a snowman.
    # a white kitten in a sky knit coat with a white snowflake on its back and a little lit snowflake clip
    "Flurry":  dict(rarity="Common", fur="coat_cotton", second="fur_white", eyes="eye_sky", pattern="solid",
                    muzzle=None, nose="nose_bubblegum", tip="pastel_sky", inner_ear="apron_pink", scale=0.94,
                    eye_k=1.14),
    # a grey kitten with red knit mittens on its front paws and a red knit cap to match
    "Mitten":  dict(rarity="Common", fur="fur_grey", second="fur_silver", eyes="eye_gold", pattern="solid",
                    muzzle="offwhite", nose="nose_pink", tip="fur_silver", toes=("shirt_red", "shirt_red", None, None),
                    scale=0.94, eye_k=1.14),
    # a cream cat (pale cream: a beige coat reads as a skin tone field at the image gate) in fluffy pink earmuffs and a pink knit capelet with two pompom ties
    "Pom":     dict(rarity="Uncommon", fur="spa_cream", second="offwhite", eyes="eye_mint", pattern="solid",
                    muzzle="offwhite", nose="nose_bubblegum", tip="spa_cream", eye_k=1.12),
    # a ginger tabby in a long mint and cream striped scarf with tasselled ends, a knit band to match
    "Tassel":  dict(rarity="Uncommon", fur="fur_ginger", second="fur_orange_dark", eyes="eye_green", pattern="stripes",
                    muzzle="spa_cream", nose="nose_dark", tip="spa_cream", eye_k=1.12),
    # an ice fox: ice blue fading to snow, big frost tipped ears, a snow white ruff, a big brush tail with frost
    # crystals on its tip
    "Frost":   dict(rarity="Rare", fur="pastel_sky", second="tile_sky", third="offwhite", eyes="eye_gold",
                    pattern="gradient", muzzle="offwhite", nose="nose_dark", fluffy=True, ruff="offwhite",
                    ear_k=1.4, inner_ear="offwhite", socks="offwhite", tip="offwhite", tail_thick=0.34, eye_k=1.1),
    # a small grey owl: round, short legs, a cream face, big gold eyes and tufted ears, a tiny sky bobble hat,
    # folded wings and a fan of tail feathers
    "Sleet":   dict(rarity="Rare", fur="fur_blue", second="fur_slate", eyes="eye_gold", pattern="solid",
                    muzzle="spa_cream", nose="fur_orange", ear_tufts=True, short_legs=True, tip="fur_slate",
                    scale=0.94, eye_k=1.35),
    # pale ice blue with sparkles, a crown of icicles round a lit gem, a sky coat with snowflakes and an icicle
    # fringe, crystal wings and a lit snowflake on its tail
    "Icicle":  dict(rarity="Epic", fur="tile_sky", second="pastel_sky", third="offwhite", eyes="eye_sky",
                    pattern="gradient", sparkle=True, muzzle=None, nose="nose_bubblegum", socks="offwhite",
                    tip="offwhite", tail_thick=0.3, scale=1.08, eye_k=1.1),
    # the snowman cat: a round snow white cat with coal eyes and a carrot nose, a coal top hat, a big snowball on
    # its back with twig arms, a red scarf with lit bells and a twig tail. It hops (motion-fx)
    "Snowball": dict(rarity="Legendary", fur="coat_cotton", second="offwhite", third="tile_sky", eyes="night_sky",
                     pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None, nose="fur_marmalade",
                     fluffy=True, short_legs=True, tail_thick=0.3, tip="fur_acorn", scale=1.12, eye_k=1.12),
}

# The gift stand's pet (gift.py, #502): no crate holds it. Gameplay-Engineer named it after the roster's Starcoat, so
# it wears that coat; the present bow and the present on its back say it is the gift and not a customer's cat.
# `pet_rarity` is what the model's `Rarity` attribute says: the game has the gift pet as Uncommon
# (`CrateRules.GIFT_PETS`), so a free pet does not outshine a crate's Legendary. The coat's own `rarity` stays the
# roster's, because the cat generator reads it for the star specks.
GIFT_PETS = {
    "Starcoat": dict(cats.ROSTER["Starcoat"], gift=True, pet_rarity="Uncommon"),
}
# The starter pack's pet (#1090; Derek, 2026-11-27, on the starter card: "make it like a golden flashing pet or crate
# or something crazy"). Only the starter pack gives it: no crate holds it. A cat of solid gold (the three metal
# golds, so it shines in the game), sky blue eyes, a jewelled crown with lit gems, wide gold wings with white hot
# tips and a lit star on its tail.
STARTER_PETS = {
    "Midas": dict(rarity="Epic", fur="gold_mid", second="gold_light", third="gold_dark", eyes="eye_sky",
                  pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle="gold_light", nose="nose_bubblegum",
                  fluffy=True, tail_thick=0.3, socks="gold_light", tip="gold_light", scale=1.12, eye_k=1.1, ear_k=1.2, ears="gold_light",
                  starter=True),
}
# CatPass season 1's pet (#1883, Gameplay's name): no crate holds it. A round fluffy cat in cotton white fading to
# bubblegum and sky, a cheerleader's pompom of three colours on its head, a ribbon bow with two pompoms on its back
# and a pompom on its tail, the middle of each lit.
PASS_PETS = {
    "Pompom": dict(rarity="Epic", fur="coat_cotton", second="spa_bubblegum", third="pastel_sky", eyes="eye_violet",
                   pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle=None, nose="nose_bubblegum", fluffy=True,
                   socks="spa_bubblegum", tip="pastel_sky", tail_thick=0.3, scale=1.08, eye_k=1.12, pass_pet=True),
    # season 2's (#4803, "Starry Nights"): a sleepy moon cat, fluffy lavender fading to rose and pearl, half shut
    # eyes, a big gold crescent moon on its head over a cloud with two lit stars, wings of white cloud with a lit star on
    # each and a lit star on its tail
    "Snooze": dict(rarity="Epic", fur="fur_lavender", second="fur_rose", third="pearl", eyes="eye_gold",
                   pattern="gradient", sparkle=True, speck_out=(0.045, 0.03), muzzle="pearl", nose="nose_bubblegum",
                   fluffy=True, lids=True, socks="pearl", tip="pearl", tail_thick=0.3, scale=1.08, eye_k=1.12,
                   pass_pet=True),
}
# Winter Bells' pet (#2052, christmas-bells.md): bought with bells at the Event Booth, no crate holds it. A white cat
# with a red knit jumper (white stripes, a fur collar and green knit dots) and a gold bell under its chin (the object
# `_Bell`, its part named Bell, which Motion-FX swings when the bell rings), a red bobble hat with a holly sprig, its
# berries lit (`_Glow`).
EVENT_PETS = {
    "Jingle": dict(rarity="Epic", fur="coat_cotton", second="fur_white", eyes="eye_green", pattern="solid",
                   muzzle=None, nose="nose_bubblegum", fluffy=True, tip="coat_cotton", tail_thick=0.3, scale=1.05,
                   eye_k=1.12, event="Christmas"),
}
ALL = {**PETS, **GIFT_PETS, **STARTER_PETS, **PASS_PETS, **EVENT_PETS}


def key(name):
    """The name a pet's pieces are listed under in props.py: never a cat's own name (Starcoat is a roster cat)."""
    return "Pet" + name


# ------------------------------------------------------------------------------------------- the pieces --
# Each grew from a piece of the matching Catch a Cat Cafe cat (Roblox-Asset-Library, models/blender-generators/
# props.py); nothing hangs in the air: every part sits on the cat or on another part (#874, Derek 2026-11-26).
def _arc(P, c, r, a0, a1, n, size, sw, plane="xz"):
    """n boxes round an arc of radius r about c, from a0 to a1 degrees, each turned along the arc and lapping the
    next so the arc reads as one bent bar."""
    c = Vector(c)
    for k in range(n):
        a = math.radians(a0 + (a1 - a0) * (k + 0.5) / n)
        off = Vector((r * math.cos(a), 0.0, r * math.sin(a))) if plane == "xz" else \
            Vector((r * math.cos(a), r * math.sin(a), 0.0))
        rot = _ry(-math.degrees(a)) if plane == "xz" else _rz(math.degrees(a))
        P.box(tuple(c + off), (size[0], size[1] + 0.006 * (k % 2), size[2]), sw, rot=rot)   # no shared faces


def _blossom(P, c, r, sw, heart="pastel_butter", rot=None):
    """A five petal blossom lying in its own XY plane (`rot` stands it up), a butter heart in the middle."""
    R = rot or Matrix.Identity(3)
    c = Vector(c)
    for k in range(5):
        a = math.radians(72 * k + 90)
        P.ico(tuple(c + R @ Vector((r * 0.55 * math.cos(a), r * 0.55 * math.sin(a), 0.0))), r * 0.48, sw,
              scale=(1.0, 1.0, 0.45), rot=R)
    P.ico(tuple(c + R @ Vector((0, 0, 0.02))), r * 0.3, heart)


def clover_crown(ctx):
    """Clover (Common): a four leaf clover lying low on its head between its ears, tipped toward the face like a hair
    clip, each leaf a heart of two lobes, a small lit gem at its heart (the object `_Glow`), and a gold horseshoe
    standing behind it, open end up. From Lucky Clover's clover_crown, without the coins that turned in the air.
    No stalk: a clover held up on a stem made a tall knob on a stick in the portrait's outline (image gate, 2026-11-27)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.02, 0.4))
    c, tip = Vector((0, -0.04, 0.16)), _rx(45)                                          # low, its face tipped forward
    for k in range(4):
        a = math.radians(45 + 90 * k)
        at = c + tip @ Vector((0.1 * math.cos(a), 0.1 * math.sin(a), 0))
        for s in (-1, 1):
            b = math.radians(45 + 90 * k + s * 30)
            P.ico(tuple(at + tip @ Vector((0.075 * math.cos(b), 0.075 * math.sin(b), 0.008 * (2 * k + (s > 0))))),
                  0.11, ("leaf_green", "eye_green")[(k + (s > 0)) % 2], scale=(1, 1, 0.42), rot=tip)
    G.ico(tuple(c), 0.1, NEON_GOLD)                                                     # set in among the leaves
    _arc(P, (0, 0.2, 0.2), 0.2, 200, 340, 6, (0.12, 0.08, 0.08), GOLD)                  # the horseshoe, on the head


def ghost_flames(ctx):
    """Ghost (Common): a crown of three little ghost flames on a pale band round the head, lit sky blue at their
    hearts (the object `_Glow`). From Cafe Ghost and the library's wisps: a ghost's own will-o'-the-wisp."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.2))
    P.box((0, 0, 0.03), (2 * w + 0.06, 2 * d + 0.06, 0.1), "pastel_lilac")             # the band
    for x, h, y in ((-0.3, 0.34, 0.02), (0.0, 0.46, -0.04), (0.3, 0.34, 0.02)):
        P.ico((x, y, 0.14), 0.13, "coat_lilac_light", scale=(1, 0.85, 1))               # each flame's bowl
        P.pyramid((x, y, 0.16), 0.2, h, "coat_lilac_light", rot=_rz(45))                # and its tip
        G.ico((x, y - 0.06, 0.16), 0.07, NEON_SKY)


def slime_cap(ctx):
    """Ooze (Uncommon): slime pooled on its head, running down its brow and sides in drips with a lit bead on each
    end, and a little crown of lit slime spikes standing in the pool (the object `_Glow`). From Ooze's
    slime_crown, without the bubbles that rose off it."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.1))
    P.box((0, 0, 0.035), (2 * w + 0.08, 2 * d + 0.08, 0.09), "eye_green")
    for x, h in ((-0.34, 0.26), (-0.12, 0.14), (0.1, 0.22), (0.32, 0.12)):             # drips down the brow
        P.box((x, -(d + 0.03), -h / 2 + 0.05), (0.11, 0.06, h + 0.04), "eye_green")
        G.ico((x, -(d + 0.03), -h + 0.02), 0.06, "eye_chartreuse")
    for sx, drips in ((1, ((-0.12, 0.24), (0.16, 0.36))), (-1, ((-0.04, 0.3), (0.2, 0.16)))):   # and both sides
        for y, h in drips:
            P.box((sx * (w + 0.03), y, -h / 2 + 0.05), (0.06, 0.11, h + 0.04), "eye_green")
            G.ico((sx * (w + 0.03), y, -h + 0.02), 0.06, "eye_chartreuse")
    for k in range(5):                                                                  # the crown's spikes
        a = math.radians(72 * k + 18)
        G.pyramid((0.17 * math.cos(a), 0.17 * math.sin(a), 0.07), 0.12, 0.24, "eye_chartreuse")
    P.ring((0, 0, 0.1), 0.2, 0.06, 0.06, "spa_mint", segments=10)


def slime_jar(ctx):
    """Ooze's back piece: a round jar of lit slime strapped on its back (the object `_Jar_Glow` is the slime in it),
    a mint lid, and slime spilling down both flanks. From Ooze's toxic_barrel, made a spa jar."""
    P = ctx.pen("back")
    G = ctx.piece("Jar_Glow", "back", (0, 0.02, 0.2))
    hw = ctx.back_w / 2
    P.box((0, 0.02, 0.015), (2 * hw + 0.04, 0.12, 0.05), "spa_mint")                   # the strap
    P.cyl((0, 0.02, 0.2), 0.19, 0.34, "pearl", segments=12)                             # the jar
    G.cyl((0, 0.02, 0.17), 0.16, 0.26, "eye_chartreuse", segments=12)                   # the slime, proud of the glass
    P.cyl((0, 0.02, 0.4), 0.15, 0.08, "spa_mint", segments=12)                          # the lid
    P.ico((0, 0.02, 0.45), 0.06, "spa_mint")
    for sx, drips in ((1, ((-0.08, 0.2), (0.12, 0.3))), (-1, ((0.0, 0.26), (0.16, 0.14)))):
        for y, h in drips:
            G.box((sx * (hw + 0.025), y, -h / 2 + 0.04), (0.05, 0.1, h + 0.04), "eye_chartreuse")
            G.ico((sx * (hw + 0.025), y, -h + 0.02), 0.055, "eye_chartreuse")


def pixel_crown(ctx):
    """Glitch (Uncommon): it is coming apart into pixels. A broken row of cubes sits along the top of its head, each a
    little higher or lower than the next and the end ones slipping off past the ears (lit pink ones in the object
    `_Glow`), and two bright slices of its head have slid out sideways like a torn scanline. From Glitch's
    glitch_pixels. Low and wide on purpose: a stair of cubes climbing off one ear read as a raised finger in the
    portrait's outline (image gate, 2026-11-27)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.1))
    P.box((0.01, 0.0, 0.0), (2 * w + 0.2, 0.11, 0.05), "coat_inky")                    # the torn scanline they sit on
    for k, (x, z, sz, sw) in enumerate(((-w - 0.04, 0.02, 0.13, "fur_bubblegum"), (-0.24, 0.11, 0.2, "eye_mint"),
                                        (0.0, 0.06, 0.16, "coat_inky"), (0.22, 0.12, 0.2, "fur_bubblegum"),
                                        (w + 0.06, 0.04, 0.14, "eye_mint"))):
        (G if sw == "fur_bubblegum" else P).box((x, 0.02 * (-1) ** k, z), (sz, sz, sz), sw)
    for sx, z, edge, y in ((1, -0.2, "fur_bubblegum", -0.05), (-1, -0.44, "eye_sky", 0.05)):
        P.box((sx * (w + 0.05), y, z), (0.16, 2 * d - 0.08, 0.12), "eye_mint")          # a slice, slid out
        G.box((sx * (w + 0.15), y, z), (0.05, 2 * d - 0.08, 0.12), edge)                # its bright torn edge


def error_sprite(ctx):
    """Glitch's back piece: a broken sprite on a stalk over its back, the pink and ink checker of a missing texture
    (lit pink squares in `_Sprite_Glow`), two pixels dropping off it down a thread to the coat."""
    P = ctx.pen("back")
    G = ctx.piece("Sprite_Glow", "back", (0, 0, 0.3))
    P.box((0, 0.0, 0.1), (0.06, 0.06, 0.24), "coat_inky")                              # its stalk
    for i in range(3):
        for j in range(3):
            pink = (i + j) % 2 == 0
            (G if pink else P).box((0, -0.14 + 0.14 * i, 0.28 + 0.14 * j), (0.07 + 0.006 * pink, 0.14, 0.14),
                                   "fur_bubblegum" if pink else "coat_inky")
    P.bar((0, 0.18, 0.3), (0.0, 0.42, 0.02), 0.025, 0.025, "coat_inky")
    G.box((0, 0.26, 0.2), (0.09, 0.09, 0.09), "fur_bubblegum")
    P.box((0, 0.35, 0.1), (0.07, 0.07, 0.07), "eye_mint")


def angler_lure(ctx):
    """Angler (Rare): a lure on a long stalk arching over its brow with a lit bulb hanging in front of its face, lit
    beads up the stalk (the object `_Glow`), and a finned frill at each cheek. From Abyss's angler_lure."""
    P, w = ctx.pen("head"), ctx.hw
    G = ctx.piece("Glow", "head", (0, -0.5, 0.3))
    pts = [Vector((0, 0.1, -0.04)), Vector((0, 0.06, 0.34)), Vector((0, -0.2, 0.56)), Vector((0, -0.52, 0.5)),
           Vector((0, -0.66, 0.26))]
    for a, b in zip(pts, pts[1:]):
        P.bar(tuple(a), tuple(b), 0.06, 0.06, "galaxy_blue")
    tip = pts[-1] + Vector((0, 0, -0.1))
    P.bar(tuple(pts[-1]), tuple(tip), 0.04, 0.04, "galaxy_blue", up=(0, 1, 0))      # straight down: up must not be Z
    G.ico(tuple(tip + Vector((0, 0, -0.06))), 0.13, NEON_MINT)
    G.ico(tuple(tip + Vector((0, -0.06, -0.06))), 0.07, STAR)
    for p in pts[1:4]:
        G.ico(tuple(p), 0.045, NEON_MINT)
    for sx in (-1, 1):                                                     # the cheek frills: three fin rays each
        for dz, L in ((0.12, 0.3), (-0.08, 0.36), (-0.28, 0.28)):
            a = Vector((sx * (w - 0.04), 0.12, -0.3 + dz * 0.4))
            b = a + Vector((sx * L, 0.1, dz))
            P.bar(tuple(a), tuple(b), 0.13, 0.03, "bow_sky", up=(0, 1, 0))
            G.bar(tuple(a + (b - a) * 0.3), tuple(b + (b - a) * 0.06), 0.035, 0.04, NEON_MINT, up=(0, 1, 0))


def fin_sail(ctx):
    """Angler's back piece: a tall sail fin down its back on lit ribs (the object `_Sail_Glow`), with lit pearls
    of light along both flanks. From Abyss's fin_sail."""
    P = ctx.pen("back")
    G = ctx.piece("Sail_Glow", "back", (0, 0, 0.2))
    n, L = 9, min(ctx.back_len * 0.86, 2 * (BACK_END + 0.3))
    y0 = BACK_END - L
    for k in range(n):
        f = k / (n - 1)
        y = y0 + L * f
        h = 0.14 + 0.44 * math.sin(math.pi * (0.12 + 0.8 * f)) ** 1.5
        P.box((0, y, h / 2 - 0.02), (0.04, L / (n - 1) + 0.012, h), ("bow_sky", "galaxy_blue")[k % 2])
        if k % 2 == 0:
            G.box((0, y, h / 2 + 0.02), (0.056, 0.03, h + 0.06), NEON_MINT)
    for sx in (-1, 1):
        for k in range(3):
            G.ico((sx * (ctx.back_w / 2 - 0.02), y0 + L / 4 + L / 4 * k, -0.04), 0.05, NEON_MINT)


def orbit_ring(ctx):
    """Nebula (Rare): its own little solar system. A tilted lit ring round its head, lapping the head at one side
    (the object `_Glow`), a ringed pink planet and a pearl moon riding it, and a lit crescent moon standing between
    the ears. From Nebula's orbit_ring, the ring brought in to touch the head."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.1))
    tilt = _ry(16) @ _rx(-8)
    R = max(w, d) + 0.02                               # its inside laps the head's sides
    c = Vector((0, 0.0, -0.12))
    G.ring(tuple(c), R, 0.07, 0.05, "eye_mint", rot=tilt, segments=16)   # mint: it reads on the lilac
    for ang, r, sw, belt in ((205, 0.11, "fur_bubblegum", "pastel_butter"), (25, 0.075, "pearl", None)):
        a = math.radians(ang)
        at = c + tilt @ Vector((R * math.cos(a), R * math.sin(a), 0))
        P.ico(tuple(at), r, sw)
        if belt:                                                           # the planet's own ring
            P.ring(tuple(at), r + 0.05, 0.03, 0.018, belt, rot=_ry(-25) @ _rx(20), segments=10)
    m = Vector((0.06, 0.04, 0.0))                                          # the crescent: its lower horn on the head
    for k in range(7):
        a = math.radians(-78 + 26 * k)
        t = 0.11 - 0.022 * abs(k - 3)
        G.box(tuple(m + Vector((-0.19 * math.cos(a) + 0.07, 0.005 * (k % 2), 0.19 + 0.19 * math.sin(a)))), (t, 0.07, 0.1), STAR,
              rot=_ry(math.degrees(-a)))


def star_trail(ctx):
    """Nebula's back piece: a constellation over its back, three lit stars joined by lit lines (the object
    `_Stars_Glow`), on a lilac thread down to the coat. From Nebula's star_trail."""
    P = ctx.pen("back")
    G = ctx.piece("Stars_Glow", "back", (0, 0, 0.3))
    pts = [Vector((-0.16, -0.22, 0.26)), Vector((0.1, 0.0, 0.42)), Vector((-0.04, 0.2, 0.3))]
    for a, b in zip(pts, pts[1:]):
        G.bar(tuple(a), tuple(b), 0.03, 0.03, "aurora_violet")
    for p in (pts[0], pts[2]):
        P.box((p.x, p.y, p.z / 2 - 0.02), (0.035, 0.035, p.z + 0.06), "pastel_lilac")      # threads into the coat
    for p, r in zip(pts, (0.13, 0.17, 0.12)):
        G.star(tuple(p), r, r * 0.45, 0.05, STAR, rot=_rx(90))


def petal_horns(ctx):
    """Dragon (Epic): two curved pearl dragon horns sweeping back, a pink blossom at each base and a lit pink gem
    between them (the object `_Glow`). From Petal Dragon's petal_horns."""
    P = ctx.pen("head")
    for sx in (-1, 1):
        at, a = Vector((sx * 0.15, -0.06, -0.03)), -25
        for r1, r2, hgt, turn in ((0.1, 0.07, 0.22, 0), (0.07, 0.0, 0.26, -32)):
            a += turn
            Rm = _ry(sx * 18) @ _rx(a)
            dv = Rm @ Vector((0, 0, 1))
            P.cyl(tuple(at + dv * hgt / 2), r1, hgt, "pearl", r2=r2, rot=Rm, segments=8)
            at = at + dv * (hgt - 0.03)
        _blossom(P, (sx * 0.24, -0.16, 0.02), 0.13, "apron_pink", rot=_rx(60))
    G = ctx.piece("Glow", "head", (0, -0.26, 0.04))
    G.ico((0, -0.26, 0.04), 0.06, "neon_pink", scale=(1.0, 0.6, 1.3))


def blossom_wings(ctx):
    """Dragon's back piece: two bat dragon wings from the shoulders, pink membranes on pearl bones with a pearl claw
    on each tip; a ridge of lit petal spines down the back (the object `_Spines_Glow`); a lit pink gem on the tail
    (`_Tail_Gem_Glow`, riding the Tail). From Eclipse's dragon_wings and Petal Dragon's petal_spines."""
    U = ctx.pen("up")
    lean = _rx(-30)
    edge = [(0.12, 0.42), (0.22, 0.3), (0.38, 0.4), (0.44, 0.2), (0.56, 0.22), (0.54, 0.05), (0.62, 0.0), (0.4, -0.04)]
    tips = [(0.12, 0.42), (0.38, 0.4), (0.56, 0.22), (0.62, 0.0)]
    for sx in (-1, 1):
        W = Pen(U.b, U.at, U.R @ lean, U.s * 1.4)
        root = Vector((sx * 0.08, 0.05, 0.05))
        W.fan(tuple(root), (0.0, 0.0), [(sx * x, z) for x, z in edge], 0.03 + 0.004 * (sx > 0), "fur_bubblegum",
              rot=_rx(90))
        for i, (x, z) in enumerate(tips):                 # each bone a little thicker than the last: no shared faces
            fy = -0.024 - 0.004 * i
            W.bar(tuple(root + Vector((0, fy, 0))), tuple(root + Vector((sx * x, fy, z))), 0.045, 0.04 + 0.005 * i,
                  "pearl", up=(0, 1, 0))
            W.ico(tuple(root + Vector((sx * x, fy, z))), 0.04, "pearl")
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "apron_pink")
    P = ctx.pen("back")
    L = ctx.back_len
    P.box((0, 0.0, 0.012), (0.06, L * 0.7, 0.03), "pearl")
    G = ctx.piece("Spines_Glow", "back", (0, 0, 0.05))
    for k in range(5):
        y = -L * 0.3 + k * min(L * 0.6, BACK_END + L * 0.3) / 4
        h = 0.16 - 0.015 * abs(k - 2)
        G.ico((0, y, h / 2 - 0.01), 0.065, ("apron_pink", "fur_bubblegum")[k % 2], scale=(0.5, 1.0, h / 0.12))
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Gem_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.04), th * 0.7, "neon_pink", scale=(1, 1, 1.3))


def flame_fan(ctx):
    """Blaze (Legendary): a fan of seven flame feathers standing on its head, apricot outside, gold inside and white
    hot at the heart (lit in the object `_Glow`), and a lit gold gem on its brow. From Phoenix's flame_crest,
    spread into a crown so it never reads as the special customer's swept back crest."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.05, 0.3))
    P.box((0, 0.04, 0.03), (0.5, 0.2, 0.1), "fur_apricot")                              # the root on the crown
    for k in range(7):
        ang = -60 + 20 * k
        h = 0.62 - 0.05 * abs(k - 3)
        Rm = _ry(ang)
        base = Vector((0, 0.04 + 0.004 * (k % 2), 0.02))
        P.pyramid(tuple(base), 0.17, h, "fur_apricot", rot=Rm)
        G.pyramid(tuple(base + Rm @ Vector((0, -0.04, 0.08))), 0.11, h * 0.7, "fur_golden", rot=Rm)
        G.pyramid(tuple(base + Rm @ Vector((0, -0.07, 0.12))), 0.05, h * 0.42, STAR, rot=Rm)
    G.box((0, -0.3, -0.02), (0.13, 0.06, 0.13), NEON_GOLD, rot=_ry(45))


def sun_wings(ctx):
    """Blaze's back piece: two wide wings of flame feathers fanned from the shoulders, apricot at the root, gold
    then white hot at the tips (lit in `_Wings_Glow`), and a plume of three flame feathers on the tail
    (`_Tail_Plume_Glow`, riding the Tail). From Phoenix's fire_wings, in sunrise colours."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.05))
    lean = _rx(-24)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "fur_apricot")
    for sx in (-1, 1):
        for k in range(6):
            ang = math.radians(78 - 17 * k)
            L = 0.8 + 0.16 * math.sin(k / 5 * math.pi) + 0.07 * k
            root = Vector((sx * 0.08, 0.05 + 0.004 * k, 0.06))
            dv = lean @ Vector((sx * math.cos(ang), 0, math.sin(ang)))
            U.bar(tuple(root), tuple(root + dv * L * 0.62), 0.14, 0.036, "fur_apricot", up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.5), tuple(root + dv * L * 0.92), 0.12, 0.042, "fur_golden", up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.86), tuple(root + dv * L * 1.1), 0.08, 0.048, STAR, up=(0, 1, 0))
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Plume_Glow", "tail", tuple(tip))
    X = Vector((1.0, 0.0, 0.0))
    for k, sx in enumerate((-1, 0, 1)):
        u = (dv * math.cos(math.radians(28 * abs(sx))) + sx * X * math.sin(math.radians(28))).normalized()
        T.bar(tuple(tip - u * 0.04), tuple(tip + u * (0.42 + 0.08 * (sx == 0))), 0.13, 0.05 + 0.006 * k,
              ("fur_golden", STAR, "fur_golden")[k], up=tuple(a_))


def present_bow(ctx):
    """Starcoat the gift pet: a big pink present bow tied on the head, a paler heart in each loop and a small gold
    heart on the knot. Wider than any bow a customer's cat wears and in the middle of the head."""
    P = ctx.pen("head")
    y = -0.12
    for sx in (1, -1):
        tip = _ry(-18 * sx)
        P.sphere((sx * 0.31, y, 0.2), 0.3, "fur_strawberry", scale=(1.0, 0.5, 0.72), rot=tip, segments=8, rings=4)
        P.sphere((sx * 0.33, y - 0.06, 0.21), 0.15, "fur_rose", scale=(1.0, 0.5, 0.72), rot=tip, segments=8, rings=4)
    P.box((0, y, 0.11), (0.2, 0.2, 0.22), "fur_strawberry", bevel=True)
    _heart(P, (0.0, y - 0.105, 0.13), 0.065, GOLD, depth=0.03)


def present_pack(ctx):
    """Starcoat the gift pet's back piece: a small pink present with a gold ribbon and a gold knot, as on the stand."""
    P = ctx.pen("back")
    R = _rz(8)
    c = Vector((0.0, -0.02, 0.0))
    P.box(tuple(c + Vector((0, 0, 0.16))), (0.44, 0.4, 0.34), "spa_bubblegum", rot=R, bevel=True)
    P.box(tuple(c + Vector((0, 0, 0.168))), (0.12, 0.42, 0.352), GOLD, rot=R)
    P.box(tuple(c + Vector((0, 0, 0.174))), (0.46, 0.12, 0.36), GOLD, rot=R)
    for sx in (-1, 1):
        P.ico(tuple(c + R @ Vector((sx * 0.1, 0, 0.4))), 0.09, GOLD, scale=(1.2, 0.7, 0.8))
    P.ico(tuple(c + Vector((0, 0, 0.39))), 0.06, "gold_light")


def gold_crown(ctx):
    """Midas (the starter pack's pet): a gold crown of three points on its head, a white hot ball on each point and
    three lit gems on the band (the object `_Glow`): pink, sky and pink."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.02, 0.2))
    P.box((0, 0.02, 0.06), (0.44, 0.36, 0.14), "gold_light")                            # the band, between the ears
    for k in range(3):
        x = -0.13 + 0.13 * k
        h = 0.4 - 0.1 * abs(k - 1)
        P.pyramid((x, 0.02 + 0.004 * (k % 2), 0.08 + 0.008 * k + h / 2), 0.16, h, "gold_light")
        G.ico((x, 0.02, 0.1 + h - 0.05), 0.065, STAR)
    for k, sw in enumerate(("bow_pink", "bow_sky", "bow_pink")):
        G.box((-0.13 + 0.13 * k, -0.175, 0.06), (0.085, 0.05, 0.085), sw, rot=_ry(45))


def gold_wings(ctx):
    """Midas's back piece: two wide gold wings fanned from the shoulders, pale gold at the root, lit gold then white
    hot at the tips (`_Wings_Glow`), and a lit star standing on the tail's tip (`_Tail_Star_Glow`, riding the
    Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.05))
    lean = _rx(-24)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "gold_light")
    for sx in (-1, 1):
        for k in range(5):
            ang = math.radians(66 - 15 * k)
            L = 1.0 + 0.14 * math.sin(k / 4 * math.pi) + 0.06 * k
            root = Vector((sx * 0.08, 0.05 + 0.012 * k, 0.06))
            dv = lean @ Vector((sx * math.cos(ang), 0, math.sin(ang)))
            U.bar(tuple(root), tuple(root + dv * L * 0.66), 0.3, 0.036, "gold_light", up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.54), tuple(root + dv * L * 0.94), 0.25, 0.042, NEON_GOLD, up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.88), tuple(root + dv * L * 1.1), 0.15, 0.048, STAR, up=(0, 1, 0))
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Star_Glow", "tail", tuple(tip))
    T.star(tuple(tip + dv * 0.16), 0.24, 0.1, 0.08, NEON_GOLD, rot=_rx(78))
    T.bar(tuple(tip - dv * 0.04), tuple(tip + dv * 0.1), 0.08, 0.05, STAR, up=tuple(a_))


def shell_crown(ctx):
    """Pearl (Epic): an open scallop shell on its head, five ribs fanned out behind a big lit pearl (the object
    `_Glow`). Ours, not from the library."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, -0.04, 0.2))
    P.box((0, 0.04, 0.04), (0.46, 0.24, 0.1), "fur_rose")                               # the lower shell
    for k in range(5):
        Rm = _ry(-48 + 24 * k)
        h = 0.46 - 0.05 * abs(k - 2)
        P.box(tuple(Vector((0, 0.11 + 0.006 * k, 0.05)) + Rm @ Vector((0, 0, h / 2))), (0.16, 0.06, h),
              ("fur_rose", "apron_pink")[k % 2], rot=Rm)
    G.ico((0, -0.04, 0.2), 0.13, "pearl")


def shell_wings(ctx):
    """Pearl's back piece: two scallop shell wings fanned from the shoulders, four ribs each in two pinks with a lit
    pearl on every rib's tip (`_Wings_Glow`), and a lit pearl on the tail (`_Tail_Pearl_Glow`, riding the Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.05))
    lean = _rx(-24)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "fur_rose")
    for sx in (-1, 1):
        for k in range(4):
            ang = math.radians(72 - 21 * k)
            L = 0.6 + 0.12 * math.sin(k / 3 * math.pi)
            root = Vector((sx * 0.08, 0.05 + 0.006 * k, 0.06))
            dv = lean @ Vector((sx * math.cos(ang), 0, math.sin(ang)))
            U.bar(tuple(root), tuple(root + dv * L), 0.2, 0.036, ("fur_rose", "apron_pink")[k % 2], up=(0, 1, 0))
            G.ico(tuple(root + dv * (L + 0.02)), 0.065, "pearl")
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Pearl_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.05), th * 0.6, "pearl")


def halo_ring(ctx):
    """Halo (Legendary): a lit gold ring over its head (the object `_Glow`), held on a thin gold stem behind the
    ears so nothing hangs in the air, and a small gold star on the crown in front of the stem."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.4))
    P.box((0, 0.22, 0.03), (0.2, 0.1, 0.08), "gold_light")
    P.box((0, 0.26, 0.21), (0.05, 0.05, 0.4), GOLD)
    P.star((0, 0.16, 0.14), 0.11, 0.05, 0.05, "gold_light", rot=_rx(90))
    G.ring((0, 0, 0.4), 0.29, 0.07, 0.06, NEON_GOLD, segments=12)


def feather_wings(ctx):
    """Halo's back piece: two wide wings of white feathers fanned from the shoulders, pearl towards the tips and lit
    gold at the very ends (`_Wings_Glow`), and a lit star on the tail's tip (`_Tail_Star_Glow`, riding the Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.05))
    lean = _rx(-24)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "coat_cotton")
    for sx in (-1, 1):
        for k in range(6):
            ang = math.radians(74 - 16 * k)
            L = 0.86 + 0.16 * math.sin(k / 5 * math.pi) + 0.05 * k
            root = Vector((sx * 0.08, 0.05 + 0.006 * k, 0.06))
            dv = lean @ Vector((sx * math.cos(ang), 0, math.sin(ang)))
            U.bar(tuple(root), tuple(root + dv * L * 0.66), 0.2, 0.036, "coat_cotton", up=(0, 1, 0))
            U.bar(tuple(root + dv * L * 0.54), tuple(root + dv * L * 0.94), 0.16, 0.042, "pearl", up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.88), tuple(root + dv * L * 1.08), 0.1, 0.048, NEON_GOLD, up=(0, 1, 0))
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Star_Glow", "tail", tuple(tip))
    T.star(tuple(tip + dv * 0.14), 0.2, 0.085, 0.08, STAR, rot=_rx(78))
    T.bar(tuple(tip - dv * 0.04), tuple(tip + dv * 0.1), 0.08, 0.05, NEON_GOLD, up=tuple(a_))


# ------------------------------------------------------------------------------- the Garden Crate's pieces --
def sprout_leaves(ctx):
    """Sprout (Common): a seedling growing from a tuft on its head: a short stem and two big leaves in a V, a lit dew
    drop where they part (the object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.3))
    P.ico((0, 0.02, 0.05), 0.14, "leaf_dark", scale=(1.3, 1.0, 0.5))                    # the tuft it grows from
    P.box((0, 0.02, 0.17), (0.07, 0.07, 0.22), "leaf_green")                            # the stem
    for sx in (-1, 1):
        P.ico((sx * 0.19, 0.02, 0.38), 0.21, "leaf_green", scale=(1.0, 0.34, 0.62), rot=_ry(-sx * 34))
        P.bar((sx * 0.04, -0.045, 0.29), (sx * 0.3, -0.045, 0.46), 0.03, 0.03, "leaf_dark")   # its vein
    G.ico((0, -0.02, 0.31), 0.075, NEON_MINT)


def twig_antlers(ctx):
    """Twig (Common): two little branch antlers, each forked once, a leaf on every tip and one lit berry (the object
    `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0.14, 0.06, 0.4))
    for sx in (-1, 1):
        P.bar((sx * 0.2, 0.06, -0.02), (sx * 0.33, 0.06, 0.4), 0.075, 0.075, "fur_acorn")       # the branch
        P.bar((sx * 0.265, 0.06, 0.18), (sx * 0.1, 0.06, 0.36), 0.06, 0.06, "fur_acorn")       # its fork
        P.ico((sx * 0.36, 0.06, 0.46), 0.1, "leaf_green", scale=(1.25, 0.45, 0.8), rot=_ry(-sx * 30))
        P.ico((sx * 0.06, 0.06, 0.4), 0.085, "eye_green", scale=(1.25, 0.45, 0.8), rot=_ry(sx * 40))
    G.ico((0.14, 0.03, 0.4), 0.06, "bowl_red")


def blossom_band(ctx):
    """Petal (Uncommon): three blossoms in a row across its head on a leaf green band, tipped toward the face, a lit
    heart in the middle one (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, -0.06, 0.2))
    P.box((0, 0.0, 0.03), (2 * w + 0.06, 0.16, 0.09), "leaf_green")                    # the band
    tip = _rx(55)
    for x, r, sw in ((-0.29, 0.15, "spa_cream"), (0.0, 0.19, "spa_bubblegum"), (0.29, 0.15, "pastel_lilac")):
        _blossom(P, (x, -0.03, 0.17 + 0.03 * (x == 0)), r, sw, rot=tip)
    G.ico(tuple(Vector((0, -0.03, 0.2)) + tip @ Vector((0, 0, 0.085))), 0.062, NEON_GOLD, rot=_rz(20))


def petal_cape(ctx):
    """Petal's back piece: a blossom on a leaf green strap with long petals lying down both flanks, pink and cream by
    turns."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.14, 0.14), "leaf_green")                   # the strap
    for sx in (-1, 1):
        for i, y in enumerate((-0.2, 0.0, 0.2)):
            sw = ("spa_bubblegum", "spa_cream")[(i + (sx > 0)) % 2]
            P.ico((sx * (hw + 0.02), y, -0.1), 0.15, sw, scale=(0.38, 0.75, 1.25))
    _blossom(P, (0, 0.0, 0.15), 0.17, "spa_bubblegum")


def bee_feelers(ctx):
    """Bumble (Uncommon): a soot band over its head and two feelers that lean out and forward, a lit butter ball on
    each tip (the object `_Glow`)."""
    P, w = ctx.pen("head"), ctx.hw
    G = ctx.piece("Glow", "head", (0, -0.1, 0.44))
    P.box((0, 0.02, 0.025), (2 * w + 0.05, 0.13, 0.08), "fur_soot")
    for sx in (-1, 1):
        P.bar((sx * 0.14, 0.02, 0.03), (sx * 0.25, -0.12, 0.42), 0.05, 0.05, "fur_soot")
        G.ico((sx * 0.26, -0.13, 0.46), 0.075, NEON_GOLD)


def bee_wings(ctx):
    """Bumble's back piece: two pairs of pearl wings on a soot strap, the front pair bigger and lifted, and a little
    honey pot behind them with lit honey at its brim (the object `_Honey_Glow`)."""
    P = ctx.pen("back")
    G = ctx.piece("Honey_Glow", "back", (0, 0.16, 0.2))
    hw = ctx.back_w / 2
    P.box((0, -0.1, 0.02), (2 * hw + 0.04, 0.13, 0.06), "fur_soot")                    # the strap
    for sx in (-1, 1):
        P.ico((sx * 0.3, -0.12, 0.3), 0.3, "pearl", scale=(1.0, 0.55, 0.16), rot=_ry(-sx * 38))
        P.ico((sx * 0.22, 0.02, 0.2), 0.2, "pearl", scale=(1.0, 0.55, 0.16), rot=_ry(-sx * 22))
    P.cyl((0, 0.17, 0.12), 0.12, 0.2, "fur_golden", segments=10)                        # the pot
    P.cyl((0, 0.17, 0.225), 0.135, 0.04, "fur_acorn", segments=10)                     # its rim
    G.ico((0, 0.17, 0.25), 0.085, NEON_GOLD, scale=(1, 1, 0.6))


def _frond(P, G, root, dv, length, side, k=1.0):
    """A fern frond from `root` along `dv`: a dark spine, six pairs of leaflets that shrink toward the tip, and a lit
    dew drop on its tip in G. `side` is the direction the leaflets spread along."""
    root, dv, side = Vector(root), Vector(dv).normalized(), Vector(side).normalized()
    P.bar(tuple(root), tuple(root + dv * length), 0.04 * k, 0.04 * k, "leaf_dark", up=tuple(side.cross(dv)))
    for i in range(6):
        f = (i + 0.6) / 6.4
        at = root + dv * length * f
        r = (0.105 - 0.055 * f) * k
        wide = (1.0, 0.5, 0.5) if abs(side.x) >= abs(side.y) else (0.5, 1.0, 0.5)
        for s_ in (-1, 1):
            P.ico(tuple(at + side * s_ * r * 0.8 + dv * 0.006 * i), r, ("leaf_green", "eye_green")[i % 2],
                  scale=wide)
    G.ico(tuple(root + dv * (length + 0.02)), 0.05 * k, NEON_MINT)


def fern_crown(ctx):
    """Fern (Rare): three fern fronds standing in a fan on its head from a mossy tuft, a lit dew drop on each tip (the
    object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.04, 0.4))
    P.ico((0, 0.04, 0.05), 0.15, "fur_moss", scale=(1.4, 1.0, 0.5))
    for ang, ln in ((-38, 0.44), (0, 0.56), (38, 0.49)):
        dv = _ry(ang) @ Vector((0, 0.1, 1))
        _frond(P, G, (0.07 * ang / 38, 0.04 + 0.035 * ang / 38, 0.06), dv, ln,
               (1, 0, 0) if ang == 0 else _ry(ang) @ Vector((1, 0, 0)))


def fern_sprays(ctx):
    """Fern's back piece: a moss saddle with two long fronds arching up and out from the shoulders, lit dew on their
    tips (`_Sprays_Glow`), and a lit mint bud on the tail (`_Tail_Bud_Glow`, riding the Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Sprays_Glow", "up", (0, 0.05, 0.3))
    U.box((0, 0.05, 0.05), (0.3, 0.14, 0.14), "fur_moss")
    for sx in (-1, 1):
        dv = Vector((sx * 0.8, 0.25, 0.75))
        _frond(U, G, (sx * 0.1, 0.05, 0.08), dv, 0.8, (0, 1, 0), k=1.25)
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Bud_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.05), th * 0.75, NEON_MINT, scale=(1, 1, 1.35))


def lily_pad(ctx):
    """Finn (Rare): a lily pad lying on its head, tipped a little to one side, with a pink lotus bud standing on it
    that is lit at its tip (the object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0.04, 0, 0.3))
    tilt = _ry(8)
    P.cyl((0, 0.0, 0.045), 0.36, 0.07, "spa_mint", rot=tilt, segments=12)
    P.cyl((0, 0.0, 0.07), 0.27, 0.05, "leaf_green", rot=tilt, segments=12)
    for k in range(5):                                                                  # the bud's outer petals
        a = math.radians(72 * k)
        P.ico((0.04 + 0.075 * math.cos(a), 0.075 * math.sin(a), 0.19), 0.085, "spa_bubblegum", scale=(0.8, 0.8, 1.5))
    G.ico((0.04, 0, 0.27), 0.08, "neon_pink", scale=(0.9, 0.9, 1.5))


def koi_fin(ctx):
    """Finn's back piece: a marmalade and cream fin down its back, tallest in the middle, lit sky pearls along both
    flanks (`_Fin_Glow`), and a fan fin of three blades on the tail's tip (`_Tail_Fin_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Fin_Glow", "back", (0, 0, 0.1))
    n, L = 7, min(ctx.back_len * 0.8, 2 * (BACK_END + 0.26))
    y0 = BACK_END - L
    for k in range(n):
        f = k / (n - 1)
        h = 0.12 + 0.34 * math.sin(math.pi * (0.1 + 0.8 * f)) ** 1.4
        P.box((0, y0 + L * f, h / 2 - 0.02), (0.05, L / (n - 1) + 0.012, h), ("fur_marmalade", "spa_cream")[k % 2])
    for sx in (-1, 1):
        for k in range(3):
            G.ico((sx * (ctx.back_w / 2 - 0.02), y0 + L / 4 + L / 4 * k, -0.04), 0.05, NEON_SKY)
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Fin_Glow", "tail", tuple(tip))
    X = Vector((1.0, 0.0, 0.0))
    for k, sx in enumerate((-1, 0, 1)):
        u = (dv * math.cos(math.radians(30 * abs(sx))) + sx * X * math.sin(math.radians(30))).normalized()
        T.bar(tuple(tip - u * 0.04), tuple(tip + u * (0.34 + 0.06 * (sx == 0))), 0.14, 0.045 + 0.006 * k,
              ("fur_marmalade", "fur_ginger", "fur_marmalade")[k], up=tuple(a_))


def _rose(P, c, r, sw, rot=None):
    """A rose seen from the front: three rings of petals, each smaller and prouder than the last."""
    R = rot or Matrix.Identity(3)
    c = Vector(c)
    for ring, (n, rr, pr) in enumerate(((5, 0.62, 0.5), (4, 0.36, 0.42), (1, 0.0, 0.34))):
        for k in range(n):
            a = math.radians(360 * k / n + 36 * ring)
            P.ico(tuple(c + R @ Vector((r * rr * math.cos(a), r * rr * math.sin(a), 0.03 * ring * r / 0.15))), r * pr,
                  sw if ring != 1 else "fur_strawberry", scale=(1.0, 1.0, 0.55), rot=R)


def thorn_crown(ctx):
    """Thorn (Epic): a crown of bramble round its head with six pearl thorns, a red rose on the front with a lit gold
    heart and a lit berry either side (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, -0.2, 0.1))
    P.box((0, 0, 0.035), (2 * w + 0.07, 2 * d + 0.07, 0.1), "leaf_dark")               # the bramble band
    for x, y, lean in ((-0.36, 0.2, _ry(-24)), (0.36, 0.2, _ry(24)), (-0.4, -0.1, _ry(-30)), (0.4, -0.1, _ry(30)),
                       (-0.14, 0.3, _rx(-22)), (0.14, 0.3, _rx(-22))):
        P.pyramid((x, y, 0.16), 0.13, 0.3, "pearl", rot=lean)
    tip = _rx(70)
    _rose(P, (0, -(d + 0.02), 0.12), 0.17, "bowl_red", rot=tip)
    G.ico(tuple(Vector((0, -(d + 0.02), 0.12)) + tip @ Vector((0, 0, 0.12))), 0.045, NEON_GOLD)
    for sx in (-1, 1):
        G.ico((sx * 0.27, -(d + 0.04), 0.06), 0.06, "bowl_red")


def _blade_wings(ctx, glow, saddle, sws, n=5, spread=(74, 17), length=0.8, width=0.16, lean=-24, lift=0.0):
    """Wings of long blades fanned from the shoulders, as the phoenix cat's: each blade is `sws[0]` at the root,
    `sws[1]` further out and lit `sws[2]` at the tip (in the object `_<glow>`). Returns the lit pen."""
    U = ctx.pen("up")
    G = ctx.piece(glow, "up", (0, 0.05, 0.05))
    Rl = _rx(lean)
    U.box((0, 0.05, 0.05 + lift / 2), (0.28, 0.12, 0.14 + lift), saddle)
    for sx in (-1, 1):
        for k in range(n):
            ang = math.radians(spread[0] - spread[1] * k)
            L = length + 0.16 * math.sin(k / (n - 1) * math.pi) + 0.06 * k
            root = Vector((sx * 0.08, 0.05 + 0.005 * k, 0.06 + lift))
            dv = Rl @ Vector((sx * math.cos(ang), 0, math.sin(ang)))
            U.bar(tuple(root), tuple(root + dv * L * 0.64), width, 0.036, sws[0], up=(0, 1, 0))
            U.bar(tuple(root + dv * L * 0.52), tuple(root + dv * L * 0.93), width * 0.82, 0.042, sws[1], up=(0, 1, 0))
            G.bar(tuple(root + dv * L * 0.87), tuple(root + dv * L * 1.08), width * 0.55, 0.048, sws[2], up=(0, 1, 0))
    return G


def bramble_wings(ctx):
    """Thorn's back piece: two wings of long thorned leaves, dark at the root, leaf green further out and lit berry
    red at the tips (`_Wings_Glow`), and a lit rose bud on the tail (`_Tail_Bud_Glow`, riding the Tail)."""
    _blade_wings(ctx, "Wings_Glow", "leaf_dark", ("leaf_dark", "leaf_green", "bowl_red"), n=5, width=0.17)
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Bud_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.05), th * 0.8, "bowl_red", scale=(1, 1, 1.35))


def _petal_ring(P, c, n, r, size, sw, out, lift=0.0, start=0.0):
    """n petals standing in a ring of radius r about c, each leaning `out` degrees away from the middle."""
    c = Vector(c)
    for k in range(n):
        a = 360 * k / n + start
        Rm = _rz(a) @ _ry(out)
        at = c + _rz(a) @ Vector((r, 0, lift))
        P.ico(tuple(at + Rm @ Vector((0, 0, size * 0.75))), size, sw[k % len(sw)] if isinstance(sw, tuple) else sw,
              scale=(0.42, 0.8, 1.25), rot=Rm)


def lotus_crown(ctx):
    """Lotus (Epic): a lotus open on its head: a ring of eight rose petals leaning out, a ring of five pearl petals
    standing inside it and a lit gold heart (the object `_Glow`), on a lily pad."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.2))
    P.cyl((0, 0, 0.04), 0.34, 0.07, "spa_mint", segments=12)
    _petal_ring(P, (0, 0, 0.05), 8, 0.2, 0.15, ("fur_rose", "spa_bubblegum"), 38)
    _petal_ring(P, (0, 0, 0.07), 5, 0.1, 0.14, "pearl", 16, start=36)
    G.ico((0, 0, 0.17), 0.085, NEON_GOLD, scale=(1, 1, 1.2))


def lotus_wings(ctx):
    """Lotus's back piece: three big lotus petals fanned from each shoulder, rose at the root and pearl outside, each
    with a lit pink tip (`_Wings_Glow`), and a small lit lotus on the tail (`_Tail_Lotus_Glow`, riding the Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.05))
    Rl = _rx(-22)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "fur_rose")
    for sx in (-1, 1):
        for k, (ang, L) in enumerate(((66, 0.74), (40, 0.86), (14, 0.72))):
            a = math.radians(ang)
            dv = Rl @ Vector((sx * math.cos(a), 0, math.sin(a)))
            root = Vector((sx * 0.08, 0.05 + 0.02 * k, 0.07))
            Rm = Rl @ _ry(sx * (90 - ang))
            U.ico(tuple(root + dv * L * 0.5), L * 0.52, ("fur_rose", "pearl", "fur_rose")[k], scale=(0.42, 0.1, 1.0),
                  rot=Rm)
            U.ico(tuple(root + dv * L * 0.52 + Vector((0, -0.03, 0))), L * 0.36, "spa_cream", scale=(0.36, 0.1, 1.0),
                  rot=Rm)
            G.ico(tuple(root + dv * L * 0.93), 0.07, "neon_pink", scale=(0.8, 0.6, 1.3), rot=Rm)
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Lotus_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.05), th * 0.8, "neon_pink", scale=(1, 1, 1.3))


def bloom_wheel(ctx):
    """Bloom (Legendary): a wheel of ten petals in five colours standing behind its ears like a sunflower, on a gold
    stem base, with a lit gold heart (the object `_Glow`) and a small blossom on its brow."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.24, 0.42))
    c = Vector((0, 0.24, 0.42))
    P.box((0, 0.24, 0.04), (0.3, 0.12, 0.1), "leaf_green")
    P.box((0, 0.25, 0.13), (0.07, 0.06, 0.2), "leaf_green")
    sws = ("spa_bubblegum", "pastel_butter", "spa_mint", "pastel_sky", "pastel_lilac")
    for k in range(10):
        a = math.radians(36 * k + 18)
        Rm = _ry(-math.degrees(a) + 90)
        P.ico(tuple(c + Vector((0.27 * math.cos(a), 0.006 * (k % 2), 0.27 * math.sin(a)))), 0.15, sws[k % 5],
              scale=(0.5, 0.3, 1.0), rot=Rm)
    P.cyl(tuple(c), 0.16, 0.1, "fur_golden", rot=_rx(90), segments=10)
    G.cyl(tuple(c + Vector((0, -0.045, 0))), 0.1, 0.05, NEON_GOLD, rot=_rx(90), segments=10)
    _blossom(P, (0, -0.2, 0.06), 0.11, "spa_bubblegum", rot=_rx(50))


def butterfly_wings(ctx):
    """Bloom's back piece: butterfly wings, a big upper lobe and a smaller lower one each side, lilac edged in
    bubblegum with butter eyes, lit spots on every lobe (`_Wings_Glow`), and a lit blossom on the tail
    (`_Tail_Bloom_Glow`, riding the Tail)."""
    U = ctx.pen("up")
    G = ctx.piece("Wings_Glow", "up", (0, 0.05, 0.3))
    Rl = _rx(-20)
    U.box((0, 0.05, 0.05), (0.28, 0.12, 0.14), "spa_mint")
    for sx in (-1, 1):
        for k, (ang, L, r) in enumerate(((52, 0.62, 0.5), (8, 0.42, 0.36))):
            a = math.radians(ang)
            dv = Rl @ Vector((sx * math.cos(a), 0, math.sin(a)))
            at = Vector((sx * 0.08, 0.05 + 0.03 * k, 0.1)) + dv * L
            Rm = Rl @ _ry(sx * (90 - ang))
            U.ico(tuple(at), r, "spa_bubblegum", scale=(0.8, 0.07, 1.0), rot=Rm)
            U.ico(tuple(at + Vector((0, -0.025, 0))), r * 0.78, "pastel_lilac", scale=(0.8, 0.07, 1.0), rot=Rm)
            U.ico(tuple(at + Vector((0, -0.045, 0)) + dv * r * 0.2), r * 0.36, "pastel_butter", scale=(1, 0.1, 1),
                  rot=Rm)
            G.ico(tuple(at + Vector((0, -0.06, 0)) + dv * r * 0.2), r * 0.17, "neon_pink", scale=(1, 0.3, 1))
    tip, dv, th, _a, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Bloom_Glow", "tail", tuple(tip))
    T.ico(tuple(tip + dv * 0.06), th * 0.8, NEON_GOLD)
    for k in range(5):
        a = math.radians(72 * k)
        off = (_a * math.cos(a) + _b * math.sin(a)) * th * 0.95
        T.ico(tuple(tip + dv * 0.05 + off), th * 0.55, "neon_pink", scale=(1, 1, 0.8))


def sun_moon(ctx):
    """Solstice (Legendary): a gold sun standing behind its ears, eight rays round a disc, lit at its heart and on
    every other ray (the object `_Glow`), and a pearl crescent moon lying on its brow."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0.24, 0.44))
    c = Vector((0, 0.24, 0.44))
    P.box((0, 0.24, 0.04), (0.3, 0.12, 0.1), GOLD)
    P.box((0, 0.25, 0.15), (0.08, 0.06, 0.24), GOLD)                         # its post, up into the disc
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        Rm = _ry(-math.degrees(a) + 90)
        (G if k % 2 else P).pyramid(tuple(c + Vector((0.17 * math.cos(a), 0.004 * (k % 2), 0.17 * math.sin(a)))),
                                    0.13, 0.26, NEON_GOLD if k % 2 else "gold_light", rot=Rm)
    P.cyl(tuple(c), 0.2, 0.09, GOLD, rot=_rx(90), segments=12)
    G.cyl(tuple(c + Vector((0, -0.04, 0))), 0.12, 0.05, NEON_GOLD, rot=_rx(90), segments=10)
    _arc(P, (0, -0.2, 0.2), 0.16, 200, 340, 5, (0.09, 0.07, 0.07), "pearl")              # the moon, horns up


def light_wings(ctx):
    """Solstice's back piece: wings of light, each blade gold at the root, violet further out and lit sky at the
    tip (`_Wings_Glow`), and a lit star on the tail's tip (`_Tail_Star_Glow`, riding the Tail)."""
    _blade_wings(ctx, "Wings_Glow", GOLD, ("fur_golden", "aurora_violet", NEON_SKY), n=6, spread=(78, 16),
                 length=0.84, width=0.15)
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Star_Glow", "tail", tuple(tip))
    T.star(tuple(tip + dv * 0.14), 0.2, 0.085, 0.08, STAR, rot=_rx(78))
    T.bar(tuple(tip - dv * 0.04), tuple(tip + dv * 0.1), 0.08, 0.05, NEON_GOLD, up=tuple(a_))


# -------------------------------------------------------------------------------- the Royal Crate's pieces --
def _crown(P, G, c, r, n, h, band, gems, cap=None, arches=False, band_h=0.12):
    """A crown standing at c: a band of radius r, n points of height h round it with a ball on each, a lit gem on the
    band under every other point (in G), a velvet cap inside it and, on a great crown, arches meeting under an orb."""
    c = Vector(c)
    P.ring(tuple(c + Vector((0, 0, band_h / 2))), r, 0.06, band_h, band, segments=12)
    for k in range(n):
        a = math.radians(360 * k / n - 90)
        at = c + Vector((r * math.cos(a), r * math.sin(a), band_h - 0.03))    # the point's foot, sunk in the band
        P.pyramid(tuple(at + Vector((0, 0, h / 2))), 0.12, h, band, rot=_rz(math.degrees(a) + 45))
        P.ico(tuple(at + Vector((0, 0, h - 0.02))), 0.045, "pearl")
        if k % 2 == 0:
            G.ico(tuple(c + Vector(((r + 0.035) * math.cos(a), (r + 0.035) * math.sin(a), band_h / 2))), 0.045,
                  gems[(k // 2) % len(gems)])
    if cap:
        P.ico(tuple(c + Vector((0, 0, band_h * 0.8))), r - 0.04, cap, scale=(1, 1, 0.75))
    if arches:
        top = c + Vector((0, 0, band_h + h + 0.1))
        for k in range(4):
            a = math.radians(90 * k + 45)
            foot = c + Vector(((r - 0.02) * math.cos(a), (r - 0.02) * math.sin(a), band_h + 0.02))
            P.bar(tuple(foot), tuple(top + Vector((0, 0, -0.03 - 0.004 * k))), 0.05, 0.04 + 0.004 * k, band)
        G.ico(tuple(top + Vector((0, 0, 0.03))), 0.07, gems[0])


def _mantle(ctx, sw, trim="coat_cotton", spots="fur_soot", collar=True):
    """A short cape over the back: a slab across the shoulders, a flap down each flank with a fur trim along its
    hem, and a fur collar at the front. Returns the back pen."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    L = min(ctx.back_len * 0.62, BACK_END + 0.42)
    y = BACK_END - L / 2
    P.box((0, y, 0.045), (2 * hw + 0.06, L, 0.14), sw)
    for sx in (-1, 1):
        P.box((sx * (hw + 0.07), y, -0.107), (0.07, L - 0.03, 0.3), sw)
        P.box((sx * (hw + 0.085), y, -0.27), (0.11, L + 0.01, 0.1), trim)
        for k in range(3):
            P.box((sx * (hw + 0.145), y - L / 3 + k * L / 3, -0.27), (0.02, 0.05, 0.05), spots)
    if collar:
        P.box((0, y - L / 2 + 0.02, 0.085), (2 * hw + 0.2, 0.14, 0.2), trim)
    return P, y, L


def page_cap(ctx):
    """Page (Uncommon): a soft berry cap worn to one side with a cream band and a long mint feather swept back, a
    small lit gem pinning the feather (the object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (-0.3, -0.12, 0.12))
    c = Vector((-0.1, -0.04, 0.05))
    P.cyl(tuple(c), 0.3, 0.08, "spa_cream", segments=10)
    P.sphere(tuple(c + Vector((-0.03, 0, 0.07))), 0.34, "royal_berry", scale=(1, 1, 0.45), rot=_ry(10), segments=10,
             rings=5)
    P.bar(tuple(c + Vector((-0.24, -0.1, 0.1))), tuple(c + Vector((-0.1, 0.42, 0.42))), 0.12, 0.04, "spa_mint")
    P.bar(tuple(c + Vector((-0.23, -0.07, 0.12))), tuple(c + Vector((-0.085, 0.36, 0.415))), 0.035, 0.055, "eye_green")
    G.ico(tuple(c + Vector((-0.25, -0.12, 0.1))), 0.05, NEON_GOLD)


def scroll_pack(ctx):
    """Page's back piece: a rolled scroll across its back on a berry strap, cream with gold ends and a red ribbon
    round its middle."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.13, 0.14), "royal_berry")
    P.cyl((0, 0.0, 0.2), 0.1, 2 * hw + 0.24, "spa_cream", rot=_ry(90), segments=10)
    for sx in (-1, 1):
        P.cyl((sx * (hw + 0.13), 0.0, 0.2), 0.12, 0.05, GOLD, rot=_ry(90), segments=10)
    P.cyl((0, 0.0, 0.2), 0.112, 0.1, "bowl_red", rot=_ry(90), segments=10)


def duchess_tiara(ctx):
    """Duchess (Uncommon): a small silver tiara across her brow with three lit gems, violet between two pink (the
    object `_Glow`)."""
    props.gem_tiara(ctx, band="fur_silver", gems=("eye_violet", "neon_pink", "neon_pink"))


def satin_bow(ctx):
    """Duchess's back piece: a big pink satin bow on a pearl sash, its two loops standing and its tails down her
    flanks."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.14, 0.14), "pearl")
    for sx in (-1, 1):
        P.ico((sx * 0.22, 0.0, 0.26), 0.2, "spa_bubblegum", scale=(1.0, 0.5, 0.75), rot=_ry(-sx * 24))
        P.box((sx * (hw + 0.03), 0.03 * sx, -0.08), (0.05, 0.13, 0.26), "spa_bubblegum")
    P.box((0, 0.0, 0.22), (0.14, 0.16, 0.16), "fur_bubblegum")


def knight_helm(ctx):
    """Knight (Rare): a silver helm over its crown: a cap with a brow guard, a ridge from front to back, a berry
    plume standing off the ridge and a lit sky slit across the guard (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, -d, 0.02))
    P.box((0, 0.02, 0.06), (2 * w + 0.07, 2 * d + 0.05, 0.16), "fur_mist")              # the cap
    P.box((0, -(d + 0.03), 0.0), (2 * w + 0.09, 0.07, 0.2), "fur_silver")              # the brow guard
    G.box((0, -(d + 0.055), 0.0), (2 * w - 0.14, 0.04, 0.05), NEON_SKY)                 # its lit slit
    P.box((0, 0.02, 0.17), (0.09, 2 * d + 0.1, 0.1), "fur_silver")                     # the ridge
    for k in range(4):                                                                  # the plume
        P.ico((0, -0.1 + 0.14 * k, 0.33 + 0.07 * math.sin(k / 3 * math.pi)), 0.13, ("royal_berry", "bowl_red")[k % 2],
              scale=(0.6, 1.0, 1.25))


def knight_shield(ctx):
    """Knight's back piece: a shield strapped flat on its back, berry with a silver rim, a pearl cross and a lit sky
    gem at its heart (`_Shield_Glow`), and a berry pennant on the tail (`_Tail_Flag_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Shield_Glow", "back", (0, 0, 0.2))
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.13, 0.14), "fur_slate")
    P.box((0, -0.02, 0.15), (0.5, 0.52, 0.07), "fur_silver")
    P.box((0, -0.02, 0.175), (0.4, 0.42, 0.06), "royal_berry")
    P.box((0, -0.02, 0.2), (0.08, 0.36, 0.05), "pearl")
    P.box((0, -0.06, 0.204), (0.3, 0.08, 0.05), "pearl")
    G.ico((0, -0.06, 0.24), 0.055, NEON_SKY)
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Flag_Glow", "tail", tuple(tip))
    T.bar(tuple(tip - dv * 0.04), tuple(tip + dv * 0.3), 0.16, 0.05, "bowl_red", up=tuple(a_))
    T.ico(tuple(tip + dv * 0.33), 0.06, NEON_GOLD)


def jester_hat(ctx):
    """Jester (Rare): a fool's hat with three soft horns, mint, butter and mint, flopping out and forward from a
    lilac band, a lit gold bell on every tip (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.4))
    P.box((0, 0.0, 0.04), (2 * w + 0.07, 2 * d + 0.07, 0.11), "pastel_lilac")
    for x, sw, lean, ln in ((-0.26, "spa_mint", _ry(-48), 0.5), (0.0, "pastel_butter", _rx(30), 0.46),
                            (0.26, "spa_mint", _ry(48), 0.5)):
        base = Vector((x, 0.02, 0.08))
        dv = lean @ Vector((0, 0, 1))
        P.cyl(tuple(base + dv * ln / 2), 0.15, ln, sw, r2=0.05, rot=lean, segments=8)
        G.ico(tuple(base + dv * (ln + 0.04)), 0.075, NEON_GOLD)


def jester_ruff(ctx):
    """Jester's back piece: a ruff of long points down both flanks, pink and butter by turns, each ending in a lit
    gold bell (`_Ruff_Glow`), and a lit bell on the tail (`_Tail_Bell_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Ruff_Glow", "back", (0, 0, 0.0))
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.05, 0.44, 0.14), "pastel_lilac")
    for sx in (-1, 1):
        for k, y in enumerate((-0.15, 0.0, 0.15)):
            sw = ("spa_bubblegum", "pastel_butter")[(k + (sx > 0)) % 2]
            P.pyramid((sx * (hw + 0.035), y, -0.14 + 0.012 * k), 0.15, 0.34, sw, rot=_ry(180) @ _rz(45))
            G.ico((sx * (hw + 0.035), y, -0.3 + 0.012 * k), 0.05, NEON_GOLD)
    props._tail_gem(ctx, "Tail_Bell_Glow", NEON_GOLD, r=0.7)


def prince_crown(ctx):
    """Prince (Epic): a gold crown of six points with lit sky gems on its band (the object `_Glow`) over a blue
    velvet cap."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.1))
    _crown(P, G, (0, 0.02, 0.0), 0.27, 6, 0.2, GOLD, (NEON_SKY,), cap="galaxy_blue")


def prince_cape(ctx):
    """Prince's back piece: a short berry cape with an ermine hem and collar, clasped with a lit sky gem
    (`_Cape_Glow`), and a lit sky gem on the tail (`_Tail_Gem_Glow`, riding the Tail)."""
    P, y, L = _mantle(ctx, "royal_berry")
    G = ctx.piece("Cape_Glow", "back", (0, y - L / 2, 0.2))
    G.ico((0, y - L / 2 - 0.03, 0.2), 0.06, NEON_SKY)
    props._tail_gem(ctx, "Tail_Gem_Glow", NEON_SKY, r=0.75)


def princess_tiara(ctx):
    """Princess (Epic): a tall pearl tiara, five points rising to the middle, a pink ball on each and a lit pink
    heart in the middle point (the object `_Glow`)."""
    P = ctx.pen("head")
    y = -0.25
    G = ctx.piece("Glow", "head", (0, y, 0.2))
    P.box((0, y, 0.03), (0.72, 0.09, 0.09), "pearl")
    for k, (x, h) in enumerate(((-0.28, 0.16), (-0.15, 0.26), (0.0, 0.4), (0.15, 0.26), (0.28, 0.16))):
        P.pyramid((x, y + 0.004 * k, 0.04 + 0.007 * k + h / 2), 0.15, h, "pearl", rot=_rz(45))
        P.ico((x, y + 0.004 * k, 0.04 + h - 0.02), 0.045, "spa_bubblegum")
    _heart(G, (0, y - 0.075, 0.19), 0.09, "neon_pink")


def gown_bow(ctx):
    """Princess's back piece: a great pink bow on a pearl sash with two long ribbons down each flank and a lit pink
    heart on its knot (`_Bow_Glow`), and a lit pink gem on the tail (`_Tail_Gem_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Bow_Glow", "back", (0, 0, 0.3))
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.16, 0.14), "pearl")
    for sx in (-1, 1):
        P.ico((sx * 0.3, 0.0, 0.32), 0.28, "spa_bubblegum", scale=(1.0, 0.45, 0.72), rot=_ry(-sx * 28))
        P.ico((sx * 0.3, -0.02, 0.32), 0.17, "fur_rose", scale=(1.0, 0.5, 0.7), rot=_ry(-sx * 28))
        for k, y in enumerate((-0.07, 0.09)):
            P.box((sx * (hw + 0.03 + 0.012 * k), y, -0.12), (0.05, 0.11, 0.34 + 0.08 * k), ("spa_bubblegum", "fur_rose")[k])
    P.box((0, 0.0, 0.25), (0.16, 0.18, 0.18), "fur_bubblegum")
    _heart(G, (0, -0.11, 0.26), 0.07, "neon_pink")
    props._tail_gem(ctx, "Tail_Gem_Glow", "neon_pink", r=0.75)


def king_crown(ctx):
    """King (Legendary): a great gold crown: eight points on a wide band with lit red and sky gems, a berry velvet
    cap, and four arches meeting under a lit orb (the object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.3))
    _crown(P, G, (0, 0.02, 0.0), 0.31, 8, 0.18, GOLD, ("bowl_red", NEON_SKY), cap="royal_berry", arches=True,
           band_h=0.14)


def king_mantle(ctx):
    """King's back piece: an ermine mantle, berry with a spotted white hem and collar, gold wings rising from its
    shoulders with lit tips (`_Wings_Glow`), and a lit gold orb on the tail (`_Tail_Orb_Glow`, riding the Tail)."""
    _mantle(ctx, "royal_berry", collar=False)
    _blade_wings(ctx, "Wings_Glow", "coat_cotton", (GOLD, "gold_light", NEON_GOLD), n=5, spread=(72, 15),
                 length=0.76, width=0.17)
    props._tail_gem(ctx, "Tail_Orb_Glow", NEON_GOLD, r=0.85)


def queen_crown(ctx):
    """Queen (Legendary): a tall pearl crown of eight slender points with lit violet and pink gems on its band, a
    lilac velvet cap and four arches under a lit violet orb (the object `_Glow`)."""
    P = ctx.pen("head")
    G = ctx.piece("Glow", "head", (0, 0, 0.3))
    _crown(P, G, (0, 0.02, 0.0), 0.27, 8, 0.28, "pearl", ("eye_violet", "neon_pink"), cap="velvet_lilac",
           arches=True)


def queen_mantle(ctx):
    """Queen's back piece: an ermine mantle in velvet lilac, wings of white feathers from her shoulders, lilac
    further out and lit violet at the tips (`_Wings_Glow`), and a lit pink heart on the tail (`_Tail_Heart_Glow`,
    riding the Tail)."""
    _mantle(ctx, "velvet_lilac", collar=False)
    _blade_wings(ctx, "Wings_Glow", "coat_cotton", ("coat_cotton", "pastel_lilac", "eye_violet"), n=6,
                 spread=(74, 16), length=0.8, width=0.19, lift=0.03)
    props._tail_gem(ctx, "Tail_Heart_Glow", "neon_pink", r=0.8)


# ------------------------------------------------------------------------------------- the CatPass pet --
def _pompom(P, G, c, r, sws, glow):
    """A pompom at c: a cluster of round tufts in turns of `sws` with a lit middle in G."""
    c = Vector(c)
    for k in range(8):
        a = math.radians(45 * k)
        P.ico(tuple(c + Vector((r * 0.6 * math.cos(a), r * 0.6 * math.sin(a), r * 0.15 * (k % 2)))), r * 0.55,
              sws[k % len(sws)])
    for k in range(4):
        a = math.radians(90 * k + 45)
        P.ico(tuple(c + Vector((r * 0.3 * math.cos(a), r * 0.3 * math.sin(a), r * 0.55))), r * 0.5, sws[(k + 1) % len(sws)])
    G.ico(tuple(c + Vector((0, 0, r * 0.95))), r * 0.32, glow)


def pompom_top(ctx):
    """Pompom (Epic, the CatPass pet): a big pompom of bubblegum, sky and cotton tufts on a butter band, lit pink at
    its heart (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.3))
    P.box((0, 0.02, 0.035), (2 * w + 0.06, 0.18, 0.1), "pastel_butter")
    _pompom(P, G, (0, 0.02, 0.15), 0.3, ("spa_bubblegum", "pastel_sky", "coat_cotton"), "neon_pink")


def pompom_bow(ctx):
    """Pompom's back piece: a butter ribbon bow on a sash with a small pompom at the end of each tail
    (`_Bow_Glow` lights their middles), and a pompom on the tail (`_Tail_Pom_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Bow_Glow", "back", (0, 0, 0.2))
    hw = ctx.back_w / 2
    P.box((0, 0.0, 0.05), (2 * hw + 0.04, 0.15, 0.14), "pastel_butter")
    for sx in (-1, 1):
        P.ico((sx * 0.22, 0.0, 0.25), 0.19, "pastel_butter", scale=(1.0, 0.5, 0.72), rot=_ry(-sx * 24))
        P.box((sx * (hw + 0.03), 0.0, -0.06), (0.05, 0.1, 0.24), "pastel_butter")
        P.ico((sx * (hw + 0.06), 0.0, -0.22), 0.09, ("spa_bubblegum", "pastel_sky")[sx > 0])
        G.ico((sx * (hw + 0.115), 0.0, -0.22), 0.04, "neon_pink")
    P.box((0, 0.0, 0.22), (0.14, 0.17, 0.16), "fur_golden")
    tip, dv, th, a_, b_ = _tail_axes(ctx)
    T = ctx.piece("Tail_Pom_Glow", "tail", tuple(tip))
    c = tip + dv * 0.08
    for k in range(6):
        a = math.radians(60 * k)
        T.ico(tuple(c + (a_ * math.cos(a) + b_ * math.sin(a)) * th * 0.75), th * 0.75,
              ("spa_bubblegum", "pastel_sky", "coat_cotton")[k % 3])
    T.ico(tuple(c + dv * 0.02), th * 0.6, "neon_pink")


def moon_crown(ctx):
    """Snooze (Epic, the Cat Pass pet of season 2): a big gold crescent moon lying back between its ears, resting on
    a bank of white cloud, a small lit star at each end of the cloud (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.3))
    c, r, n = Vector((0.0, 0.03, 0.33)), 0.31, 9
    a0, step = math.radians(62 + 40), math.radians(236 / n)              # the horns open up and to its left
    for k in range(n):
        t = a0 + step * (k + 0.5)
        wide = 0.19 * (0.2 + 0.8 * math.sin(math.pi * (k + 0.5) / n))
        mid = r - wide / 2
        P.box(tuple(c + Vector((mid * math.cos(t), 0.0, mid * math.sin(t)))), (wide, 0.13 + 0.004 * (k % 3), step * r * 1.12),
              palette.GOLD_PLAIN, rot=_ry(-math.degrees(t)))
    for sx in (-1, 1):
        G.star((sx * 0.25, -0.15, 0.09), 0.1, 0.046, 0.06, palette.GOLD_PLAIN, rot=_rz(sx * 8) @ _rx(90))
    for x, y, rr in ((-0.2, -0.02, 0.13), (0.0, -0.06, 0.15), (0.2, -0.02, 0.13)):                 # the cloud
        P.ico((x, y, 0.05), rr, "offwhite", scale=(1.1, 1.0, 0.8))


def cloud_wings(ctx):
    """Snooze's back piece: a bank of cloud over the shoulders and a wing of four round puffs out of each side, big
    to small, up and out, rose at the foot, a lit star on each wing (`_Wings_Glow`) and one on the tail
    (`_Tail_Star_Glow`, riding the Tail)."""
    P = ctx.pen("back")
    G = ctx.piece("Wings_Glow", "back", (0, -0.05, 0.2))
    y = -0.05
    P.box((0, y, 0.04), (0.6, 0.26, 0.14), "offwhite")
    for sx in (-1, 1):
        for k, (x, z, r, sw) in enumerate(((0.3, 0.14, 0.22, "offwhite"), (0.52, 0.3, 0.26, "offwhite"),
                                           (0.74, 0.42, 0.22, "offwhite"), (0.87, 0.54, 0.17, "offwhite"),
                                           (0.58, 0.12, 0.17, "fur_rose"), (0.79, 0.25, 0.15, "fur_rose"))):
            P.sphere((sx * x, y + 0.012 * k, z), r, sw, scale=(1.0, 0.62, 0.92), segments=8, rings=4)
        G.star((sx * 0.56, y - 0.155, 0.31), 0.12, 0.055, 0.06, palette.GOLD_PLAIN, rot=_rz(sx * 6) @ _rx(90))
    tip, dv, th, a_, _b = _tail_axes(ctx)
    T = ctx.piece("Tail_Star_Glow", "tail", tuple(tip))
    T.star(tuple(tip + dv * 0.14), 0.19, 0.085, 0.08, palette.GOLD_PLAIN, rot=_rx(78))
    T.bar(tuple(tip - dv * 0.04), tuple(tip + dv * 0.1), 0.08, 0.05, palette.GOLD_PLAIN, up=tuple(a_))


def jingle_hat(ctx):
    """Jingle (Winter Bells): a red knit bobble hat with a white cuff and a white bobble, a holly sprig on the cuff
    with two lit berries (`_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, 0, 0.1))
    P.box((0, 0.0, 0.04), (2 * w + 0.07, 2 * d + 0.07, 0.12), "offwhite")
    P.sphere((0, 0.01, 0.1), w * 0.98, "shirt_red", scale=(1.0, d / w, 0.62), segments=10, rings=6)
    P.sphere((0, 0.01, 0.1 + 0.62 * w * 0.98 + 0.04), 0.12, "offwhite", segments=8, rings=5)
    hx, hy = w * 0.55, -d - 0.05
    for sx in (1, -1):
        P.sphere((hx + sx * 0.08, hy, 0.07), 0.08, "leaf_dark", scale=(1.3, 0.45, 0.6), rot=_rz(sx * 20),
                 segments=6, rings=4)
    for k, dx in enumerate((-0.03, 0.04)):
        G.ico((hx + dx, hy - 0.03, 0.11 + 0.02 * k), 0.04, "neon_pink")


def jingle_jumper(ctx):
    """Jingle's back piece: a red knit jumper (the mantle's shape) with two white stripes across the back, a white
    fur collar and green knit dots, and a gold bell under the chin (`_Bell`)."""
    P, y, L = _mantle(ctx, "shirt_red", trim="offwhite", spots="fur_emerald")
    hw = ctx.back_w / 2
    for k, dy in enumerate((-0.12, 0.12)):
        P.box((0, y + dy, 0.12 + 0.004 * k), (2 * hw + 0.04, 0.08, 0.02), "offwhite")
    B = ctx.piece("Bell", "back", (0, y - L / 2 - 0.04, 0.0))
    B.sphere((0, y - L / 2 - 0.06, -0.08), 0.09, GOLD, scale=(1.0, 1.0, 0.9), segments=8, rings=5)


# The Snow Crate's pieces (#2672). Knit is drawn as stripes and dots of a second colour, snow and ice as white and
# sky blocks; every lit part is a small gem in a deep colour (NEON_SKY, a red berry or gold).
KNIT_RED, SNOW, ICE = "shirt_red", "offwhite", "pastel_sky"


def _flake(P, c, r, sw, rot=None, t=0.03, w=None):
    """A six armed snowflake lying in its own XY plane at c (`rot` stands it up): three bars through the middle and
    a small V near each arm's end. Each bar a hair thicker than the last, so no two share a face."""
    R = rot or Matrix.Identity(3)
    c, w = Vector(c), w or r * 0.22
    for k in range(3):
        P.box(tuple(c), (2 * r, w, t + 0.004 * k), sw, rot=R @ _rz(60 * k))
    for k in range(6):
        a = math.radians(60 * k)
        at = c + R @ Vector((r * 0.62 * math.cos(a), r * 0.62 * math.sin(a), 0.0))
        for s in (-1, 1):
            b = a + s * math.radians(50)
            P.box(tuple(at + R @ Vector((r * 0.14 * math.cos(b), r * 0.14 * math.sin(b), 0.0))),
                  (r * 0.34, w * 0.8, t + 0.012 + 0.003 * (s > 0)), sw, rot=R @ _rz(math.degrees(b)))


def flurry_clip(ctx):
    """Flurry (Common): a little sky snowflake clip on its head's top corner at its left, tipped like the cats' bows,
    a lit sky gem at its heart (the object `_Glow`)."""
    P, w = ctx.pen("head"), ctx.hw
    c = Vector((w * 0.5, -0.02, 0.1))
    tip = _ry(-28) @ _rx(70)
    G = ctx.piece("Glow", "head", tuple(c))
    P.ico((w * 0.5, 0.02, 0.02), 0.09, ICE, scale=(1.2, 1.0, 0.6))                      # its clip in the fur
    _flake(P, c, 0.2, ICE, rot=tip, t=0.05)
    G.ico(tuple(c + tip @ Vector((0, 0, 0.04))), 0.065, NEON_SKY)


def flurry_coat(ctx):
    """Flurry's knit coat: a sky coat over the back with a white knit trim and collar, white knit dots, and a big
    white snowflake on its back."""
    P, y, L = _mantle(ctx, ICE, trim=SNOW, spots=SNOW)
    _flake(P, (0, y + 0.02, 0.13), 0.24, SNOW, t=0.03)


def mitten_cap(ctx):
    """Mitten (Common): a red knit cap to match its mittens, worn tipped, with a white knit cuff, two white stripes
    across its back and a lit red berry button on the cuff (the object `_Glow`). No thumb: the image gate fails any
    thumb or finger shape."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, -d * 0.5, 0.1))
    tilt = _ry(-8)
    P.sphere((0.04, 0.06, 0.07), w * 0.78, KNIT_RED, scale=(1.0, 0.95, 0.5), rot=tilt, segments=10, rings=6)
    for k, dy in enumerate((-0.04, 0.16)):
        P.box((0.04, 0.06 + dy, 0.24 + 0.01 * k), (w * 1.1, 0.06, 0.04), SNOW, rot=tilt)  # knit stripes
    P.box((0, -d * 0.55, 0.05), (2 * w * 0.86, 0.16, 0.16), SNOW)                         # the cuff
    G.ico((-w * 0.3, -d * 0.55 - 0.09, 0.08), 0.055, "bowl_red")


def pom_muffs(ctx):
    """Pom (Uncommon): fluffy pink earmuffs: a rose band over the crown and a round pink muff hugging the root of
    each ear, a lit heart on the band's middle (the object `_Glow`)."""
    P, w, ex = ctx.pen("head"), ctx.hw, ctx.ear_x
    G = ctx.piece("Glow", "head", (0, 0.0, 0.12))
    _arc(P, (0, 0.04, -0.1), ex + 0.02, 12, 168, 7, (0.06, 0.12, 0.1), "fur_rose")       # the band
    for sx in (-1, 1):
        P.ico((sx * (ex + 0.04), 0.0, 0.06), 0.2, "apron_pink", scale=(1.0, 0.95, 0.9))
        for k in range(5):                                                               # its fluff
            a = math.radians(72 * k + 20)
            P.ico((sx * (ex + 0.04) + 0.16 * math.cos(a), 0.16 * math.sin(a) * 0.9, 0.06 + 0.04 * (k % 2)), 0.09,
                  ("spa_bubblegum", "apron_pink")[k % 2])
    G.ico((0, 0.04, ex + 0.02 - 0.1 + 0.07), 0.06, "neon_pink")


def pom_capelet(ctx):
    """Pom's back piece: a pink knit capelet with a cream trim and dots, and two pompom ties at the collar, their
    middles lit (`_Ties_Glow`)."""
    P, y, L = _mantle(ctx, "apron_pink", trim="spa_cream", spots="spa_bubblegum")
    G = ctx.piece("Ties_Glow", "back", (0, y - L / 2, 0.1))
    for sx in (-1, 1):
        c = Vector((sx * 0.14, y - L / 2 - 0.08, 0.12))
        P.box(tuple(c + Vector((-sx * 0.06, 0.03, 0.03))), (0.05, 0.12, 0.05), "spa_cream")
        P.ico(tuple(c), 0.1, "spa_cream")
        G.ico(tuple(c + Vector((0, -0.08, 0.0))), 0.04, "neon_pink")


def _stripes_bar(P, a, b, w, t, sws, n, up=(0, 0, 1)):
    """A knit bar from a to b in n bands of alternating colours, each band a hair thicker than the last."""
    a, b = Vector(a), Vector(b)
    for k in range(n):
        P.bar(tuple(a + (b - a) * (k / n)), tuple(a + (b - a) * ((k + 1) / n)), w + 0.012 * (k % 2), t + 0.006 * (k % 2),
              sws[k % len(sws)], up=up)


def tassel_band(ctx):
    """Tassel (Uncommon): a mint knit band across its crown with cream stripes, a tassel at its left side and a lit
    bead where the tassel ties on (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (w * 0.7, 0, 0.1))
    _stripes_bar(P, (-w - 0.04, 0.0, 0.04), (w + 0.04, 0.0, 0.04), 0.2, 0.1, ("spa_mint", "spa_cream"), 7,
                 up=(0, 1, 0))
    P.ico((w * 0.72, -0.02, 0.12), 0.08, "spa_mint")
    for k in range(5):                                                                   # the tassel
        P.box((w * 0.72 + 0.04 * (k - 2), -0.02 - 0.01 * (k % 2), 0.2 + 0.03 * (k % 2)), (0.035, 0.035, 0.18),
              ("spa_cream", "spa_mint")[k % 2], rot=_ry(-20 + 10 * k))
    G.ico((w * 0.72, -0.1, 0.12), 0.05, NEON_MINT)


def tassel_scarf(ctx):
    """Tassel's back piece: a long mint and cream striped scarf wound round the neck, its two ends hanging down the
    left flank to the paws, a fringe of tassels on each end with a lit bead (`_Scarf_Glow`)."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    yf = BACK_END - ctx.back_len * 0.62
    G = ctx.piece("Scarf_Glow", "back", (hw, yf, -0.3))
    sws = ("spa_mint", "spa_cream")
    # the loop round the neck: over the shoulders and round each flank
    _stripes_bar(P, (-hw - 0.08, yf, 0.06), (hw + 0.08, yf, 0.06), 0.24, 0.14, sws, 5)
    for sx in (-1, 1):
        P.box((sx * (hw + 0.075), yf, -0.12), (0.1, 0.2, 0.3), sws[0])
    # the two ends hanging down the left flank, one longer than the other
    for k, (dy, drop) in enumerate(((0.06, 0.62), (0.26, 0.48))):
        top, bot = (hw + 0.13 + 0.03 * k, yf + dy, 0.02), (hw + 0.16 + 0.03 * k, yf + dy + 0.12, -drop)
        _stripes_bar(P, top, bot, 0.2, 0.06, sws[::(1 - 2 * k)], 5, up=(1, 0, 0))
        for f in range(4):                                                             # the fringe
            P.box((bot[0], bot[1] - 0.075 + 0.05 * f, bot[2] - 0.05), (0.04 + 0.006 * (f % 2), 0.035, 0.14),
                  sws[f % 2])
        G.ico((bot[0] + 0.045, bot[1], bot[2] + 0.01), 0.04, NEON_MINT)


def _crystal(P, c, r, h, sw, rot=None):
    """An ice crystal: a six sided point standing up from c (`rot` leans it)."""
    R = rot or Matrix.Identity(3)
    P.cyl(tuple(Vector(c) + R @ Vector((0, 0, h / 2))), r, h, sw, rot=R, r2=0.0, segments=6)


def frost_tips(ctx):
    """Frost (Rare): frost on its big ears: a cluster of three ice crystals at each ear's tip, and a lit sky gem on
    its brow in a ring of frost (the object `_Glow`)."""
    P, w, d, ex = ctx.pen("head"), ctx.hw, ctx.hd, ctx.ear_x
    G = ctx.piece("Glow", "head", (0, -d, 0.0))
    tz = (ctx.h["ear"][1] - 0.03) / (ctx.h["s"][0] / 0.92)                              # the ears' tips
    for sx in (-1, 1):
        base = Vector((sx * (ex + 0.07), 0.0, tz))
        for k, (lean, h, sw) in enumerate(((-sx * 18, 0.22, SNOW), (sx * 6, 0.3, ICE), (sx * 28, 0.18, "tile_sky"))):
            _crystal(P, tuple(base + Vector((0.035 * (k - 1), 0.02 * (k % 2), -0.06))), 0.05, h, sw,
                     rot=_ry(lean) @ _rx(-8 + 8 * k))
    for k in range(6):                                                                   # the frost ring on the brow
        a = math.radians(60 * k)
        P.ico((0.07 * math.cos(a), -d - 0.01, -0.12 + 0.07 * math.sin(a)), 0.035, SNOW)
    G.ico((0, -d - 0.04, -0.12), 0.05, NEON_SKY)


def frost_ruff(ctx):
    """Frost's back piece: a snow white ruff of frost points over the shoulders with a lit sky gem at the throat
    (`_Ruff_Glow`), and frost crystals on the tip of its brush tail with a lit gem (`_Tail_Ice_Glow`, the Tail)."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    yf = BACK_END - ctx.back_len * 0.62
    G = ctx.piece("Ruff_Glow", "back", (0, yf - 0.1, 0.0))
    for k in range(9):
        a = math.radians(-20 + 220 * k / 8 + 0.0)
        x, z = math.cos(a) * (hw + 0.06), math.sin(a) * 0.16
        P.ico((x, yf + 0.04 * (k % 2), 0.02 + z), 0.11, (SNOW, "tile_sky")[k % 2], scale=(0.8, 1.4, 0.8),
              rot=_rx(-25))
    G.ico((0, yf - 0.16, -0.12), 0.05, NEON_SKY)
    tip, dv, th, a_, b_ = _tail_axes(ctx)
    T = ctx.piece("Tail_Ice_Glow", "tail", tuple(tip))
    for k in range(5):
        a = math.radians(72 * k)
        side = (a_ * math.cos(a) + b_ * math.sin(a))
        d = (dv * 0.6 + side * 0.8).normalized()
        z = Vector((0, 0, 1))
        R = z.rotation_difference(d).to_matrix()
        _crystal(T, tuple(tip - dv * 0.02 + side * th * 0.4), 0.045, 0.16 + 0.03 * (k % 2),
                 (SNOW, ICE)[k % 2], rot=R)
    T.ico(tuple(tip + dv * 0.06), 0.05, NEON_SKY)


def sleet_hat(ctx):
    """Sleet (Rare): a tiny sky knit bobble hat tipped to its left between its tufted ears, a white cuff and a white
    bobble, a lit sky snowflake on the cuff (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    tilt = _ry(-14)
    G = ctx.piece("Glow", "head", (0.04, -0.2, 0.08))
    P.cyl((0.05, 0.0, 0.05), 0.26, 0.1, SNOW, rot=tilt, segments=10)                    # the cuff
    P.sphere((0.07, 0.0, 0.1), 0.24, "spa_sky", scale=(1.0, 1.0, 0.95), rot=tilt, segments=10, rings=6)
    for k in range(3):                                                                    # knit rows
        P.ring((0.07 - 0.012 * k, 0.0, 0.16 + 0.07 * k), 0.23 - 0.05 * k, 0.03, 0.03, "bow_sky", rot=tilt, segments=10)
    P.sphere((0.15, 0.0, 0.4), 0.1, SNOW, segments=8, rings=5)                           # the bobble
    _flake(G, (0.04, -0.26, 0.05), 0.07, NEON_SKY, rot=tilt @ _rx(90), t=0.025)


def _feather(P, a, b, w, sw, up=(0, 0, 1), t=0.05):
    P.bar(a, b, w, t, sw, up=up)


def sleet_wings(ctx):
    """Sleet's back piece: two owl wings folded along its flanks, rows of slate, grey and cream feathers with lit
    sky tips (`_Wings_Glow`), and a fan of tail feathers on its tail with a lit gem (`_Tail_Fan_Glow`)."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    L = ctx.back_len
    G = ctx.piece("Wings_Glow", "back", (0, 0, 0))
    y0 = BACK_END - L * 0.7
    for sx in (-1, 1):
        x = sx * (hw + 0.04)
        P.box((sx * (hw - 0.02), y0 + L * 0.3, 0.02), (0.16, L * 0.6, 0.12), "fur_slate")   # the shoulder
        for k, (sw, dz, ln) in enumerate((("fur_slate", -0.02, 0.62), ("fur_blue", -0.12, 0.56), ("spa_cream", -0.22, 0.46))):
            for f in range(3):
                fy = y0 + 0.06 + 0.13 * f + 0.04 * k
                ox = sx * (0.02 * k + 0.006 * f)
                _feather(P, (x + ox, fy, dz + 0.04), (x + ox + sx * 0.03, fy + ln * 0.55, dz - 0.14),
                         0.13, sw, up=(sx, 0, 0), t=0.05 + 0.004 * k)
        G.ico((x + sx * 0.06, y0 + 0.06 + 0.26 + 0.08 + 0.46 * 0.55, -0.38), 0.04, NEON_SKY)
    tip, dv, th, a_, b_ = _tail_axes(ctx)
    T = ctx.piece("Tail_Fan_Glow", "tail", tuple(tip))
    for k in range(5):
        ang = math.radians(-40 + 20 * k)
        d = (dv * math.cos(ang) + a_ * math.sin(ang)).normalized()
        off = b_ * (0.008 * (k - 2))
        T.bar(tuple(tip - dv * 0.04 + off), tuple(tip + d * 0.26 + off), 0.09, 0.04 + 0.006 * (k % 2),
              ("fur_slate", "spa_cream")[k % 2], up=tuple(b_))
    T.ico(tuple(tip + dv * 0.02), 0.05, NEON_SKY)


def icicle_crown(ctx):
    """Icicle (Epic): a crown of icicles: a pearl band round the crown and a ring of ice points standing up from it,
    tallest at the front, with a lit sky gem at the front's foot (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    G = ctx.piece("Glow", "head", (0, -d * 0.7, 0.1))
    r = min(w, d) * 0.82
    P.cyl((0, 0.0, 0.05), r, 0.12, "pearl", segments=12)
    for k in range(9):
        a = math.radians(-90 + 40 * k)
        front = (1 + math.cos(math.radians(40 * k))) / 2                                   # 1 at the front
        h = 0.2 + 0.24 * front
        _crystal(P, (r * 0.9 * math.cos(a), r * 0.9 * math.sin(a), 0.08), 0.06 + 0.015 * front, h,
                 (SNOW, ICE, "tile_sky")[k % 3], rot=_rx(-10 * math.sin(a)) @ _ry(10 * math.cos(a)))
    G.ico((0, -r * 0.95 - 0.04, 0.08), 0.07, NEON_SKY)


def icicle_coat(ctx):
    """Icicle's back piece: a sky coat with a snow trim and sparkle dots, a big white snowflake on its back, a fringe
    of icicles under each hem, two wings of ice crystals rising off its shoulders with lit tips (`_Wings_Glow`) and a
    lit snowflake on its tail (`_Tail_Flake_Glow`)."""
    P, y, L = _mantle(ctx, "spa_sky", trim=SNOW, spots="sparkle")
    hw = ctx.back_w / 2
    _flake(P, (0, y + 0.02, 0.13), 0.24, SNOW, t=0.03)
    for sx in (-1, 1):                                                                   # the icicle fringe
        for k in range(4):
            yy = y - L / 2 + 0.08 + k * (L - 0.16) / 3
            P.cyl((sx * (hw + 0.085), yy, -0.39 - 0.025 * (k % 2)), 0.035, 0.14 + 0.05 * (k % 2), ICE,
                  rot=_rx(180), r2=0.0, segments=6)
    G = ctx.piece("Wings_Glow", "back", (0, y, 0.2))
    for sx in (-1, 1):
        root = Vector((sx * (hw - 0.04), y + 0.06, 0.12))
        for k, (spread, ln) in enumerate(((22, 0.62), (44, 0.52), (66, 0.4))):
            R = _ry(sx * spread) @ _rx(-14)
            P.cyl(tuple(root + R @ Vector((0, 0, ln / 2))), 0.07 - 0.01 * k, ln, (ICE, SNOW, "tile_sky")[k], rot=R,
                  r2=0.015, segments=6)
            G.ico(tuple(root + R @ Vector((0, 0, ln + 0.02))), 0.035, NEON_SKY)
    tip, dv, th, a_, b_ = _tail_axes(ctx)
    T = ctx.piece("Tail_Flake_Glow", "tail", tuple(tip))
    R = Matrix((a_, b_, dv)).transposed()
    _flake(T, tuple(tip + dv * 0.1), 0.12, NEON_SKY, rot=R @ _rx(90), t=0.03)


def snowball_hat(ctx):
    """Snowball (Legendary, the snowman cat): a carrot nose sticking out over its mouth and a little coal top hat
    tipped to its left with a red band and a lit holly berry pair (the object `_Glow`)."""
    P, w, d = ctx.pen("head"), ctx.hw, ctx.hd
    F = ctx.pen("face")
    G = ctx.piece("Glow", "head", (0, -0.2, 0.12))
    F.cyl((0, -0.1, ctx.mouth_z + 0.1), 0.07, 0.2, "fur_marmalade", rot=_rx(90), r2=0.02, segments=6)   # the carrot
    tilt = _ry(-12)
    P.cyl((0.06, 0.0, 0.03), 0.3, 0.05, "night_sky", rot=tilt, segments=10)               # the brim
    P.cyl((0.08, 0.0, 0.2), 0.19, 0.3, "night_sky", rot=tilt, segments=10)               # the crown
    P.cyl((0.065, 0.0, 0.1), 0.2, 0.07, KNIT_RED, rot=tilt, segments=10)                 # the band
    for sx in (1, -1):
        P.sphere((0.05 + sx * 0.06, -0.215, 0.11), 0.06, "leaf_dark", scale=(1.3, 0.45, 0.6), rot=_rz(sx * 20),
                 segments=6, rings=4)
    for dx in (-0.02, 0.04):
        G.ico((0.05 + dx, -0.245, 0.12), 0.035, "bowl_red")


def snowball_back(ctx):
    """Snowball's back piece: the third snowball sitting on its back, three coal buttons down its front, a twig arm
    out of each side with lit sky snowflake mittens (`_Arms_Glow`), a red knit scarf round the neck with its ends
    down the left flank and gold bells on them, and twigs on its tail with a lit berry (`_Tail_Twig_Glow`)."""
    P = ctx.pen("back")
    hw = ctx.back_w / 2
    yf = BACK_END - ctx.back_len * 0.62
    G = ctx.piece("Arms_Glow", "back", (0, 0, 0.3))
    c = Vector((0, BACK_END - 0.24, 0.28))
    P.sphere(tuple(c), 0.34, SNOW, segments=10, rings=7)                                 # the snowball
    for k in range(3):                                                                    # coal buttons
        P.sphere(tuple(c + Vector((0, -0.31 + 0.02 * abs(k - 1), -0.1 + 0.11 * k))), 0.045, "night_sky", segments=6,
                 rings=4)
    for sx in (-1, 1):                                                                    # the twig arms
        a = c + Vector((sx * 0.28, 0, 0.04))
        b = c + Vector((sx * 0.62, -0.04, 0.3))
        P.bar(tuple(a), tuple(b), 0.06, 0.06, "fur_acorn")
        P.bar(tuple(a + (b - a) * 0.6), tuple(a + (b - a) * 0.6 + Vector((sx * 0.14, 0, -0.06))), 0.045, 0.045,
              "fur_acorn")
        _flake(G, tuple(b + Vector((sx * 0.04, -0.035, 0.04))), 0.08, NEON_SKY, rot=_rx(90), t=0.025)
    _stripes_bar(P, (-hw - 0.145, yf, 0.06), (hw + 0.145, yf, 0.06), 0.22, 0.14, (KNIT_RED, SNOW), 5)   # the scarf
    for sx in (-1, 1):
        P.box((sx * (hw + 0.08), yf, -0.12), (0.1, 0.18, 0.3), KNIT_RED)
    for k, (dy, drop) in enumerate(((0.06, 0.5), (0.24, 0.38))):
        top, bot = (hw + 0.155 + 0.03 * k, yf + dy, 0.02), (hw + 0.16 + 0.03 * k, yf + dy + 0.1, -drop)
        _stripes_bar(P, top, bot, 0.18, 0.06, (KNIT_RED, SNOW), 4, up=(1, 0, 0))
        P.sphere((bot[0], bot[1], bot[2] - 0.06), 0.07, GOLD, segments=6, rings=4)
    tip, dv, th, a_, b_ = _tail_axes(ctx)
    T = ctx.piece("Tail_Twig_Glow", "tail", tuple(tip))
    for k, s in enumerate((-1, 1)):
        root = tip - dv * (0.1 + 0.08 * k)
        T.bar(tuple(root), tuple(root + (dv * 0.5 + a_ * s * 0.8).normalized() * 0.2), 0.04, 0.04 + 0.005 * k,
              "fur_acorn", up=tuple(b_))
    T.ico(tuple(tip + dv * 0.04), 0.045, "bowl_red")


HEAD = {"Flurry": flurry_clip, "Mitten": mitten_cap, "Pom": pom_muffs, "Tassel": tassel_band, "Frost": frost_tips,
        "Sleet": sleet_hat, "Icicle": icicle_crown, "Snowball": snowball_hat, "Pompom": pompom_top, "Snooze": moon_crown, "Jingle": jingle_hat, "Page": page_cap, "Duchess": duchess_tiara, "Knight": knight_helm, "Jester": jester_hat,
        "Prince": prince_crown, "Princess": princess_tiara, "King": king_crown, "Queen": queen_crown,
        "Fern": fern_crown, "Finn": lily_pad, "Thorn": thorn_crown, "Lotus": lotus_crown, "Bloom": bloom_wheel,
        "Solstice": sun_moon, "Sprout": sprout_leaves, "Twig": twig_antlers, "Petal": blossom_band, "Bumble": bee_feelers,
        "Midas": gold_crown, "Starcoat": present_bow, "Clover": clover_crown, "Ghost": ghost_flames, "Ooze": slime_cap, "Glitch": pixel_crown,
        "Angler": angler_lure, "Nebula": orbit_ring, "Dragon": petal_horns, "Blaze": flame_fan,
        "Pearl": shell_crown, "Halo": halo_ring}
BACK = {"Flurry": flurry_coat, "Pom": pom_capelet, "Tassel": tassel_scarf, "Frost": frost_ruff, "Sleet": sleet_wings,
        "Icicle": icicle_coat, "Snowball": snowball_back, "Pompom": pompom_bow, "Snooze": cloud_wings, "Jingle": jingle_jumper, "Page": scroll_pack, "Duchess": satin_bow, "Knight": knight_shield, "Jester": jester_ruff,
        "Prince": prince_cape, "Princess": gown_bow, "King": king_mantle, "Queen": queen_mantle,
        "Fern": fern_sprays, "Finn": koi_fin, "Thorn": bramble_wings, "Lotus": lotus_wings,
        "Bloom": butterfly_wings, "Solstice": light_wings, "Petal": petal_cape, "Bumble": bee_wings, "Midas": gold_wings, "Starcoat": present_pack, "Ooze": slime_jar, "Glitch": error_sprite, "Angler": fin_sail, "Nebula": star_trail,
        "Dragon": blossom_wings, "Blaze": sun_wings, "Pearl": shell_wings, "Halo": feather_wings}
EXTRA = {"Flurry": {"Glow": "Prop"}, "Mitten": {"Glow": "Prop"}, "Pom": {"Glow": "Prop", "Ties_Glow": "Prop2"},
         "Tassel": {"Glow": "Prop", "Scarf_Glow": "Prop2"},
         "Frost": {"Glow": "Prop", "Ruff_Glow": "Prop2", "Tail_Ice_Glow": "Tail"},
         "Sleet": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Fan_Glow": "Tail"},
         "Icicle": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Flake_Glow": "Tail"},
         "Snowball": {"Glow": "Prop", "Arms_Glow": "Prop2", "Tail_Twig_Glow": "Tail"},
         "Pompom": {"Glow": "Prop", "Bow_Glow": "Prop2", "Tail_Pom_Glow": "Tail"},
         "Snooze": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Star_Glow": "Tail"},
         "Jingle": {"Glow": "Prop", "Bell": "Prop2"},
         "Page": {"Glow": "Prop"}, "Duchess": {"Glow": "Prop"},
         "Knight": {"Glow": "Prop", "Shield_Glow": "Prop2", "Tail_Flag_Glow": "Tail"},
         "Jester": {"Glow": "Prop", "Ruff_Glow": "Prop2", "Tail_Bell_Glow": "Tail"},
         "Prince": {"Glow": "Prop", "Cape_Glow": "Prop2", "Tail_Gem_Glow": "Tail"},
         "Princess": {"Glow": "Prop", "Bow_Glow": "Prop2", "Tail_Gem_Glow": "Tail"},
         "King": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Orb_Glow": "Tail"},
         "Queen": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Heart_Glow": "Tail"},
         "Fern": {"Glow": "Prop", "Sprays_Glow": "Prop2", "Tail_Bud_Glow": "Tail"},
         "Finn": {"Glow": "Prop", "Fin_Glow": "Prop2", "Tail_Fin_Glow": "Tail"},
         "Thorn": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Bud_Glow": "Tail"},
         "Lotus": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Lotus_Glow": "Tail"},
         "Bloom": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Bloom_Glow": "Tail"},
         "Solstice": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Star_Glow": "Tail"},
         "Sprout": {"Glow": "Prop"}, "Twig": {"Glow": "Prop"}, "Petal": {"Glow": "Prop"},
         "Bumble": {"Glow": "Prop", "Honey_Glow": "Prop2"},
         "Midas": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Star_Glow": "Tail"}, "Clover": {"Glow": "Prop"}, "Ghost": {"Glow": "Prop"},
         "Ooze": {"Glow": "Prop", "Jar_Glow": "Prop2"}, "Glitch": {"Glow": "Prop", "Sprite_Glow": "Prop2"},
         "Angler": {"Glow": "Prop", "Sail_Glow": "Prop2"}, "Nebula": {"Glow": "Prop", "Stars_Glow": "Prop2"},
         "Dragon": {"Glow": "Prop", "Spines_Glow": "Prop2", "Tail_Gem_Glow": "Tail"},
         "Blaze": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Plume_Glow": "Tail"},
         "Pearl": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Pearl_Glow": "Tail"},
         "Halo": {"Glow": "Prop", "Wings_Glow": "Prop2", "Tail_Star_Glow": "Tail"}}
for _n in ALL:                                          # the pets' pieces are props.py pieces under key(name)
    assert key(_n) not in props.PROPS and key(_n) not in cats.ROSTER and key(_n) not in cats.SPECIAL_CATS, _n
    props.PROPS[key(_n)] = ("Head", HEAD[_n])
    if _n in BACK:
        props.PROPS2[key(_n)] = ("Back", BACK[_n])
    if _n in EXTRA:
        props.PIECES[key(_n)] = EXTRA[_n]


# --------------------------------------------------------------------------------------------- the stars --
def _stars(spec):
    """The star up look in the Body's space: {suffix: (Builder, pivot)}. `_Star2` is a gold plate across the rump
    against the tail's root with a star standing at each end, turned a little outward; `_Star3` a taller star on a
    stem between them, and `_Star3_Glow` the small lit gem at its heart."""
    (_x0, y0, z0), (_sx, _sy, sz) = cats.dims(spec, "walk")["body"]
    at = Vector((0.0, y0 + STAR_Y, z0 + sz / 2))
    two, three, glow = Builder(), Builder(), Builder()
    two.box((0, 0, 0.0225), (0.66, 0.12, 0.095), GOLD)           # its underside below every coat mark's
    for sx in (-1, 1):
        R = _rz(-sx * 24) @ _rx(78)
        two.star((sx * 0.25, 0.0, 0.215), 0.2, 0.09, 0.07, GOLD, rot=R)
    lean = _rx(78)
    c = Vector((0.0, 0.03, 0.5))
    three.box((0, 0.02, 0.17), (0.09, 0.05, 0.3), GOLD, rot=_rx(-12))
    three.star(tuple(c), 0.26, 0.115, 0.075, "gold_light", rot=lean)
    glow.box(tuple(c + lean @ Vector((0, 0, 0.0))), (0.1, 0.1, 0.1), NEON_GOLD, rot=lean @ _rz(45))
    return {"Star2": (two, at), "Star3": (three, at), "Star3_Glow": (glow, at)}


CHEST = {}                  # (#2994) pet name -> its chest's front (y) under the chin, read from the built body


def _chest_front(objs, base, neck, k):
    """How far forward the body comes under the chin: the least y of the Body's points in the band from 0.15 to 0.6
    under the neck and within 0.4 of the middle (a fluffy coat's ruff stands 0.1 further out than a smooth one)."""
    body = next((o for o in objs if o.name == base + "_Body"), None)
    if body is None:
        return neck.y - 0.055 * k
    ys = [(body.matrix_world @ v.co).y for v in body.data.vertices
          if neck.z - 0.6 * k <= (body.matrix_world @ v.co).z <= neck.z - 0.15 * k and abs((body.matrix_world @ v.co).x) < 0.4 * k]
    return min(ys) if ys else neck.y - 0.055 * k


def build_pet(name, mat):
    spec = ALL[name]
    base = PREFIX + name
    objs = cats.build_cat(key(name), mat, spec=spec, base=base, body="walk")
    CHEST[name] = _chest_front(objs, base, Vector(cats.joints(spec, "walk")["Head"]), cats.scale_of(spec, "walk"))
    k = cats.scale_of(spec, "walk")
    for suffix, (b, at) in _stars(spec).items():
        ob = b.finalize(f"{base}_{suffix}", mat, location=tuple(v * k for v in at))
        if k != 1.0:
            cats.scale_mesh(ob, k)
        ob["rides"] = "Body"
        objs.append(ob)
    return objs


def pet_rbx_extras(name):
    def make():
        spec = ALL[name]
        d = cats.dims(spec, "walk")
        k = cats.scale_of(spec, "walk")
        neck = Vector(cats.joints(spec, "walk")["Head"])
        top = props.head_top(key(name), spec, "walk", d)
        burst = neck + Vector((0.0, d["head"]["c"][1], (top if top is not None else d["head"]["top"]) + 0.2)) * k
        attributes = {"Pet": True, "PetId": name, "Rarity": spec.get("pet_rarity", spec["rarity"]), "PetScale": {"Float64": PET_SCALE},
                      "PropSlot": props.slot(key(name))}
        if spec.get("gift"):                             # the gift stand's pet: no crate holds it
            attributes["Gift"] = True
        if spec.get("starter"):                          # the starter pack's pet (#1090): no crate holds it
            attributes["Starter"] = True
        if spec.get("pass_pet"):                         # a CatPass season's pet (#1883): no crate holds it
            attributes["Pass"] = True
        # crowns, stars and socks are lit gold in the game, Midas all of him, and Snooze's moon and stars a paler one (#4803, #4916)
        rbx_export.SWATCH_LOOKS[PREFIX + name] = palette.CALM_GOLD if name == "Midas" else palette.PET_GOLD
        if name == "Snooze":
            rbx_export.SWATCH_LOOKS[PREFIX + name] = {**palette.PET_GOLD, **palette.MOON_GOLD}
        if spec.get("event"):                            # an event's pet (Winter Bells, #2052): no crate holds it
            attributes["Event"] = spec["event"]
        part_attributes = {"_Prop": {"Follows": "Head"}, "_Prop_Glass": {"Follows": "Head"}}
        nest = {"_Prop": "_Head", "_Prop_Glass": "_Head", "_Star3_Glow": "_Star3"}
        if props.slot2(key(name)):
            attributes["PropSlot2"] = props.slot2(key(name))
            part_attributes["_Prop2"] = {"Follows": "Body"}
        for piece, host in props.PIECES.get(key(name), {}).items():   # lit and tail pieces: inside their host's Model
            nest["_" + piece] = "_" + host
            part_attributes["_" + piece] = {"Follows": props.piece_follows(key(name), piece)}
        for sfx in ("_Star2", "_Star3", "_Star3_Glow"):
            part_attributes[sfx] = {"Follows": "Body"}
        # where a CatPass outfit goes (#1979), both in the head's Model so they nod with it: OutfitHead on the bare
        # crown (a Head outfit takes the pet's own head piece off), OutfitNeck at the neck joint
        crown = neck + Vector((0.0, d["head"]["c"][1], d["head"]["top"])) * k
        # (#2994) where a Face piece (glasses) and a Back piece (capes, wings, packs) go: OutfitFace in the head's
        # Model at the face's middle at eye height, OutfitBack in the body on the middle of the back's top. Every pet
        # is the same cat at its own size, so a piece built for size 1 fits all once the game scales it by
        # OutfitScale (Spa/PetOutfit.luau).
        face = neck + Vector((0.0, d["head"]["fy"], d["head"]["fz"])) * k
        (_bx, by0, bz0), (_bsx, _bsy, bsz) = d["body"]
        back = Vector((0.0, by0, bz0 + bsz / 2)) * k
        attributes["OutfitScale"] = {"Float64": round(k, 4)}
        # OutfitChest: the chest's front at the neck's height, where a Chest piece (a bandana's point, a bell) hangs
        # in front of the fur whatever the coat (a ruff stands further out)
        chest = Vector((0.0, CHEST.get(name, neck.y - 0.055 * k), neck.z))
        return {"attachments": [("_Body", "Burst", Matrix.Translation(burst)),
                                ("_Head", "OutfitHead", Matrix.Translation(crown)),
                                ("_Head", "OutfitNeck", Matrix.Translation(neck)),
                                ("_Head", "OutfitFace", Matrix.Translation(face)),
                                ("_Head", "OutfitChest", Matrix.Translation(chest)),
                                ("_Body", "OutfitBack", Matrix.Translation(back))], "attributes": attributes,
                "nest": nest, "part_attributes": part_attributes,
                "model_attributes": {"_Star2": {"StarLevel": 2}, "_Star3": {"StarLevel": 3},
                                     "_Star3_Glow": {"StarLevel": 3}}}
    return make


ASSETS = {PREFIX + n: (lambda mat, n=n: build_pet(n, mat), BUDGET) for n in ALL}
EXTRAS = {PREFIX + n: pet_rbx_extras(n) for n in ALL}
