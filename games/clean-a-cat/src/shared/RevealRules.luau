--!strict
-- RevealRules: the pet reveal card after a cat crate opens (issue 1748, switch petCard). Derek, 2026-12-04: "have a
-- better finishing animation of getting a pet from a cat crate make it flashy". The card in the middle shows the
-- rarity big in its colour ("EPIC!"), the pet's picture, its name, what it gives and a green "Nice!" button. It is a
-- celebration only (rule 10): nothing on it buys, asks for another crate or counts down. The odds stay on the crate
-- window before opening (rule 9). Motion-FX's revealFx adds the blur and confetti as the roll lands.
--
-- The server's notice after an opening says "You got Clover! Common, +5% on your tips" (PetService). The card waits
-- for the side scrolling roll (petRoll) to finish, so it is never hidden under the roll, and it stays until tapped.
--
--   RevealRules.cardOf(text, rarityOf) -> Card?   the card's words for a crate pet notice, else nil
--   RevealRules.word(rarity) -> string             the big rarity word ("EPIC!")
local RevealRules = {}

RevealRules.FLAG = "petCard"
RevealRules.WAIT_MAX = 8 -- seconds at most the card waits for the roll; the roll itself takes about 3.3

export type Card = { name: string, rarity: string, more: string }

-- The card's words for the notice `text`, or nil when it is not a crate pet's notice. `rarityOf(name)` is the pet's
-- rarity (CrateRules.rarityOf): the notice must name a pet and that pet's own rarity, so no other notice that happens
-- to start "You got" turns into a pet card.
function RevealRules.cardOf(text: string, rarityOf: (name: string) -> string?): Card?
	local name, rarity, more = string.match(text, "^You got (.-)! (%a+), (.+)$")
	if name == nil or rarity == nil or more == nil or name == "" then
		return nil
	end
	if rarityOf(name) ~= rarity then
		return nil
	end
	return { name = name, rarity = rarity, more = more }
end

function RevealRules.word(rarity: string): string
	return string.upper(rarity) .. "!"
end

return table.freeze(RevealRules)
