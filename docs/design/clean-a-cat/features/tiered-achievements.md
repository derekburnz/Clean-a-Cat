# Tiered achievements and titles (2026-12-08, gameplay task thread, status: built behind two switches)

Issue 2184. Derek, 2026-12-08: "They had achievements that basically were ongoing, repeatable quests that got harder each time, and we can make these give pass XP and rewards too." Then, with two reference pictures (shared folder `references/town-circle-2026-12-08/` ref-21 and ref-22): "have like a title that gives you buffs when worn, and then also achievements that can progress throughout."

**Hook:** every wash, coin and crate moves a bar that never runs out, and the big tiers give you a title on your spa sign that makes your spa better.

## Research
- The Cat Cafe repo is not open to cloud threads, so this is designed from our own quest book (`QuestRules`), CatPass points (`CatPassRules`) and badges (`Badges`), plus the common simulator pattern: tracks named I, II, III and on with targets that rise each tier (Pet Simulator 99's achievements list, for example "Hatch Eggs" tiers), and Derek's two reference pictures (a tier list on the right, titles with a passive and a worn bonus on the left).
- Badges stay one time profile awards. Quests and Next goals guide the first hour. Achievements are the long tail after it.

## Part 1: tracks and tiers (switch `achievements`)
Six tracks, each counting something the player already does. Counting is on the server, from the first join while the switch is on.

| Track | Picture | Counts | Listed tier targets | Needs switch |
|---|---|---|---|---|
| wash | sponge | customer cats washed by hand | 10, 25, 50, 100, 250, 500, 1000 | none |
| stars | star | great washes (3 stars or better, the quests' rule) | 5, 15, 40, 100, 250, 600 | none |
| coins | coins | coins earned in play (not bought, not these rewards) | 1k, 5k, 20k, 75k, 250k, 1M | none |
| crates | crate | crates opened | 3, 10, 25, 60, 150 | pets |
| dirty | mud | cats washed at dirt level 3 or 4 | 5, 15, 40, 100, 250 | dirtLevels |
| bows | bow | cats washed with a bow on | 10, 30, 75, 200, 500 | bowTiers |

After the listed tiers each tier doubles the target, up to tier 20. A track whose switch is off is not shown and counts nothing.

**Reward per tier (free things only):** tier n gives n x 100 coins, at most 1,500; every fifth tier also gives one normal crate (its chances show in the crate window before it is opened, as for every crate). A claim also adds CatPass paw points.

**CatPass check:** a new points source `achieve`, 20 points, one a day. Before it a full day was 160 points and a full week of weekly quests 300, so the fastest full pass took about 15 days. With it a full day is at most 180, so the fastest full pass takes about 13.5 days of the 31 day season. The spec's floor (level 30 on 15 of 28 days with the weekly quests) still holds and nobody can jump levels: at most 20 points a day come from here, whatever is claimed.

**When it opens:** the Trophies button (a crown, in the More tray) appears at 1 hour of play, the same way Quests appears at 6 minutes. Before that the counts run but nothing can be claimed, so no tier pays in the first hour (the overlap rule with the goals audit, issue 2182). With the switch `awardsEarly` (issue 4296, Derek 2026-12-24) they open just before Quests does, about 6 minutes in, so the Quests window always has its Awards tab and a reached tier can be claimed from then on.

**The card:** two columns of tiles, one per track. Each tile: the track's picture with the tier claimed in a gold circle, a green bar from the last tier to the next with "count / target" on it, and on the right a coin with the next reward's number (and a crate picture on every fifth tier). A reached tier turns the right side into a green Claim button with the coin (and crate) on it, and the tile gets a gold edge. A finished track shows a tick. The button gets a red "!" while a tier waits. No popup, no notice when a tier is reached; the claim shows "+N coins".

**Built in:** `shared/AchievementRules.luau` (pure, with `tests/specs/AchievementRules.spec.luau`), `server/Services/AchievementService.luau`, `client/Controllers/AchievementController.luau`, `client/UI/AchievementCard.luau`, the save field `achievements` (claim issue 2188), the remote `RequestAchievementClaim` (3 a second) and `Achievements`.

## Part 2: titles (switch `achievementTitles`, with `achievements`)
- Tiers 3, 5 and 7 of each track unlock a title (18 titles), named for the track, for example wash: Suds Helper, Suds Pro, Suds Legend.
- The title worn shows under the player's name on their spa's name sign; "no title" is the default.
- Owning a title gives a small passive bonus; wearing one gives a bigger one. Bonuses are the pet perks we already have, never coins: faster wash (sponge picture), patience (heart), rare cats (star) and faster helpers (helper). Each title shows its perk's picture and a "+N%" number, so it reads without words.
- Numbers to start: each owned title +1% of its perk; the worn title +3%, +5% or +8% (tier 3, 5, 7). Both add into the `PerkRules` totals under the existing caps that pets and the Cat Index share, so no stack can pass a cap.
- Titles by track (tier 3, 5, 7): wash Suds Helper, Suds Pro, Suds Legend (faster wash); stars Star Groomer, Star Stylist, Superstar (patience); coins Saver, Big Earner, Coin Royal (faster helpers); crates Crate Finder, Lucky Paws, Crate Master (rare cats); dirty Mud Buster, Mud Hero, Mud Legend (faster wash); bows Ribbon Fan, Bow Artist, Bow Star (patience). Bronze, silver and gold name colours.
- With every title owned and Suds Legend worn, faster wash is at most 13% from titles, patience 6%, rare cats and faster helpers 3% each, all then capped together with pets and the Cat Index (caps 20% to 25%).
- The card gets a strip above the tiles: one chip per title with its perk picture, name and "+N%" (the worn bonus). Owned ones are bright and a tap wears one (a tap on the worn one takes it off); locked ones are faded with a lock over the track's picture.
- The spa sign's bottom line ("Spa") shows the worn title in its colour instead.
- Save: `achievements.worn` (one title key) inside the same field. Remote `RequestWearTitle` (2 a second).
- Built in: `shared/TitleRules.luau` (with `tests/specs/TitleRules.spec.luau`), `AchievementService`, `PetService.perks`, `UI/AchievementCard`, `SpaSignController`.

## Risks and open questions
- The coins track counts every coin source except purchases and these rewards; if a later feature pays huge coin amounts, its tiers fill faster. The doubling keeps that bounded.
- Collection luck from cosmetics (issue 2191) may later read titles owned; left for that issue.
