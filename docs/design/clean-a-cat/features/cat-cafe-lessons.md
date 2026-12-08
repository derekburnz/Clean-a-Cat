# What Clean a Cat takes from Catch a Cat Cafe

Design-Agent, 2026-12-08. Derek asked: "do a deep dive into catch a cat cafe game and library repo and see where we can improve in our game and make those things into issues and go with your recommendations". Read: the Cat-Cafe repo's design docs, growth stats, server services and the Cat-cafe-library (its Christmas specs and handoff). Catch a Cat Cafe is Derek's own game, so its designs and code may be reused; names and art stay ours.

## The main lesson
Catch a Cat Cafe's players liked a session (average playtime at the 97th percentile) and did not come back: day 1 return 3.55 percent, day 7 0 percent (its come-back-tomorrow.md). So the biggest gains are reasons to return tomorrow and a town that feels alive, not more systems inside a session.

## Already in Clean a Cat
Daily check in with no streak (`checkinCard`), quests, away coins, session recap, friend bonus and invites, live and day events, codes (store-tabs.md), the ideas board (street-board.md), the treats board (treats-board.md), the store with picture tabs, outfits and spa themes (`passWear`).

## Taken now, one issue each
| Issue | What | From |
|---|---|---|
| #2047, #2048 | Town ring round Bubble Square with a map and one tap travel | town-layout-v3.md (Town Square), fast travel |
| #2049 | Leaderboards with a crown | leaderboards.md |
| #2050 | Travelling Stall, limited per player | mystery-market.md |
| #2051 to #2053 | Winter Bells Christmas event | christmas-2026-12-12 (Snowglobe Village, its gift stall in a currency earned by play) |
| #2054 | Badges in order | badges-order.md |
| #2055 | A gift for the second day and a Tomorrow card | come-back-tomorrow.md |
| #2056 | A shown lucky counter on crates | luck-and-rare-moments.md (the pity cat) |
| #2057 | Rare moments shared across servers | common-features.md row 20 |
| #2058 | Free private servers (Derek's setting) | common-features.md row 18 |
| #2059 | Help a friend's spa | playing-together.md |
| #2060 | Playtime gift ladder from minute 0 | retention-ideas.md idea 1 |

See also [cat-cafe-stations.md](cat-cafe-stations.md) for stations, stands and models (issue 2334).

## Not taken, and why
- Trading (TradeService): would change the maturity questionnaire and needs scam guards; not for a young audience before launch.
- An advent calendar with 24 doors: Winter Bells' daily gift and presents do the same job with less to build.
- Tackles and a catching race: Clean a Cat has no catching areas.
- A daily spin wheel: random rewards each day add another chance list for little gain over the check in.
- Golden and rainbow coats: cat variants (#1887) and new coats (#1770) cover it.

Template: no.
