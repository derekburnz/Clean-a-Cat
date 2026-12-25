---
name: street-budget
description: Street part count vs the 8,000 budget (issues 3644, 3652, 3653, 3913): history, causes, traps
---
- History, publish and nightly logs: 5,488 on 12-08, 8,137 on 12-10 (Winter Bells town layer CleanACat_Area_TownWinter, 1,878 parts, on until 2027-01-04), 8,097 from 12-14, 8,073 on 12-20. The spa, hotel and stand models of 12-19/20 did not push it over.
- Issue 3652 (PR after 3648): string light and garland cords use half as many pieces as bulbs (winter_kit.swag / xmas._swag `pieces=`), so TownWinter has 1,698 parts and the street about 7,893. Renders before and after match (shared folder work/3652-winter-trim/).
- Trap: with localCustomers on, each device builds the customers, so the server count left them out until issue 3653 fixed the count.
- Trap (issue 3644, PR 3648): a Roblox 503 page in place of the printed lines made a grep with no match fail the report step under bash -e and block a dev publish.
- 2026-12-22, live 103 and 104: 9,199 with customers counted again (customers 1,552, Town 1,784, TownWinter 1,686, rest mostly six spa plots). Over the 9,000 fail line.
- Issue 3913 (PR 3958, 2026-12-22): 1,255 parts off. Dev publish run 51100461899 read 7,976 (customers 1,488, everything else 6,488); the customers are random, so it moves by some tens between runs and may touch 8,000 by chance. 833 are year-round. The fountain (224) goes to ServerStorage while the winter tree covers it (SpaLayout.WINTER_COVERED, PlotService). Margin is only about 24, so any new piece on a plot (times six) can push it over again until 2027-01-04; then it falls to about 6,680. Renders: shared folder work/3913-street-trim/.
- Cuts left if needed: tier 2 of the snow banks (24), wall lintels (12), wreath blocks (24), builder's overall straps (12). Dirty cats and customer figures have nothing worth cutting without a changed look.
