---
name: button-pics
description: Pictures on words-only buttons and the wordsonly allow list (issue 4263): picks, traps
---
- Ask: issue 4263, from the UI gate's `wordsonly` warning (issue 4242, PR 4262). Project rule: kids play from pictures alone. Derek asleep 2026-12-24, picks are the thread's.
- Pictures, all from icons already uploaded, one switch each, off by default: showMePic (Suds "Show me", Pointer), redeemPic (Shop Codes Redeem, TownPinCodes), giftAllPic (Play gifts Claim and Claim all, Gift), tabPics (Index tabs: QuestWash, Pets, OutfitTopHat), claimPic (recap card Claim! Coins, "Open the spa!" Home), passAllPic (CatPass Claim all, Gift; phone button 176 to 190 px).
- Shared helper UI/ButtonPic: picture 8 px from the button's left, words moved right with a UIPadding. The padding moves the button's other children too, so a count dot on a corner is put back by the same amount.
- A picture shows only where the button is wide enough (words measured times 1.2); else the words stay alone. Index tabs: every tab or none (name shrinks to 16 px first).
- Issue 4268 (same thread, after PR 4269 merged): nine more switches, helperPics (Star, Helper, ShopExtraWorker), questTabPics (Sun, Calendar), supplyPics (Hand, Check), bubblePics (Check on Suds's own-word button), infoClosePic (Check), feedbackSendPics (Pencil, Check; feedbackPics is issue 3889's older switch, so grep main for a key before naming one), expeditionPics (Gift, Bolt, Pets, Check, Lock), hotelSkipPics (Friends, Skip), profileTabPics (Crown, Calendar). ButtonPic.fitSmall shrinks words (floor 14) then the picture (16) on fixed-width buttons. Scenes ButtonPicsMore. Allowed for good: Index rarity jumps (colour is the picture), crates Open (crate on the same card).
- Trap: a new gate scene run only at phonedev can fail at other sizes (other switch states show older layouts, narrow buttons drop the picture). Run new scenes at phone, phonecomfort, smallphone, a06dev and desktop before the 70 minute prepush --screens.
- Allowed with a reason in tools/cloudcheck/uigate-wordsonly-allow.txt (`where "words" # reason`): Robux price buttons on a card with the item's picture, the Index rarity jumps (colour strip and bar drawn in code, no room at 104 px), Give up (arrow drawn in code), the recap strip's Claim!.
- Trap: a whole gated size (1,259 scenes at phonedev) takes over two hours on a 4 core cloud box, 14 s a scene with four parts side by side. Sample with `--scene a,b,c` lists in four runs inside ONE background command ending in `wait`; children of a background shell that ends are killed.
- Trap: run StyLua from games/clean-a-cat only. From src/client/UI it finds no stylua.toml and reformats the whole file at 120 columns.
- Trap: artifacts of a GitHub run cannot be downloaded from a cloud thread (blob host not allowed).
- Not done here: gating `wordsonly` (a tools PR once dev shows the pictures).
