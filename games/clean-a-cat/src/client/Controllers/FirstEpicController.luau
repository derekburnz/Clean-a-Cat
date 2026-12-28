--!strict
-- FirstEpicController: the moment of a new player's first customer cat, an Epic (switch firstEpic, issue 4732;
-- FirstEpicRules has the rules). As the cat can be taken (out of its crate, Suds's wash and card over) it glows once
-- in the Epic lilac with three small sparkles and the special visitor's chime, then sparkles softly until it is taken,
-- so the player sees from the tub which cat is special. Its face in the lilac ring over the counter is the usual tag
-- (CounterCardController). No card, no camera move, nothing to press.
-- Reduced Motion: the glow only appears and goes. Less sparkle: the first sparkle and no more.
-- It runs only while that cat waits; a save past its first customer never starts it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FirstEpicRules = require(Shared:WaitForChild("FirstEpicRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Effects = require(Client:WaitForChild("Effects"))
local Kit = require(Client:WaitForChild("UI"):WaitForChild("Kit"))
local VisitorArrival = require(Client:WaitForChild("Effects"):WaitForChild("VisitorArrival"))

local FirstEpicController = {}

local player = Players.LocalPlayer
local carry: any = nil
local running = false
local greeted = false -- the glow played this visit

local function waits(): boolean
	return player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR
		and FirstEpicRules.isCat(
			LiveFlags.isOn(FirstEpicRules.FLAG),
			player:GetAttribute(FirstEpicRules.ATTRIBUTE),
			player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
		)
end

local function sparkle(at: Vector3)
	Effects.burst(
		"revealSparkle",
		at + Vector3.new(0, FirstEpicRules.UP, 0),
		Kit.RARITY[FirstEpicRules.RARITY]
	)
end

local function greet(at: Vector3)
	local cat: Model? = carry.takeCat()
	if cat then
		VisitorArrival.glow(cat, Kit.RARITY[FirstEpicRules.RARITY])
	end
	local from: Instance? = if cat then cat.PrimaryPart else nil
	Audio.play("visitorChime", { at = from })
	local beats: { number } = if Effects.lessSparkle() then { 0 } else VisitorArrival.SPARKLE_BEATS
	for _, after in beats do
		task.delay(after, sparkle, at)
	end
end

local function run()
	local nextSparkle = 0
	while waits() do
		-- nil while the cat is in its crate, and while the player walks up to take it
		local at: Vector3? = carry.takePoint(true)
		local now = os.clock()
		if at and not greeted then
			greeted = true
			nextSparkle = now + FirstEpicRules.SPARKLE_EVERY
			greet(at)
		elseif at and now >= nextSparkle and not Effects.lessSparkle() then
			nextSparkle = now + FirstEpicRules.SPARKLE_EVERY
			sparkle(at)
		end
		task.wait(FirstEpicRules.LOOK_EVERY)
	end
	running = false
end

local function refresh()
	if not running and waits() then
		running = true
		task.spawn(run)
	end
end

function FirstEpicController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
end

function FirstEpicController.Start()
	for _, name in { CarryRules.ATTRIBUTE, CarryRules.KIND_ATTRIBUTE, FirstEpicRules.ATTRIBUTE } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return FirstEpicController
