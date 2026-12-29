--!strict
-- AskRules: the first session's ask queue (issue 522, switch askQueue). Everything that asks something of the player
-- outside the wash goes through one queue, so nothing piles up on the screen (the owner's words: "make sure they
-- don't appear all at same time and overload a player"):
--   - one ask at a time, and at least GAP seconds from the end of one to the start of the next;
--   - an ask that comes due waits (never dropped) until the screen is free; AskController decides "free" (no wash, no
--     recap, no window, no tutorial step);
--   - when two wait, the one first in IDS goes first;
--   - a "no" is final for the visit: the same ask is not wanted again until the next join;
--   - a QUIET ask (the starter button's bob) only needs a free screen and nothing else shown: it neither waits for
--     the gap nor starts it, and it ends the moment it shows.
-- Pure, so tests/specs/AskRules.spec.luau covers it; AskController holds one Queue for the session.

local AskRules = {}

AskRules.FLAG = "askQueue"
AskRules.GAP = 60 -- seconds from the end of one ask to the start of the next
-- Switch askCalm (issue 1814, Sync's fresh-save run of 2026-12-06: six hint bubbles in the first 7 minutes, 60 to 90 s
-- apart): the asks stand at least two minutes apart. They still wait for a free screen, so none shows mid-wash.
AskRules.CALM_FLAG = "askCalm"
AskRules.CALM_GAP = 120

-- The gap in force: CALM_GAP with askCalm on (`calm`), else GAP.
function AskRules.gap(calm: boolean?): number
	return if calm then AskRules.CALM_GAP else AskRules.GAP
end

AskRules.MAX_SHOWN = 180 -- seconds an ask may stay up without done(); after that the queue moves on

-- Every ask, first served first when two wait.
AskRules.IDS = table.freeze({
	"tips", -- "Turn off tips?", once after 5 washes (TipsOfferRules, switch tipsOffer, issue 5194)
	"notify", -- the notification ask
	"checkin", -- the check in card
	"gift", -- the gift stand's ask
	"favourite", -- the favourite ask
	"likeAsk", -- the like ask after a good moment (LikeAskRules, switch likeAsk)
	"likeAskPurchase", -- the like ask PURCHASE_DELAY seconds after a completed purchase (own id, so reads split)
	"likeHowTo", -- the like how-to on the gift card after Like is tapped (LikeHowToRules, switch likeHowTo, issue 869)
	"bubble", -- Suds's help bubble, except the opening's own (BubbleRules.OPENING)
	"menu_index", -- each new HUD button with its tip
	"menu_quests",
	"menu_helpers",
	"menu_build",
	"tomorrow", -- the Tomorrow card, once in the first session (ReturnGiftRules, switch returnGift, issue 2055)
	"starterButton", -- the starter pack button's bob (quiet)
}) :: { string }

AskRules.QUIET = table.freeze({ starterButton = true }) :: { [string]: boolean }

export type Answer = "yes" | "no" | "closed"

export type Queue = {
	waiting: { [string]: number }, -- id -> when it was first wanted
	shown: string?, -- the ask up now
	shownAt: number,
	lastEnd: number, -- when the last (not quiet) ask ended
	refused: { [string]: boolean }, -- said no this visit
}

function AskRules.new(): Queue
	return { waiting = {}, shown = nil, shownAt = 0, lastEnd = -math.huge, refused = {} }
end

function AskRules.known(id: string): boolean
	return table.find(AskRules.IDS, id) ~= nil
end

-- Puts `id` in the line. False when it is unknown, refused this visit or up now; wanting it again keeps its place.
function AskRules.want(queue: Queue, id: string, now: number): boolean
	if not AskRules.known(id) or queue.refused[id] or queue.shown == id then
		return false
	end
	if queue.waiting[id] == nil then
		queue.waiting[id] = now
	end
	return true
end

-- Takes `id` out of the line (its reason went away, say the card was claimed from its button).
function AskRules.drop(queue: Queue, id: string)
	queue.waiting[id] = nil
end

-- The ask to show now, or nil, given whether the screen is free. The pick is taken out of the line; a non quiet pick
-- becomes queue.shown until done().
function AskRules.pick(queue: Queue, now: number, free: boolean, calm: boolean?): string?
	if queue.shown ~= nil or not free then
		return nil
	end
	local gapOver = now - queue.lastEnd >= AskRules.gap(calm)
	for _, id in AskRules.IDS do
		if queue.waiting[id] == nil then
			continue
		end
		local quiet = AskRules.QUIET[id] == true
		if quiet or gapOver then
			queue.waiting[id] = nil
			if not quiet then
				queue.shown = id
				queue.shownAt = now
			end
			return id
		end
	end
	return nil
end

-- `id` was answered or closed. A "no" is final for the visit. False when `id` was not up.
function AskRules.done(queue: Queue, id: string, answer: Answer, now: number): boolean
	if answer == "no" then
		queue.refused[id] = true
		queue.waiting[id] = nil
	end
	if queue.shown ~= id then
		return false
	end
	queue.shown = nil
	queue.lastEnd = now
	return true
end

-- Shows `id` at once if nothing is up and the gap is over (a moment that cannot wait, like a recap card closing with
-- the next cat on hold): true and `id` is up until done(). False when it is unknown, refused or must wait.
function AskRules.takeNow(queue: Queue, id: string, now: number, calm: boolean?): boolean
	if not AskRules.known(id) or queue.refused[id] or queue.shown ~= nil then
		return false
	end
	local quiet = AskRules.QUIET[id] == true
	if not quiet and now - queue.lastEnd < AskRules.gap(calm) then
		return false
	end
	queue.waiting[id] = nil
	if not quiet then
		queue.shown = id
		queue.shownAt = now
	end
	return true
end

-- `id` came up but had nothing to show after all (its reason went away while it waited): it is no longer up, and the
-- gap does not start. False when `id` was not up.
function AskRules.skip(queue: Queue, id: string): boolean
	if queue.shown ~= id then
		return false
	end
	queue.shown = nil
	return true
end

-- True when the ask up now has been up longer than MAX_SHOWN (its done() never came).
function AskRules.stale(queue: Queue, now: number): boolean
	return queue.shown ~= nil and now - queue.shownAt >= AskRules.MAX_SHOWN
end

return table.freeze(AskRules)
