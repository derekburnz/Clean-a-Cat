--!strict
-- passPanel (issue 4751; Derek 2026-12-27: "the part where it sells it on the left with an image and the buy premium
-- (paid track in our case) very visible"): a tall panel at the CatPass window's left, in view while the levels scroll:
-- the paid track's best prize in front of light rays and one big gold price button. It takes the place of the unlock
-- banner (passBanner), so the price shows once, and Claim all moves to the row beside the level. After the buy the
-- panel shows the next paid prize and no price. Read by UI/PassPanel and UI/CatPassWindow, rules in
-- shared/PassPanelRules. Looks only: no remote, save or price change.
return { default = "off" }
