--!strict
-- freePetCard: (issue 3599, Derek 2026-12-19: "the station/pet for it kind of sucks ... re-work that
-- area/menu") the free pet card (the Gift window) as two big gift cards side by side, drawn by UI/FreePetCard from
-- FreePetViewRules: gift 1 the gift crate filling its card with the pets that can come out and their chances and the
-- 150 coins chip, one Join button (Roblox's join prompt, then the server checks the group) that turns to Claim once
-- joined; gift 2 the playtime good crate with its 30 minute bar, locked with the gift crate's picture until gift 1,
-- then the minutes left, then Claim; each turns to a green Yours! once taken. Same remotes and listeners as the old
-- card (GiftCardController). Needs giftStand, pets, giftCrate, groupVerify, joinPromptCheck, giftFlow and freeRewards;
-- client only; off by default
return { default = "off" }
