--!strict
-- hudStaged (issue 3838, from the first minute pass on a Galaxy A06, report docs/playtests/2026-12-first-minute-android.md
-- finding 3): in the session a new player opens the spa, the HUD buttons arrive one at a time after "Open the spa!"
-- instead of all in one second, and the 2x money and Starter Pack buttons wait until the first customer's cat is
-- washed. Read by HUD/SideButtons through shared/HudStagedRules; RecapController says when a card closes. Client only,
-- first session: never on live without Derek's word.
return { default = "off" }
