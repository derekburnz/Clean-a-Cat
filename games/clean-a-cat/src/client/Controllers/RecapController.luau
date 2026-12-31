--!strict
-- RecapController: shows the recap card (UI/Recap, switch recapCard, #224) after a customer's cat goes home.
-- ScrubController holds the next cat until the card closes, so the card is a natural place to stop: the player
-- taps Next cat (or the X) and only then does the next customer's cat come. It fires no remotes itself; closing
-- the card runs ScrubController's nextCat, which asks the server. Suds's help bubbles that are due show first, with
-- the tub still empty (BubbleController.afterRecap, switch sudsBubble), and the next cat comes once they go. Closing
-- With nextCatCarry on (issue 3127) closing a customer's card also walks the player to the next cat, takes it and
-- walks them back to their tub (CarryController.fetchNext); a move of their own hands control back. Closing
-- Suds's naming card also takes the opening's close-up wash view back to the player (OpeningController.leaveWash).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CheckinRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CheckinRules"))
local GoAffordRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GoAffordRules"))
local GuideRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GuideRules"))
local GuideViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GuideViewRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local RecapClaimRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RecapClaimRules"))
local RecapHireRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RecapHireRules"))
local ShampooGoalRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShampooGoalRules"))
local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Signal"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashUiFixesRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashUiFixesRules"))
local WorkerRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WorkerRules"))

-- (issue 1227, Derek 2026-11-30: "after washing suds he should instantly go to his cat bed") With it on, closing
-- Suds's naming card asks for the next cat at once, which sends Suds home to his bed (MascotService) and lets the first
-- customer walk in; his bubbles show after, between washes, once their moment comes (the cat at the door).
local SUDS_HOME_FLAG = "sudsHome"

-- (issue 1292) Sync's dev check: on 2 of 4 photos the recap card was up 1.5 to 1.7 s into the slow
-- Polaroid print and hid most of it. So the card waits until the print is out (PhotoFx.left), at
-- most PRINT_WAIT seconds, and the whole print shows. A card that then fails to show still sends the next cat.
local PRINT_WAIT = 3.2 -- seconds, the same cap as BubbleWipe.MAX_HOLD
local PhotoFx = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PhotoFx"))

-- (switch bellWait, issue 3507) the bells "+N" chip waits while this recap is on its way, then until it closes
local BellWaitRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BellWaitRules"))

-- (switch claimCoins, issue 3770) Claim! sends the card's coins flying into the coin pill, which holds them back
-- from the moment the recap arrives
local ClaimCoins = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("ClaimCoins"))
local ClaimCoinsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ClaimCoinsRules"))

local RecapController = {}

-- (issue 2155) Fires each time the player closes a recap card, for wash_v2's recap_closed (FunnelController). Its argument:
-- whether it was Suds's own card, not a paid customer's (tomorrowSoon, issue 5298).
RecapController.closed = Signal.new() :: Signal.Signal<boolean>

-- (issue 3879) os.clock() until which a handed over recap waits for the photo print
local comingUntil = -math.huge

local scrub: any = nil
local bubbles: any = nil
local opening: any = nil
local carry: any = nil
local guideWay: any = nil
local helpers: any = nil
local supplies: any = nil -- SupplyController: (recapShampoo) the pack bought from the card

-- (switch recapClaim, issue 3333) The player's goal as the goal card shows it, read from the server's attributes.
local function goalNow(): GuideViewRules.Line?
	if not LiveFlags.isOn(GuideRules.FLAG) then
		return nil
	end
	local player = Players.LocalPlayer
	return GuideViewRules.line(
		player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		player:GetAttribute(GuideRules.COUNT_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.SMALL_FLAG),
		player:GetAttribute(GuideRules.READY_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.LEVELS_FLAG),
		nil,
		nil,
		nil,
		LiveFlags.isOn(GuideRules.END_FLAG) -- goalEnd: Claim! leads nowhere past the fixed goals (issue 3734)
	)
end

local function neverShort(_kind: string, _id: string): boolean
	return false -- a hire step's target is a helper, never a Build row
end

-- (switch recapHire, issue 5168) The quest's own button on the card now: "Hire Jo!", (recapDaily, issue 5354) "Daily
-- gift!" while one can be claimed, or none. (recapHireNow) Second, the price "Hire Jo!" names and a tap pays.
local function questWay(): (RecapHireRules.Way?, number?)
	local player = Players.LocalPlayer
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	local id = if step then step.id else nil
	local function attribute(name: string): unknown
		return player:GetAttribute(name)
	end
	local way = RecapHireRules.wanted(
		id,
		attribute(GuideRules.READY_ATTRIBUTE),
		GoAffordRules.waits(id, attribute, neverShort, LiveFlags.isOn)
			or (id == RecapHireRules.DAILY.step and attribute(CheckinRules.READY_ATTRIBUTE) == nil),
		LiveFlags.isOn
	)
	if way == RecapHireRules.SHAMPOO then
		if not RecapHireRules.canBuy(attribute, LiveFlags.isOn) then
			return nil, nil
		end
		return way,
			RecapHireRules.price(
				way,
				ShampooGoalRules.priceFor(attribute, LiveFlags.isOn),
				LiveFlags.isOn
			)
	end
	local cost = WorkerRules.priceOf(RecapHireRules.WORKER, LiveFlags.isOn)
	return way, RecapHireRules.price(way, cost, LiveFlags.isOn)
end

-- (issue 3879) True while a wash's recap waits for its photo print: the card is on its way.
function RecapController.coming(): boolean
	return os.clock() < comingUntil
end

function RecapController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	bubbles = controllers.BubbleController
	opening = controllers.OpeningController
	carry = controllers.CarryController
	guideWay = controllers.GuideController
	helpers = controllers.HelpersController
	supplies = controllers.SupplyController
end

local function show(recap: any, nextCat: () -> ())
	UI.showRecap(recap, function(how: string?, pick: { place: number, cat: string }?)
		RecapController.closed:Fire(recap.mascot == true)
		UI.recapClosed(recap.mascot == true) -- (hudStaged, issue 3838) the HUD's staged arrival
		-- (switch recapPickWide, issue 3212) the bubbles hear of every card closing at once: a customer's is a finished
		-- wash, and Suds's naming card brings his tub guide now, not after the view's ease and the cat's walk in
		if bubbles then
			bubbles.recapClosed(recap.mascot == true)
		end
		-- (switch nextCatCarry, issue 3127) Next cat on a customer's recap also fetches the next cat to the tub
		-- (CarryController); CarryController checks the switch. Not on Suds's naming card. (washUiFixes, issue 3166)
		-- the X only closes: the tub stays empty and the player takes any counter cat themselves.
		local pays = RecapHireRules.paid(how) -- (recapHireNow, recapShampoo) a button that names the price
		local opens = RecapHireRules.opens(how)
		local fetches = WashUiFixesRules.fetches(how, LiveFlags.isOn(WashUiFixesRules.FLAG))
		-- (switch recapPick, issue 3195) a tap on a waiting cat's face: the same fetch, to that cat's place
		-- (switch recapClaim, issue 3333) Claim! only closes the card: no walk. A face tap still fetches that cat.
		fetches = RecapClaimRules.fetches(how, fetches) and opens == nil and pays == nil
		if carry and not recap.mascot and fetches then
			carry.fetchNext(pick)
		end
		-- (recapClaim) a wash goal: the goal Go's own marker over the next cat, as a tap on Go shows it
		local goal = goalNow()
		if
			guideWay
			and goal
			and not recap.mascot
			and RecapClaimRules.points(how, goal, LiveFlags.isOn(RecapClaimRules.POINT_NEEDS))
		then
			guideWay.go(goal.id)
		end
		local function onward()
			if bubbles then
				bubbles.afterRecap(nextCat)
			else
				nextCat()
			end
		end
		-- "Open the spa!" on Suds's naming card: the close-up wash view eases back to the player, and Suds's
		-- bubbles and the first customer wait for the ease (Sync-Agent's run on 507cdce: the next cat's view
		-- cut in 20 ms after the ease began)
		if recap.mascot and LiveFlags.isOn(SUDS_HOME_FLAG) then
			local function home()
				nextCat()
				if bubbles then
					bubbles.afterRecap(function() end) -- whatever is due now; the rest come by themselves
				end
			end
			if opening then
				opening.leaveWash(home, true)
			else
				home()
			end
		elseif recap.mascot and opening then
			opening.leaveWash(onward, true)
		else
			onward()
		end
		-- (recapHire, recapDaily) the player's own tap on the quest's button: its window, with the guide's arrow inside
		if opens then
			UI.open(opens)
		elseif pays == RecapHireRules.JO and helpers then
			helpers.hire(RecapHireRules.WORKER, RecapHireRules.PLACE)
		elseif pays == RecapHireRules.SHAMPOO and supplies then
			supplies.buy(ShampooGoalRules.ITEM, RecapHireRules.PLACE)
		end
	end)
end

function RecapController.Start()
	if carry then
		UI.setRecapPickReady(carry.pickReady) -- (recapPick) only a cat out of its crate gets a face
	end
	UI.setRecapHire(questWay)
	ClaimCoins.start(UI, function(): boolean
		return ClaimCoinsRules.on(LiveFlags.isOn)
	end)
	if scrub then
		scrub.setRecapHandler(function(recap, nextCat: () -> ())
			local wait = math.min(PhotoFx.left(), PRINT_WAIT) -- 0 when no print plays
			ClaimCoins.recapComing(recap, wait) -- (claimCoins) the pill holds the card's coins until Claim!
			if LiveFlags.isOn(BellWaitRules.FLAG) then
				require(
					script.Parent.Parent
						:WaitForChild("UI")
						:WaitForChild("HUD")
						:WaitForChild("BellPill")
				).recapComing(wait + BellWaitRules.DUE)
			end
			if wait > 0 then
				comingUntil = os.clock() + wait + 0.5 -- a card that never shows holds nothing for long
				task.delay(wait, function()
					local failure = ""
					local ok = xpcall(show, function(err: unknown)
						failure = tostring(err)
					end, recap, nextCat)
					if not ok then
						warn(
							`RecapController: the recap card failed to show after the print, next cat now: {failure}`
						)
						nextCat()
					end
				end)
				return
			end
			show(recap, nextCat)
		end)
	end
end

return RecapController
