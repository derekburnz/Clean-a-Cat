# Skill tree: does it fit, and what it would be

Issue 1573. Design-Agent. This is the design answer; no build is asked for before launch.

Derek's words (2026-12-03):
> skill tree might be interesting but maybe lets focus on finishing game for release for now

## The answer
Not as a new system. Clean a Cat already has three places where a player buys small permanent boosts: the build lines (`buildLines`, `spaTiers`), pet perks and the Cat Index bonuses. They share caps (rare cats +20 percent, patience +25 percent, faster wash +20 percent, faster helpers +20 percent). A fourth system would either break those caps or have nothing left to give.

What a skill tree does well is show a path: where am I, what comes next, what is far away. So the fit is a view, not a system.

## What to build after launch, if the soft launch says players want more goals
A "Spa map" page in the Build window: the build lines drawn as branches from the spa in the middle.

- Branches are the lines that exist: Tubs, Counter, Seats, Rinser, Tub look, Sign, Decor, Rooms. Each step is a round picture; built ones are lit, the next one glows, later ones are dark with their tier badge.
- A tap on a step opens that row in the Build window. Nothing is bought on the map itself, so there is one place to buy and one set of server checks.
- The three tier ups sit on the trunk, so a child sees that a tier opens the branches above it.
- Pictures and digits only. No points, no respec, no second currency.

## Why not a real tree with its own points
- A second currency for a young audience is one more thing to explain, and Robux sold points would need the monetization review.
- The caps leave little room: every boost a tree could give is already given by a build, a pet or the Index.
- Cost: a new save field, a server service, a window and balance work, about three pull requests. The map is one client pull request with no save change.

## Cost of the map
One client pull request (Gameplay-Engineer or UI helper): a page in `UI/BuildWindow`, a rules module that lays the lines out as branches, gate scenes on three sizes. No server change. Switch `spaMap`, off by default.

## Decision
The idea is answered and this issue closes. If Derek wants the map after the soft launch numbers, a new issue is opened for `spaMap` from this page.

Template: no.
