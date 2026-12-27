# HUD button pictures (issue 185)

The six HUD button pictures Derek picked on 2026-11-24 ("go with B for now"): our ink outline and Bubble Pastel
colours on the chunky 3D look of his asset library's coin. 512 px, see-through.

| File | Button |
|---|---|
| `CleanACat_Icon_Hud_Coins.png` | coin counter: Derek's library coin (Cat Cafe `CatCafe_Icon_Coins`) with its outline redrawn in our ink, his calls on 2026-11-24. A star on its face in place of the money sign (`hud_coin_star.py`, Derek 2026-11-27: "star is fine") |
| `CleanACat_Icon_Hud_Index.png` | Cat Index |
| `CleanACat_Icon_Hud_Tools.png` | Tools (an open toolbox with its handle up, a brush and a soap bottle, Derek 2026-11-24; shut, it read as a lunchbox at phone size) |
| `CleanACat_Icon_Hud_Helper.png` | Helpers (a staff head: helpers are human staff; a placeholder until Derek's staff ideas) |
| `CleanACat_Icon_Hud_Build.png` | Build |
| `CleanACat_Icon_Hud_Settings.png` | Settings (in the menu, not on the HUD) |

- Made by `assets/clean-a-cat/blender/hud_icons.py` (Model-Agent), except the coin, which `assets/clean-a-cat/blender/hud_coin.py` makes from the library file by redrawing only its outline. Change the generator and re-render; don't edit
  these by hand.
- Never shown below 48 px (design size). `../../screens/hud.html` uses them at 52 px on the tray and 48 px on the coins.
- Not uploaded yet. When they are, upload under the Creampuff Games group and check that they load in the live game.
  Settle on one ink first: these six use #45226B, and the older `_ink` model icons use #3B2D45.
- In Luau the asset ids live in one lookup table, so swapping the set later is a one-place change ("for now").
- The flat two-tone set Derek didn't pick (A) and the comparison sheet are in the project's shared folder,
  `Design-Agent/icon-blends-2026-11-24/`. The comparison is also at `docs/concepts/clean-a-cat/2026-11-24-icon-blends.png`.

## Small pictures

Eighteen smaller pictures in the same style for spots that would otherwise show an emoji: `CleanACat_Icon_Hud_`
Camera, Paw, Heart, Gift, Music, Speaker, Shake, Sparkle, Dice, Check, Crown, Lock, Mud, Tangles, Wet, Pointer, Star and
Station (`.png`, 512 px). Model-Agent drew them and Review-QA passed them down to 28 px (#253, #257, #261), so unlike
the six button pictures above they may show from 28 px up. They are uploaded under the group like the rest.

## Menu pictures (issue 527)

Six more in the button pictures' build, for the menu buttons and cards of milestone 1: `CleanACat_Icon_Hud_`
Quests (a clipboard with a tick), Shop (a shopfront under a striped awning), Pets (a cat's head in a collar with a
bell), Crate (the pet crate), Bow (the bow a washed cat wears) and Helpers (Jo of the staff in the headband and the
bib apron, for the HUD's Helpers button; the older `Helper` picture has neither). `.png`, 512 px, see-through, made
by `hud_icons.py`. Checked down to 36 px; the sheet is `docs/concepts/clean-a-cat/2026-11-26-menu-icons.png`.
Uploaded under the group like the rest once Review-QA has passed them.

## Wash step pictures (2026-11-29)

Four more for the wash step list and the queue chips, which still drew emoji: `CleanACat_Icon_Hud_`Sponge (Scrub
the mud: a yellow bath sponge with pores and a cap of suds), Brush (Brush the fur: a pet grooming brush with a cream
head of pins on a sky blue pad and a mint handle, never a paint brush), Smell (the Bubble Bath's need and step:
three lilac bubbles floating apart, never two equal ones on a big one, which reads as a cartoon mouse) and Claws (the Pawdicure's
need and step: a yellow paw print with a white claw tip on each toe). Sponge and Brush are in the button build like
Camera; Smell and Claws in the tiny build like Mud, Tangles and Wet, for the 18 to 21 px chips. `.png`, 512 px,
see-through, made by `hud_icons.py`. They go in `Icons.IMAGES` as Sponge, Brush, Smell and Claws once uploaded under
the group. Brush and Smell were redrawn on 2026-12-04 (issue 1698) before any upload, for the image gate's
silhouette rule: the brush had a pink handle and pad (a pink shaft under a wider head), and the bubbles touched in a
slanted line, big to small (one long rounded body with a knob at its end). Check sheet with the black silhouettes:
`docs/concepts/clean-a-cat/2026-12-04-wash-tool-pictures.png`.

## Odds (2026-11-30)

`CleanACat_Icon_Hud_Odds`: the odds shown before a paid random item, in place of the dice (Derek wanted a better odds
symbol). A round mint badge with a cream rim and a big lilac percent sign; no dice, cards or coins. Button build,
512 px. It goes in `Icons.IMAGES` as Odds once uploaded under the group.

## Spa supplies (issue 1654, 2026-12-04)

Four pictures for the items that are used up (switch `spaSupplies`), which drew emoji stand-ins. Derek's rule of
2026-12-03 is that little kids must understand everything from pictures, so each is one bold object in its own
colour and no two share an outline:

| File | Item | What it shows |
|---|---|---|
| `CleanACat_Icon_Hud_SupplyShampoo.png` | Bubble Shampoo | a squat, wide mint tub with a flat cream lid, three bubbles on its cream label, two more rising; not a bottle and not pink (an upright pink bottle with a pump failed the image gate: a knob on a big skin-toned shape) |
| `CleanACat_Icon_Hud_SupplySoap.png` | Speedy Soap | a blue bar of soap with a gold lightning bolt for speed, suds on a corner |
| `CleanACat_Icon_Hud_SupplyRibbon.png` | Silk Ribbon | a spool of gold ribbon with one tail cut to a V; never a tied bow, which is the Bow picture or the Golden bow |
| `CleanACat_Icon_Hud_SupplyBomb.png` | Catnip Bubble Bomb | a lilac bath ball with a cat's head pressed into it, a catnip sprig, suds and bubbles; no fuse or spark |

Button build, 512 px, see-through, made by `hud_icons.py`. Checked at 64, 48, 36 and 28 px on white, ink and mint;
the sheet is `docs/concepts/clean-a-cat/2026-12-04-supply-pictures.png`. No hand and no money sign in any of them.
They go in `Icons.IMAGES` as SupplyShampoo, SupplySoap, SupplyRibbon and SupplyBomb (the names `SupplyViewRules`
already uses) once Review-QA has listed them in `.github/upload-allow.txt` and they are uploaded under the group.

## Round cheeks (issue 784)

`Helper` and `Helpers` were rendered again on 2026-11-26: the staff's cheeks are round, as on the models (#776), where
they were small bars. Nothing else in the two pictures changed. They are uploaded again as new assets; the ids in
`HUD/Icons.luau` are Design-Agent's to swap.

## Staff apron (issue 929), removed

The Helpers button's apron picture (`Staff`, 2026-11-26) was replaced by HelpersTeam (issue 1110) and its file and builder were removed in the cleanup of 2026-11-28. Its uploaded id 75869829179271 is no longer wired.

## The like how-to pictures (issue 869)

Pictures for Design-Agent's two second loop that shows how to like the game (Growth-Agent's spec, 2026-11-26).
`CleanACat_Icon_Hud_HeartOutline.png` is a heart in a soft grey with a pale inset, not yet pressed; pressed, the loop
shows the `Heart` icon. `CleanACat_Icon_Hud_TapDot.png` is a soft round cream dot on a pink rim, where the tap lands.
`CleanACat_Icon_Hud_RingPuff.png` is a pink ring with eight short butter rays, the burst where it taps. Made by
`hud_icons.py` (`HeartOutline`, `TapDot`, `RingPuff`) and checked at 48 px.

No picture here is a hand. The first set (2026-11-26) used a thumbs up and a hand pointing up with one finger, and
Open Cloud answered "User is moderated" minutes after they were uploaded; a fist with one tall raised digit can read
as a rude gesture to an image check at icon size. Roblox moderation misread the pressed thumbs up and
suspended Derek's account. All three were removed on 2026-11-27, and their sha256s are on
`.github/upload-blocked.txt`, so the upload workflow refuses them under any name. Draw no hand, finger or gesture in
any picture; use hearts, dots and rings instead.

## The show-how hint's paw (issue 1704)

Derek, 2026-12-03: "for minigame instructions use a hand to show the action not just a circle". The rule above
stands, so the "hand" is a cat's paw: `CleanACat_Icon_Hud_PawHand.png` is a white paw seen from below, toes up, with
pink beans and one big pink pad, made by `hud_icons.py` (`PawHand`). It slides along the path a wash step wants in
place of the plain ring. Four equal toes in an arc cannot read as one raised digit, and as a black silhouette it is a
paw print (check sheet `docs/concepts/clean-a-cat/2026-12-04-hint-paw.png`: on cream, white, sky and dark, the
silhouette, and at 96, 64, 48 and 28 px). The code key is `Icons.IMAGES.Hand`, Design-Agent's name for the slot. If
Derek asks in his own words for a real hand, it is an open flat glove with no finger apart from the rest, and it
still goes through Review-QA's image gate first.

## Helpers button options (issue 1110)

Derek, 2026-11-27: "make a better helper icon". The thin apron (`Staff`) was weak beside Shop and Build. Of three options from `hud_icons.py` he took `CleanACat_Icon_Hud_HelpersTeam.png` (two helpers side by side in the headband and bib, nobody in particular). The other two options, a fat apron and a staff badge, were removed on 2026-11-28; since #1140 the team picture has no cheeks and no bun.

## Winter Bells

`CleanACat_Icon_Hud_Bell.png` (#2052): the Christmas event's currency, a gold bell with a red bow and two holly
leaves, for the bell counter and every bell price. Same build and outline as the small pictures; checked at 28 px.
Needs the group upload.

## Home (issue 2126)

`CleanACat_Icon_Hud_Home.png`: the town map's Home button, a butter house under a pink roof with a mint door and a red
heart (`home` in `hud_icons.py`). Checked at 512, 150 and 64 px. Not uploaded yet: after the image gate, the tools thread
fills `Icons.IMAGES.Home` in `HUD/Icons.luau` (currently `""`, so the house emoji stand-in draws).

## Snow globe (issue 2242)

`CleanACat_Icon_Hud_GachaGlobe.png`: the Winter Bells snow globe for the Gacha window's roll cards and the Christmas
Pass, a sky blue globe on a wide red stand with a gold band, a tiny snowy spa and a tree inside (`gacha_globe` in
`hud_icons.py`). Checked at 512, 96, 48 and 24 px and as a black shape; the sheet is
`docs/concepts/clean-a-cat/2026-12-08-gacha-globe.png`. Uploaded under the group on 2026-12-08: `rbxassetid://90344274175496`,
in `Icons.IMAGES.GachaGlobe` in `HUD/Icons.luau`.

## CatPass button (#2565)

`CleanACat_Icon_Hud_CatPassTicket.png`: the CatPass's own top bar button (switch `passButton`), in place of the paw (Derek, 2026-12-09: "I don't like the paw icon. Make it more high quality one"). A fat mint pass ticket with two cat ears on its top edge, a big gold star, and a bubblegum stub past cream perforation dots, a round bite out of each end. Wide and low, no hand, no money sign, no words. Checked at 48 and 28 px and on the 44 px dark top bar circle. Made by `hud_icons.py --only CatPassTicket`. Not uploaded yet: Review-QA's image gate first, then the group upload and its id in `HUD/Icons.luau`.

`CleanACat_Icon_Hud_Finish.png` (issue 2464): Finish now, for the CatPass credit tiles and a build's Finish now pill, in place of the hammer and the fast-forward glyph. A little cream house with a pink roof under a sky-blue scaffold (a build site), and a round mint badge with two fat gold fast-forward arrows at its lower right, plus the set's twinkle. No hands, no clock, no words; the silhouette is a box and a disc. Checked at 96, 48 and 28 px and as a black silhouette. Made by `hud_icons.py --only Finish`. Not uploaded yet: Review-QA's image gate first, then the group upload and its id in `HUD/Icons.luau` (`Finish`).

## Upgrade and Friends (issue 2718, 2026-12-10)

`CleanACat_Icon_Hud_TabUpgrades.png` is redrawn (Derek, 2026-12-09: "make upgrade icon look much better"): two up
arrows in two greens, a fat gold star at the foot and a twinkle, in place of the single flat mint arrow. New:
`CleanACat_Icon_Hud_Friends.png` for the friend bonus circle, two cats' heads (ginger and white) under a red heart,
where an emoji of two people drew. Cats and not people, since a head on shoulders is a shape the image gate fails.
Both by `hud_icons.py`, 512 px, see-through. Checked at 84, 48, 30 and 24 px, the last two in a dark circle; the
sheet with the old arrow beside the new is `docs/concepts/clean-a-cat/2026-12-10-upgrade-friends-icons.png`. Gate PR
2769, group upload run 48540394144: TabUpgrades 134380641621071, Friends 96216444735318 (in `Icons.luau`).

## Camera mode sky and zoom (issue 2795, 2026-12-10)

Five pictures for Settings > Camera mode (switch `cameraLook`, PR 2794), where emoji drew: `CleanACat_Icon_Hud_`
Sun (Day: a fat gold sun with eight rays, no face), Dusk (an orange sun half sunk behind a flat lilac horizon with
two pale glow streaks; round hills under it read as clouds, so the horizon is flat), Moon (Night: a butter crescent
and two gold stars; `Icons.IMAGES.Moon` was empty), SkyAuto (Auto: a round badge, day sky with a sun on one half and
night sky with a moon on the other, two mint arrows turning round it) and Zoom (a sky blue magnifier with a cream
plus on pale glass and a wooden handle). Each time of day has its own colour, so a child picks by picture alone.
Made by `hud_icons.py --only Sun,Dusk,Moon,SkyAuto,Zoom`, 512 px, see-through. Checked at 48 px on white, 28 px on
the dark menu and as black silhouettes: `docs/concepts/clean-a-cat/2026-12-10-camera-sky-icons.png`. Gate PR
2811, group upload run 48571594286: Sun 79254381013349, Dusk 136321606721064, Moon 73422364244463, SkyAuto
90115926579225, Zoom 95120646611656 (in `Icons.luau`).

## The last twelve emoji (issue 3050, 2026-12-13)

Twelve names still drew a system emoji on live (found in the QA pass, issue 3046). Three already had approved
pictures that were never uploaded (Finish, Drop and the Feedback pin `CleanACat_UI_Town_Pin_Feedback.png`); they
went up under the group with this issue. Nine are new, all by `hud_icons.py`, 512 px, see-through, the set's build
and outline: `CleanACat_Icon_Hud_` Clock (a round mint clock with a green wedge of time left on two wide feet, no
stopwatch crown), Bolt (a fat gold lightning bolt), Hotel (a round lilac cat bed under a crescent moon and two stars),
ThankYouHeart (a gold heart, apart from the pink like Heart), GachaShard (three ice crystals on a snow mound),
BuildBell (a plain gold bell ringing, no bow or holly so it is not the Winter Bells currency `Bell`), Pencil (a
pencil laid across a name tag), Skip (two arrows and a bar on a lilac badge) and Shuffle (two crossing arrows on a
blue badge). Checked at 200, 48 and 28 px and as a black silhouette on
`docs/concepts/clean-a-cat/2026-12-13-last-emoji-icons.png`. Gate PR 3068; group upload run 49148670836; ids in
`Icons.IMAGES` (`Bell` takes BuildBell's id). The stand-in emoji in `STAND_INS` stays as the fallback.

## The feedback choices (issue 3889, 2026-12-22)

Three pictures for the Send feedback card's choices (switch `feedbackPics`); "I love it" is the Heart already here.
All by `hud_icons.py --only Stuck,Bug,Idea`, 512 px, see-through: `CleanACat_Icon_Hud_` Stuck (Something is hard: the
quest cat with worried brows, a small frown and a blue drop of sweat), Bug (I found a bug: a red ladybug from the
side, low and wide) and Idea (I have an idea: a lit gold light bulb with five rays). No hands, no words, no question
mark. Checked at 256, 48, 28 and 24 px and as black silhouettes:
`docs/concepts/clean-a-cat/2026-12-22-feedback-icons.png`. Gate PR
3902, group upload run 51088832925: Stuck 109487196574251, Bug 78923496344895, Idea 98420296585104 (in `Icons.luau`).

## Bow redrawn (issue 4187, 2026-12-23)

`CleanACat_Icon_Hud_Bow` was two round puffed balls with a knot and two legs: Derek, "the pink bow icon looks a
little funny", and its black shape could be misread. It is now a flat ribbon bow: two loops pinched at a square knot
and flaring out, a crease in each, two short tails with a V cut, nothing round. Checked at 48, 36 and 24 px beside
Sponge, Brush, Perfume and Camera and as a black shape. Gated in PR 4209 and uploaded under the group (run 51494842164): `Icons.IMAGES.Bow` is
104454034210496.

## The recap's big stars

`CleanACat_Icon_Hud_StarBig` (gold, dark edge, a shine) and `CleanACat_Icon_Hud_StarEmpty` (the same star, a grey edge
and a pale middle) are the wash card's score (issue 4762, switch `recapStars`): seen from 40 px up. Drawn flat, not in
Blender: `library/areas/ui/tools/recap_star.py` writes the two SVGs. Change that and draw again; don't edit by hand.
Uploaded by the group in upload run 52188154023: StarBig 119743016995956, StarEmpty 114754636685306.
