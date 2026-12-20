---
name: street-budget
description: Street part count vs the 8,000 budget (issues 3644, 3652, 3653): history, causes, traps
---
- History, publish and nightly logs: 5,488 on 12-08, 8,137 on 12-10 (Winter Bells town layer CleanACat_Area_TownWinter, 1,878 parts, on until 2027-01-04), 8,097 from 12-14, 8,073 on 12-20. The spa, hotel and stand models of 12-19/20 did not push it over.
- Issue 3652 (PR after 3648): string light and garland cords use half as many pieces as bulbs (winter_kit.swag / xmas._swag `pieces=`), so TownWinter has 1,698 parts and the street about 7,893. Renders before and after match (shared folder work/3652-winter-trim/).
- Trap: with localCustomers on, each device builds the customers, so the server count says "six customers: 0 at the doors" and leaves them out. Phones draw more than the number. Tools issue 3653 covers this.
- Trap (issue 3644, PR 3648): a Roblox 503 page in place of the printed lines made a grep with no match fail the report step under bash -e and block a dev publish.
