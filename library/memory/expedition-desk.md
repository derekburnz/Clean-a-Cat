---
name: expedition-desk
description: Hotel Expedition check-in desk, real back windows, door leaf gone (issues 3573 to 3575, PR 3603)
---
- Derek 2026-12-19 7:37 PM ET: hotel expedition front desk "sucks": wants a clear check-in area with a sign, a half circle outline like the town stations, and a red "!" when ready to claim or a slot is open. Same evening: an odd wall beside the hotel entrance inside (old map part), and "make the windows in the back of cat hotel actually functionable".
- Built in one PR 3603 (switch expeditionDesk, off, needs hotelExpeditions): model CleanACat_Prop_ExpeditionDeskCheckIn (full size, no scaling; sign word written by ExpeditionService as SurfaceGui on `_SignFace`; mint `_Glow` half ring mat), spot SpotExpeditionDesk in HotelWing/HotelPlay left of the main doorway (hotel.py EXPEDITION_AT). "!" by ExpeditionDeskController + ExpeditionDeskRules.markShown (crew back, or free slot and a spare pet). Small hotel keeps the old desk.
- Thread's picks, not Derek's: the ring does not open the menu on walk-up (in-spa rule: menus open on a tap), prompt only; the "!" shows inside the spa (Derek asked for it there).
- Odd wall cause: BackDoorOpen's leaf swung flat against the spa wall's yard side, which is the hotel lobby. Leaf removed, frame kept.
- Windows: hotel.py BACK_HOLES splits the back wall round the openings (pieces between stand 0.002 in from both faces); frame pieces lap 0.03 over the cut edges or qa fails coplanar faces.
- Traps: never run StyLua on tests/ (it rewrote 3 unrelated specs); pr_qa.sh needs GAME_REPO=/home/user/Clean-a-Cat in a cloud thread. Renders: shared folder work/3573-expedition-desk/.
