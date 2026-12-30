# Image gate (Review-QA, since 2026-11-27)

Every image goes through this gate before it reaches Roblox by any route: the upload-asset workflow, store-setup, or by hand. The reason: Derek's account was suspended for 7 days after Roblox's filter misread our pink thumbs up icon (ThumbsUpFilled) as sexual content.

An image FAILS if it has any of these:
- hands, fingers or thumbs, in any pose
- a long rounded shape standing on its own: a stub, a tube, an upright capsule or a knob on top
- skin tone blobs, or large skin tone fields
- floating brown blobs or splats
- text other than the game's title, logos, weapons, or body parts

How to check: look at it full size, at 48 px and at 24 px, and as a black silhouette of the subject. When in doubt, it's a FAIL.

Upload rules:
- Only files whose "sha256  path" line is on main's .github/upload-allow.txt can upload. Review-QA signs each line.
- At most 20 images per run (Derek, 2026-12-08; was four), one run at a time, stopping at the first refusal.
- The store page art is Derek's to upload himself.

## Added 2026-11-27 (PR 1052)
- Short item badges such as "2x", "3x" and "+1" are allowed. Words are still a FAIL.
- FAIL: real-money symbols ($, €, £ and the like) on any picture. Our coins carry a paw or a star.

## Store page set batch 1 (issue 1066), 2026-11-27 8:50 AM ET: PASS
work/store-art/page-set-2026-11-27/ (shared folder): home-1 to home-4, detail-1, detail-2, icon-a-plain, icon-a-with-title. No hands, no words but the title, no money signs, no fur clumps or puffs (mud patches only). Notes: home-2's title sits in the bottom tenth where the player count can cover it (lift it); the icon's title is small at 150 px (Derek's pick). Store art is dragged in by Derek, no upload run.

## PR 1093 (issue 1090), 2026-11-27 9:00 AM ET: PASS
CleanACat_UI_Shop_StarterPet.png 8601ae110b326f9f22038fd363cc364b5fc28b27325827f635242a608813aa2c and CleanACat_UI_Portrait_Pet_Midas.png 5c9c75d36195280178fd55a6541232bc411fc6e3ccb774489cbcddacded30a86: golden crowned cat, plus-shaped sparkles, no words or hands, clear at 48 and 24 px.

## Store page set batch 2 (issue 1066), 2026-11-27 9:10 AM ET: PASS
detail-1, detail-2 (title now at the top), detail-3-helpers-at-work (new: three staff in aprons beside two tubs, arms at their sides, no hand gestures), home-1, home-3. No words but the title, no money signs, no fur clumps. Checked the files as they were at 9:08 AM ET (sha256 prefixes 2cb9acc3949d, 3fb177114817, 20dfd08c41db, 02243688d8f0, e2e609ca5f0d); these differ from the prefixes Model-Agent sent, so the files were saved again after its note.

## Store page set batch 3 (issue 1066, PR 1099), 2026-11-27 9:16 AM ET: PASS
detail-4-cats-waiting-at-the-counter 72331ad4ea9e, detail-5-pets-from-crates 28024699704e (sums read on the share; the share adds bytes to PNGs on write, so always gate the share's own sums). Owners with arms down, mud patches only, no words.

## 2026-11-27 10:15 AM ET: PR 1112, Helpers HUD icon options (issue 1110)
- Blobs fetched at head bac4882, sums match Model-Agent's: HelpersTeam d5ab954d…, HelpersApron cf0faf66…, HelpersBadge a1a4bccd….
- Own sheet (full, 48, 24, silhouette): blocky helper heads and an apron, no hands or arms, no words. All three PASS the look.
- Allowed: HelpersTeam only (PR 1113). Apron and Badge get a line only if Derek picks one.
- 2026-11-27 ~10:18 AM ET: HelpersTeam uploaded after PR 1113 merged, run 46023608868, one file, no refusal: 97491083681037. Apron is not wanted (Derek rejected the apron look).

## 2026-11-27 11:25 AM ET: PR 1126, 25 buy pictures (issue 1122)
- All 25 blobs at head c14ac9e match Model-Agent's allow-lines.txt. Own sheets: PASS (long shapes fine, badges only, star coins). Allowed in PR 1127. Upload four per run.
- 2026-11-27 ~11:30 AM ET, buy prompt pictures on DEV passes and products (store-setup icons, PR 1128): plan 46034008747 (14 approved), confirm runs 46034081380, 46034156476, 46034250875 (4 each), 46034343923 (2). All HTTP 204, no refusal, 14 of 14. Live waits on Derek.

## 2026-11-27 12:55 PM ET: PR 1132, HUD coin with a star
- Blob at 370814d matches 52fe8468…. Own sheet PASS (star face, no money sign). Allowed in PR 1133. Replaces 116447888023490 (S with a bar).
- 2026-11-27 ~12:58 PM ET: HUD coin uploaded, run 46046127946, id 108922632736355, state Reviewing at upload (no refusal). Wired in PR 1134; Sync to confirm it loads on dev.
- 2026-11-27 1:12 PM ET: Sync confirmed 108922632736355 loads (Success) on main f6e2370 in the coin pill and 12 other coin spots; past moderation.

## 2026-11-28 7:12 PM ET: PR 1157, no blush on people (issue 1140)
- All 8 blobs at head 68bbef4 match Model-Agent's allow-lines.txt: Hud Helper 3ab048cc…, Helpers 8ec2a050…, HelpersTeam 21de6cb4… (no bun); Portrait Staff Jo 7f26146b…, Lou 0e7621b6…, Sam 54e5748c…; Shop Builder2 d9cdab64…, ExtraWorker 8bc532e2….
- Own sheet (full, 48, 24, silhouette): no hands, no words (only "+1" badges), no money signs, no blush. PASS. Allowed in PR 1158. Gameplay uploads four per run.
- 2026-11-28 7:20 PM ET: all 8 uploaded from main 4845ad3, runs 46205745659 and 46205804874, no refusal; ids in the logs match Gameplay's list: Hud_Helper 123201195323322, Hud_Helpers 117233066494401, Hud_HelpersTeam 78834821759974, Staff_Jo 86292066061547, Staff_Lou 100672899850632, Staff_Sam 137497050009536, Shop_Builder2 105410384504894, Shop_ExtraWorker 72323313233502. Design wires them; check the wiring PR against these ids, then Sync checks they load on dev.

## 2026-12-04 12:05 PM ET: PR 1689, spa supply pictures (issue 1654)
- Own sheet (full, 48, 24, silhouette) at head eba226b.
- PASS: SupplySoap 2103c353c852, SupplyBomb 839ef269c480, SupplyRibbon 6dd1ea11bdab (upright spool but square, flat caps, ribbon tail).
- FAIL: SupplyShampoo 8e9bf854cfe5. An upright pink bottle with a pump knob on top: a knob-on-top silhouette and a large pink field. Asked for a squat aqua tub with a flat lid, or a bottle on its side.
- No allow lines signed yet.
- 12:22 PM ET: SupplyShampoo redrawn (8914f0b44ace, a squat mint tub with a flat lid): PASS. All four pass at head b367307. Allow lines to follow in a small PR after 1689 merges.
- 1:14 PM ET: the four supply pictures were uploaded under the group in run 47395263966, with no refusal. Moderation showed "Reviewing". Ids: Shampoo 71843308511052, Soap 93304195258997, Ribbon 132217858312817, Bomb 127716124412761. Gameplay will wire them into Icons.IMAGES in its own PR.

## 2026-12-04 2:00 PM ET: issue 1698, wash tool pictures already on main
- Sponge a4508e2ce865: a yellow block with suds. The silhouette is a low, wide block. PASS.
- Claws c102dc99638f: a cat paw print with white claw tips, no fingers or hand. PASS.
- Brush and Smell are being redrawn by Model-Agent.
- 2:36 PM ET, PR 1702: Brush fecd5e36e655 PASS. A mint handle under a wide pad; the T silhouette reads as a tool. Smell 946ec9d71966 PASS, three separate discs. Allow lines go in after the merge.

- 2026-12-04, PR 1710 (Model, issue 1704): PawHand 362c0b49 PASS. White paw from below, four toes in an arc, pink beans; silhouette is a paw print, no digit or stub. Allow-list PR to follow after merge.

- 2026-12-04: PawHand uploaded by Gameplay, run 47425770134, id 118978981681317 (allow PR 1712).

## 2026-12-08: PR 2083, 15 badge pictures (issue 2054)
- Own sheet (full, 48, 24, silhouette) at head 70a6b83, all 512 px, alpha min 0.
- PASS (12): CatPass30, FirstHelper, FirstLegendary, FirstPet, FirstWash, FiveStarWash, IndexFull, IndexHalf, SpaTier2, TutorialDone, Washed100, Washed1000. Single digits on SpaTier2/3 count as short badges.
- FAIL: FirstBuild and SpaTier3 (whole disc a peach fill, about RGB 251,203,172: a large skin tone field); FirstCustomer (dark brown upright body column filling the lower half). Redraw on mint, blue or lilac, and a lighter coat or head-only framing.
- A badge takes its picture when the badge is created, so a plain Image upload does not make a badge.

## 2026-12-25: PR 4669, 10 Cat Pass pictures (issue 4616)
- First round: 5 passed and 6 failed. Second round at d5f709f7: all 10 PASS at full size, 48, 24 and as silhouettes. The allow lines went in with PR 4669 and the files in PR 4674 match them byte for byte.
- Reindeer antlers is dropped for good and shows its icon: two knobbed rods fail small.
- Still to do: the upload from main, then the ids.

## 2026-12-28: PR 4819, 21 pictures of Cat Pass season 2 (issue 4803)
- At ce307483: ten pass previews, two Snooze portraits, nine shop icons. All 21 PASS at full size, 48, 24 and as silhouettes; the sums match the files.
- Still to do: the upload from main once PR 4819 is in (two runs, 20 a run at most), then the ids.

## 2026-12-28: PR 4833, 14 drawn Shop card pictures (issue 4753)
- At a8252899: all 14 PASS at full size, 96, 48 and 24 px and as silhouettes; the sums match. ExtraWorker is a dressed bust with no hands and no blush; PackStylish's ball stands among other things on a wide stage.
- Its thread uploads them in one run once PR 4833 and the lines are in.

## 2026-12-28: PR 4915, 436 muddy cat card pictures in the true brown (issue 4657)
- All 436 PASS. The allow lines went in with PR 4918. Its thread uploads them, 20 a run at most, then the ids.

## 2026-12-28: the Cosmetic Crate's Shop picture (issue 4743)
- `CleanACat_UI_Shop_CrateCosmetic.png` PASS, sum 17b976ee. The allow line went in with PR 4918.

## 2026-12-28: PR 4932, 3 roof pictures of Cat Pass season 2 (issue 4927)
- At 64fd82dd: Moonbeam, Rainbow and Starry Night, all 3 PASS at full size, 96, 48 and 24 px and as silhouettes; the sums match the files.
- Still to do: the upload once PR 4932 and the lines are on main, then the ids in `Icons.luau`.

## 2026-12-29: the Extra Worker's Shop picture, drawn again (issue 5175)
- `CleanACat_UI_ShopCard_ExtraWorker.png` at 23db8749: PASS at full size, 96, 48 and 24 px and as a silhouette; sum d1822046 matches the file. A dressed bust in long sleeves, hair low at the side, no hands, no blush, only the "+1" badge.
- Still to do: its thread uploads it once the line is on main, then the new id in `Icons.luau`.

## 2026-12-29: the Achievements tab's trophy (issue 5174)
- `CleanACat_Icon_Hud_Trophy.png` on branch claude/project-thread-ny21hc: PASS at full size, 96, 48 and 24 px and as a silhouette; sum 5010b750 matches the file. A wide gold cup with two handles and a white star on a pink base; it reads as a cup at 24 px.
- Still to do: its thread uploads it once the line is on main, then the id in `Icons.luau`.

## 2026-12-29: PR 5235, close-ups for the Shop's Looks packs (issue 5178)
- At a30dfcea: Adventure, Dreamy and Stylish PASS at full size, 96, 48 and 24 px; the sums match the files.
- Royal FAILS: from this side the gold heart under the chin loses its point and is two round balls side by side. It comes back with the heart readable, or without the pendant.

## 2026-12-29: 11 Cat Pass pictures of season 1 (issue 5177)
- On branch claude/project-thread-ms5rww at 597fdf9b: the Pompom portrait and ten previews, all 11 PASS at full size, 96, 48 and 24 px and the portrait as a silhouette; the sums match the files.
- Still to do: its thread uploads them, then the ids. Season 2's six paid prizes come as a second set.

## 2026-12-29: PR 5242, 12 wallpaper tiles (issue 5199)
- At 9da5b130: Theme and Roof for Hearts, Clouds, Daisies, Checkers, Fish and RainbowStripes, all 12 PASS at full size, 96, 48 and 24 px and as silhouettes; the sums match the files.
- Still to do: the upload once PR 5242 and the lines are on main, then the ids in `Icons.luau`.

## 2026-12-29: 7 Cat Pass pictures of season 2 (issue 5177)
- On branch claude/project-thread-ms5rww at 712cbb3f: the Snooze portrait and six previews (Rainbow, RainbowCloud, Snooze, StarShades, StargazerHat, StarryNight), all 7 PASS at full size, 96, 48 and 24 px and the portrait as a silhouette; the sums match the files. The 11 of season 1 are the same files as before.
- Still to do: its thread uploads all 18, then the ids.

## 2026-12-29: Royal close-up and the pearl collar's new icon (issues 5178, 5248)

PASS, both files of PR 5267 at 90e68994. Looked at full, 96, 48 and 24 px, the collar also as a black shape. The gold heart was two round balls before; now its point shows, also at 48 px. The close-up is the pet's head with the crown on orange rays. No hand, word, money sign or long rounded shape.

## 2026-12-30: the white pointer and the First Update event card (issues 5362, 5345)
- `CleanACat_Icon_Hud_PointerWhite.png` on branch claude/project-thread-xclb76 at ff94d9e5: PASS. The HUD's own arrow in white with a dark rim, looked at in full, 72, 48 and 24 px and as a black shape; the sum matches the file. Still to do: its thread uploads it, then the id.
- `CleanACat_Event_FirstUpdate.png` of PR 5363: PASS at sha256 8d7ab56c. Three of the game's cats and the event's name. It goes on the event page by hand, so it has no line in the allow list.
