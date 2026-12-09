--!strict
-- starterTriple: the Starter Pack gives 3x Coins in place of 2x Coins, still 199 Robux, once per player
-- (issue 2360, docs/growth/monetization-deep-dive.md section 4 pick 4). The pack's window shows the sum of the parts
-- as plain "Worth N Robux on their own", never struck through, and no SAVE tag (Review-QA on PR 2355). Read by
-- StarterRules.contents and StarterViewRules.plain. Go-live line: docs/growth/go-live/starterTriple.md.
return { default = "off" }
