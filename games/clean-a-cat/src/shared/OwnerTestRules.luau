--!strict
-- OwnerTestRules: owner test mode (switch ownerTest, issue 1397). Purchases can't be checked in a local place (no
-- purchase prompt) and test purchases on dev need a person in Studio, so #1236 waited. In this mode a tester's Buy
-- runs the product's normal grant at once, with no Roblox prompt and no Robux:
--   - a developer product (PurchaseService) gets a TEST receipt (TEST_PREFIX ..), which is never stored in the save,
--     so a real receipt can never be mistaken for one;
--   - a game pass (PassService) counts for this session only and is never written to the save;
--   - the player sees a notice that starts with TEST and says no Robux was spent;
--   - nothing is sent to purchase analytics.
-- Who: anyone in Studio (no Robux exists there), or the owner of the game's Roblox group (rank OWNER_RANK) on the dev
-- experience. Never on live, whatever the rank: that would need Derek's word and a change here. The server decides
-- (OwnerTestService) and nothing comes from the client; no user ids are listed, since this repo is public.
-- Paid random items go through the same screens, so their odds still show before the Buy (rule 9). Pure, so
-- tests/specs/OwnerTestRules.spec.luau covers it.

local OwnerTestRules = {}

OwnerTestRules.FLAG = "ownerTest"
OwnerTestRules.ATTRIBUTE = "OwnerTest" -- Player attribute: true while this player's Buy is a test
OwnerTestRules.OWNER_RANK = 255 -- a Roblox group's owner rank
OwnerTestRules.TEST_PREFIX = "TEST-"

-- Whether a player may test: Studio, or the group's owner on the dev experience. Never anywhere else.
function OwnerTestRules.allowed(
	gameId: number,
	devGameId: number,
	isStudio: boolean,
	rank: number
): boolean
	if isStudio then
		return true
	end
	return devGameId ~= 0 and gameId == devGameId and rank >= OwnerTestRules.OWNER_RANK
end

-- Whether a receipt id is a test one (never stored, never counted as a real purchase).
function OwnerTestRules.isTest(purchaseId: unknown): boolean
	return type(purchaseId) == "string"
		and string.sub(purchaseId, 1, #OwnerTestRules.TEST_PREFIX) == OwnerTestRules.TEST_PREFIX
end

-- The receipt a test grant hands the product's grant function, shaped like Roblox's.
function OwnerTestRules.receipt(userId: number, productId: number, count: number): { [string]: any }
	return {
		PlayerId = userId,
		ProductId = productId,
		PurchaseId = `{OwnerTestRules.TEST_PREFIX}{userId}-{count}`,
		CurrencySpent = 0,
		CurrencyType = "Robux",
		PlaceIdWherePurchased = 0,
	}
end

-- The notice after a test grant.
function OwnerTestRules.notice(name: string): string
	return `TEST: {name} given. No Robux spent.`
end

return table.freeze(OwnerTestRules)
