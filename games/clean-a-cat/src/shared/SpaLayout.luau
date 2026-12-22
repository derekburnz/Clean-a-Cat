--!strict
-- SpaLayout: where each gameplay spot is (the tub, the spawn, the customer line, the window, the boards), on the
-- server and the client. While the street is placed (PlotService, behind the LiveFlags switch `spaPlot`), every
-- player has their own spa plot (#88): PLOT_COUNT plots side by side, the player's slot in the Player attribute
-- SLOT_ATTRIBUTE. A spot is then Model-Agent's Attachment of the same name in that player's plot, read as its
-- WorldCFrame. Otherwise it is the old placeholder room's spot, so turning the switch off gives back exactly the
-- world before the plot. On the client a spot is the local player's; the server passes the player it acts for.
--
-- Every spot faces the way the thing there faces: a model's front (-Z, its LookVector) points along the spot's
-- LookVector. Each spot is where the base of the thing there sits.
--
--   SpaLayout.spot(name, player?): CFrame        the spot in the world right now
--   SpaLayout.lineSpot(prefix, index, player?)   SpotQueue<index> or SpotWindow<index>; past the last one, the
--                                                line goes on
--   SpaLayout.onPlot(player?): boolean           is the player's plot placed?
--   SpaLayout.changed(fn)                        fn() when the local player's plot comes or goes (redraw)
--   SpaLayout.prop(name, player?): Model?        a fixed prop PlotService placed with the plot (PROPS), or nil
--   SpaLayout.station(id, player?): Model?       a built station in the player's plot (STATIONS), or nil
--   SpaLayout.slotSpot(name, slot): CFrame       a spot in plot `slot`, whoever has it (the server places with it)
--   SpaLayout.tubSpot(player?), slotTubSpot(slot) where the wash tub stands; with `spawnView` on it is turned to
--                                                face into the spa, where the player spawns (#169)
--   SpaLayout.spawnSpot(slot): CFrame            where a character in plot `slot` spawns (feet, facing)
--   SpaLayout.place(name, onPlot, slot?)         the pure part: (position, yaw) from the tables below; specs
--   SpaLayout.slotPivot(slot)                    where plot `slot`'s pivot goes on the street; specs
--   SpaLayout.slotFrame(slot)                    plot `slot`'s frame in the placed layout (townRing turns it)
--   SpaLayout.townAttachment(name)               an Attachment of the placed town ring, or nil
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(script.Parent.LiveFlags)

local SpaLayout = {}

SpaLayout.FLAG = "spaPlot"
SpaLayout.ASSET = "CleanACat_Area_SpaPlot" -- ReplicatedStorage.Assets.<ASSET>, placed in Workspace under this name
SpaLayout.PLACED_ATTRIBUTE = "SpaPlotPlaced" -- ReplicatedStorage attribute: true while the plot is in Workspace
-- Where the plot's pivot (the plot centre on the ground, street side -Z) goes. This keeps the tub where the
-- placeholder room had it, (0, 0, -12) on the ground.
SpaLayout.PIVOT_POSITION = Vector3.new(-5, 0, -10)
-- The street (#88): PLOT_COUNT plots in a row along X, PLOT_SPACING studs from pivot to pivot. Slot 1 is at
-- PIVOT_POSITION; the others go out on both sides (2 right, 3 left, 4 further right...). Placeholder values until
-- design sets the server size (it must match the experience's max players) and Model-Agent the spacing.
SpaLayout.PLOT_COUNT = 6
-- Switch townRing (issue 2047, Derek 2026-12-08: "a better town layout for the 6 spa's ... a new map thats easier to
-- navigate"; spec docs/design/clean-a-cat/features/town-map.md), off by default. With it on and Model-Agent's
-- CleanACat_Area_TownRing in the game, PlotService places the town (Bubble Square, the fountain, the paths and the
-- ground) with its pivot at RING_CENTRE instead of the street, and the six plots stand on a ring RING_RADIUS studs
-- from it, one every 60 degrees, each turned so its street side (-Z) faces the fountain: slot 1 south (+Z, where
-- slot 1 stands on the street today, so it does not move), then clockwise seen from above (slot 2 to the west, -X).
-- The ReplicatedStorage attribute RING_ATTRIBUTE says the ring is the placed layout; every spot, pivot and table
-- position then goes through slotFrame, so it turns with its plot.
SpaLayout.RING_FLAG = "townRing"
SpaLayout.RING_ASSET = "CleanACat_Area_TownRing"
SpaLayout.RING_NAME = "Town" -- Workspace.SpaPlots.Town
SpaLayout.RING_ATTRIBUTE = "TownRing"
SpaLayout.RING_RADIUS = 150
SpaLayout.RING_CENTRE = Vector3.new(-5, 0, -160) -- PIVOT_POSITION less RING_RADIUS on Z: slot 1 stays put
SpaLayout.PLOT_SPACING = 44
-- Switch townWinter (issue 2232, with townRing), off by default. Inside its own dates, WINTER_START to WINTER_FINISH
-- on the event clock (ChristmasRules.now, so the dev test clock moves it too; issue 2331: the Christmas look goes on
-- before Winter Bells and does not need christmasEvent), and while the ring is the placed layout, PlotService lays
-- Model-Agent's snowy town circle (WINTER_ASSET: snow, lit garlands and the big lit tree over the fountain) over the
-- town at the ring's own pivot, RING_CENTRE, named WINTER_NAME in the plots folder, and sets the Workspace attribute
-- WINTER_ON_ATTRIBUTE true; it is taken away when the dates end or a switch goes off. While it stands, the fountain's bubble effects (under the town's Attachment FOUNTAIN_SPOT) are turned off and
-- the Attachment carries BUBBLES_OFF_ATTRIBUTE true, so a client effect there can stop too. The street gets none.
SpaLayout.WINTER_FLAG = "townWinter"
SpaLayout.WINTER_ASSET = "CleanACat_Area_TownWinter"
SpaLayout.WINTER_NAME = "TownWinter" -- Workspace.SpaPlots.TownWinter
SpaLayout.WINTER_ON_ATTRIBUTE = "TownWinterOn" -- on Workspace: true while the winter town stands
-- The winter town's dates, the one config row (issue 2331). Winter Bells, its shop and the advent calendar keep
-- ChristmasRules.START (Thu 2026-12-10 00:00 UTC); the look ends with the event.
SpaLayout.WINTER_START = 1796688000 -- Tue 2026-12-08 00:00 UTC (Derek 2026-12-08: "Christmas themes now")
SpaLayout.WINTER_FINISH = 1799020800 -- Mon 2027-01-04 00:00 UTC, the same moment as ChristmasRules.FINISH
SpaLayout.FOUNTAIN_SPOT = "Fountain"
-- (issue 3913) The town's child Models the winter tree and its snow mound cover whole: the tub fountain, its pool, foam
-- and bubbles, 224 parts nobody can see. PlotService keeps them in ServerStorage while the winter town stands, so no
-- phone draws or holds them, and puts them back when it goes. The Attachment FOUNTAIN_SPOT is not in them.
SpaLayout.WINTER_COVERED = {
	"_Fountain",
	"_Tub_Water",
	"_Tub_Stream",
	"_Pool",
	"_Pool_Water",
	"_Foam",
	"_Bubbles",
}
SpaLayout.BUBBLES_OFF_ATTRIBUTE = "BubblesOff"
SpaLayout.PLOTS_FOLDER = "SpaPlots" -- Workspace.SpaPlots.Plot<slot>
SpaLayout.SLOT_ATTRIBUTE = "SpaPlot" -- Player attribute: the player's slot, 1 to PLOT_COUNT
SpaLayout.STREET_ASSET = "CleanACat_Area_Street" -- the street under the plots; its pivot is slot 1's pivot
-- (switch bigSpa, issue 746) Model-Agent's bigger spa: a roomier building with the counter window, on a wider street.
-- PlotService reads the switch when it places the street and says which it placed with BIG_ATTRIBUTE, which everything
-- here follows, so server and clients agree even if the switch moves later (it takes effect on the next placement,
-- such as a server restart). A missing big asset keeps the small spa.
SpaLayout.BIG_FLAG = "bigSpa"
SpaLayout.BIG_ATTRIBUTE = "SpaBig" -- ReplicatedStorage attribute: true while the big plots are the placed ones
SpaLayout.BIG_ASSET = "CleanACat_Area_SpaPlotBig"
SpaLayout.BIG_STREET_ASSET = "CleanACat_Area_StreetBig"
SpaLayout.BIG_BACKDROP_ASSET = "CleanACat_Area_BackdropBig"
SpaLayout.BIG_PLOT_SPACING = 56
-- (switch wideStreet, issue 887) Derek on dev, 2026-11-26: "the spa's much further apart so people can visit eachother
-- but not feel too cramped". On the big spa's street, plots stand WIDE_PLOT_SPACING apart on Model-Agent's longer
-- street with scenery between them. PlotService says with WIDE_ATTRIBUTE when it placed that street (only while the
-- street asset is in the game), and every spot and pivot follows it.
SpaLayout.WIDE_FLAG = "wideStreet"
SpaLayout.WIDE_ATTRIBUTE = "SpaWide" -- ReplicatedStorage attribute: true while the wide street is the placed one
SpaLayout.WIDE_STREET_ASSET = "CleanACat_Area_StreetWide"
SpaLayout.WIDE_BACKDROP_ASSET = "CleanACat_Area_BackdropWide"
SpaLayout.WIDE_PLOT_SPACING = 84
-- (switch spaInside, issue 1890) Derek, 2026-12-06: "expanding the entire spa area is a good idea and customers can
-- actually walk into the shop (instead of doing it from outside) then have a counter inside for drop off and pickup of
-- cats and chairs they can sit at". Design-Agent's spec is docs/design/clean-a-cat/features/spa-lines.md. The room is
-- the big spa made deeper, with the counter moved inside: Model-Agent's CleanACat_Area_SpaPlotInside on the deeper
-- street, every spot of the big plot 16 studs further back and the lobby, the counter and the seats in front of them.
-- The inside plots are big plots as far as everything else goes (BIG_ATTRIBUTE is true with them), so the counter
-- line, the workers and the carry work unchanged; only the spots move. It needs `buildLines` for the seat builds.
SpaLayout.INSIDE_FLAG = "spaInside"
SpaLayout.INSIDE_ATTRIBUTE = "SpaInside" -- ReplicatedStorage attribute: true while the walk-in plots are the placed ones
SpaLayout.INSIDE_ASSET = "CleanACat_Area_SpaPlotInside"
-- (switch counterWall, issue 2579; Derek on dev 2026-12-09: "make the check in side start in the very side against
-- wall ... make it expand into spa") The walk-in room's counter starts at the side wall: PlotService takes the plot's
-- own counter out and stands this model at the plot's pivot. It carries its own Attachments (WALL_SPOTS below holds
-- the same places). Chosen when the plots are placed, like the room itself.
SpaLayout.COUNTER_WALL_FLAG = "counterWall"
SpaLayout.COUNTER_WALL_ATTRIBUTE = "SpaCounterWall" -- ReplicatedStorage attribute: true while the plots have it
SpaLayout.COUNTER_WALL_ASSET = "CleanACat_Area_SpaCounterWall"
SpaLayout.INSIDE_STREET_ASSET = "CleanACat_Area_StreetWideDeep"
SpaLayout.INSIDE_BACKDROP_ASSET = "CleanACat_Area_BackdropWideDeep"
-- The doorway's floor in the walk-in room: the only way through the front wall, so every walk in or out goes through
-- it (WalkRules.doorVia). Not an Attachment in the model: INSIDE_SPOTS holds it.
SpaLayout.DOOR_SPOT = "SpotDoorWay"

-- The small spa's props the big one does without: its counter mats are part of the plot, so no mats in the street
SpaLayout.BIG_SKIPS_PROPS =
	table.freeze({ QueueMat1 = true, QueueMat2 = true, QueueMat3 = true }) :: { [string]: boolean }
-- (issue 2534, Derek 2026-12-09: "if we have the sign out front we don't need the sign on the spa") On the town ring
-- each spa's name stands on its gate sign out front, so the window sign on the wall is left out there.
SpaLayout.RING_SKIPS_PROPS = table.freeze({ WindowSign = true }) :: { [string]: boolean }

export type Spot = { position: Vector3, yaw: number }

local function at(x: number, y: number, z: number, yaw: number): Spot
	local spot: Spot = { position = Vector3.new(x, y, z), yaw = yaw }
	return spot
end

local TURNED = math.pi -- a half turn: faces +Z

-- The plot's spots relative to its pivot, matching the Attachments in CleanACat_Area_SpaPlot (y is the height
-- above the pivot: the floor top is 0.5). Used when an Attachment is missing, and before the plot replicates.
-- Keep these in step with the model.
SpaLayout.PLOT_SPOTS = table.freeze({
	SpotTub = at(5, 0.5, -2, 0),
	SpotSpawn = at(5, 0.5, -8.5, TURNED),
	SpotQueue1 = at(-5, 0.5, -13, TURNED),
	SpotQueue2 = at(-5, 0.5, -17.5, TURNED),
	SpotQueue3 = at(-5, 0.5, -21.5, TURNED),
	SpotStray = at(16.4, 0.5, 7.6, math.pi / 2), -- by the side wall, facing the room (PR 684)
	SpotWindow1 = at(14, 3.03, -14.2, 0), -- each window spot is a cushion's base on the window seat
	SpotWindow2 = at(11, 3.03, -14.2, 0),
	SpotWindow3 = at(8, 3.03, -14.2, 0),
	SpotWindow4 = at(5, 3.03, -14.2, 0),
	SpotSign = at(-13.5, 6.5, -17, 0), -- the spa sign on the front wall, its back on the wall
	SpotBuilder = at(-16, 0.5, 3.5, -math.pi / 2), -- Model-Agent, issue 878: clear of the bigger stands
	SpotStation2 = at(-7, 0.5, -1, 0),
	SpotStation3 = at(-13.5, 0.5, -1, 0),
	-- the Bubble Bath, against the wall on the tub's side (#267, #276); turned a quarter like the model's Attachment
	-- (issue 2330: unturned, a tub here would reach into the side wall)
	SpotStation4 = at(15.2, 0.5, 1, math.pi / 2),
	SpotStation5 = at(15.2, 0.5, -6.6, math.pi / 2), -- the Pawdicure, in front of it
	SpotVipDoor = at(-7, 0.5, 10.5, 0),
	SpotGardenDoor = at(12, 0.5, 10.5, 0), -- the back door to the Garden (GardenRules, Model-Agent's #579)
	SpotGardenSide = at(-7, 0.5, 10.5, 0), -- (catHotel) the side yard Garden, on the old VIP door's site (#1050, PR 1103)
	SpotBoard = at(-13.5, 0.5, -14.6, TURNED),
	-- The opening (#285, Model-Agent): the player stands mid-entrance facing the street, the box lands in front on the
	-- near pavement, and the truck hits the bump across the near lane.
	SpotOpening = at(-5, 0.5, -27, 0),
	-- Derek 2026-11-24 3:34 PM ET: a pothole "closer to being right infront of you" and the box tumbling in front of
	-- the player. The truck drops into the pothole 2.5 studs up the road from the player; the box falls out, rolls a
	-- whole turn (about 8 studs) past in front of them and stops 5 studs to their right (TruckDrop.BUMP_X = -7.5,
	-- Motion-FX and Model-Agent). A quarter turn lies the pothole across the lane.
	SpotBox = at(0, 0.5, -30.6, 0),
	SpotBump = at(-7.5, 0.22, -37.6, math.pi / 2),
	SpotMascot = at(-10.25, 0.5, -14.3, math.rad(230)), -- Suds's bed right of the door, looking at the tub (#285, Model-Agent)
	-- Not in the model: the Tools board stands on the floor left of the tub, facing the spawn.
	Tools = at(-1, 0.5, -2, 0),
	-- The workers' wash stands along the back wall, 4 studs apart (WorkerRules, issue 509; Model-Agent's plot
	-- Attachments SpotWorkerJo, Sam and Lou).
	SpotWorkerJo = at(-14.5, 0.5, 6.5, 0), -- issue 878: the 1.35x stands, pads at least 5 apart
	SpotWorkerSam = at(6.3, 0.5, 6.5, 0), -- issue 1195: 0.5 apart more, Lou's worker stands between the mirrored stands
	SpotWorkerLou = at(-0.2, 0.5, 6.5, 0),
	-- The gift stand (GiftService, issue 521): Model-Agent's plot Attachment SpotGift, against the right wall near
	-- the door, facing into the room.
	SpotGift = at(-16.4, 0.5, -11.8, -math.pi / 2),
	-- Not in the model: where a crate the player holds waits, on the floor right of the spawn, well away from the
	-- Tools board and the door so its prompt never sits on theirs (bug hunt B7, #648).
	Crate = at(10, 0.5, -8.5, 0),
	-- (switch crateCorner, issue 1246) Derek: "move the crate spawning area not to be in the middle of cafe". Against the
	-- side wall on the tub's side, between the Pawdicure stand and the front window, facing into the room.
	SpotCrateCorner = at(15, 0.5, -11, math.pi / 2),
	-- Not in the model: the bench's places 4 to 6 once tubs are built (switch benchGrow, issue 515), along the pavement
	-- beside the line's last mat. Model-Agent may move them when the extra mats are modelled.
	SpotBench4 = at(-1, 0.5, -21.5, TURNED),
	SpotBench5 = at(3, 0.5, -21.5, TURNED),
	SpotBench6 = at(7, 0.5, -21.5, TURNED),
}) :: { [string]: Spot }

-- Model-Agent's fixed props, placed with the plot (PlotService) into its PROPS_FOLDER, each with its pivot (its
-- base, or for the sign its back) on its spot.
export type Prop = { name: string, asset: string, spot: string }
SpaLayout.PROPS_FOLDER = "Props"
SpaLayout.PROPS = table.freeze({
	{ name = "QueueMat1", asset = "CleanACat_Prop_QueueMat", spot = "SpotQueue1" },
	{ name = "QueueMat2", asset = "CleanACat_Prop_QueueMat", spot = "SpotQueue2" },
	{ name = "QueueMat3", asset = "CleanACat_Prop_QueueMat", spot = "SpotQueue3" },
	{ name = "StrayBox", asset = "CleanACat_Prop_StrayBox", spot = "SpotStray" },
	{ name = "Cushion1", asset = "CleanACat_Prop_Cushion", spot = "SpotWindow1" },
	{ name = "Cushion2", asset = "CleanACat_Prop_Cushion", spot = "SpotWindow2" },
	{ name = "Cushion3", asset = "CleanACat_Prop_Cushion", spot = "SpotWindow3" },
	{ name = "Cushion4", asset = "CleanACat_Prop_Cushion", spot = "SpotWindow4" },
	{ name = "WindowSign", asset = "CleanACat_Prop_WindowSign", spot = "SpotSign" },
}) :: { Prop }

-- Stations a player builds (BuildRules ids), each on its spot in the owner's plot, in the plot's
-- STATIONS_FOLDER (StationService). Before it is built the spot holds PAD_ASSET with its name and price.
export type Station = { id: string, asset: string, spot: string }
SpaLayout.STATIONS_FOLDER = "Stations"
SpaLayout.PAD_ASSET = "CleanACat_Prop_BuildPad"
SpaLayout.STATIONS = table.freeze({
	{ id = "BrushTable", asset = "CleanACat_Station_BrushTable", spot = "SpotStation2" },
	{ id = "Dryer", asset = "CleanACat_Station_Dryer", spot = "SpotStation3" },
	-- #267: drawn only while their BuildRules switch (bubbleBath, pawdicure) is on
	{ id = "BubbleBath", asset = "CleanACat_Station_BubbleBath", spot = "SpotStation4" },
	{ id = "Pawdicure", asset = "CleanACat_Station_Pawdicure", spot = "SpotStation5" },
	-- issue 515 (switch tubBuilds, with dirtLevels): the tubs stand where the old stations did, which are gone then
	{ id = "SecondTub", asset = "CleanACat_Station_Tub", spot = "SpotStation2" },
	{ id = "ThirdTub", asset = "CleanACat_Station_Tub", spot = "SpotStation3" },
	{ id = "FourthTub", asset = "CleanACat_Station_Tub", spot = "SpotStation4" },
}) :: { Station }
-- The VIP Room's door at SpotVipDoor until the room is built: VIP_LOCKED_ASSET before its build starts,
-- VIP_BUILDING_ASSET while it runs, nothing once it is done (StationService).
SpaLayout.VIP_ID = "VipRoom"
SpaLayout.VIP_SPOT = "SpotVipDoor"
SpaLayout.VIP_LOCKED_ASSET = "CleanACat_Area_VipLocked"
SpaLayout.VIP_BUILDING_ASSET = "CleanACat_Area_VipBuilding"
-- noVipRoom (issue 1063): Model-Agent's wall piece that fills the VIP door's opening, inside and out
SpaLayout.VIP_FILL_ASSET = "CleanACat_Area_VipDoorFill"
-- (hotelWing, issue 2547) the same piece with the wing's lining on its back: the wing's hall lines the spa wall but
-- leaves the old doorway bare, so the plain piece showed there as a doorway-shaped hole
SpaLayout.VIP_FILL_WING_ASSET = "CleanACat_Area_VipDoorFillWing"
-- The builder kitten (#20) stands beside the builder board at SpotBuilder, the toolbox beside it.
SpaLayout.BUILDER_SPOT = "SpotBuilder"
SpaLayout.KITTEN_OFFSET = Vector3.new(4, 0, 0) -- in the spot's frame
-- (switch humanBuilder, issue 891) Derek's q2-builder: a human builder in overalls (Model-Agent's CleanACat_NPC_Builder,
-- about 6.3 studs tall, his hard hat part of his head) stands there instead of the kitten, a little further out.
SpaLayout.BUILDER_FLAG = "humanBuilder"
SpaLayout.BUILDER_ASSET = "CleanACat_NPC_Builder"
SpaLayout.BUILDER_OFFSET = Vector3.new(4.5, 0, 0) -- in the spot's frame
SpaLayout.TOOLBOX_OFFSET = Vector3.new(5.6, 0, 0.4)

-- The placeholder room before the plot, in world space: the spawn at the origin and everything facing it (+Z).
SpaLayout.ROOM_SPOTS = table.freeze({
	SpotTub = at(0, 0, -12, TURNED),
	SpotSpawn = at(0, 0.5, 0, 0),
	SpotQueue1 = at(8, 0, -8, TURNED),
	SpotQueue2 = at(11, 0, -8, TURNED),
	SpotQueue3 = at(14, 0, -8, TURNED),
	SpotWindow1 = at(-9, 0, -3, TURNED),
	SpotWindow2 = at(-6.6, 0, -3, TURNED),
	SpotWindow3 = at(-4.2, 0, -3, TURNED),
	SpotWindow4 = at(-1.8, 0, -3, TURNED),
	SpotBuilder = at(-11, 0, -12, TURNED),
	SpotBoard = at(5, 1, -6, TURNED),
	Tools = at(-6, 0, -12, TURNED),
}) :: { [string]: Spot }

-- (switch bigSpa) The big plot's spots that differ from PLOT_SPOTS, from Model-Agent's CleanACat_Area_SpaPlotBig
-- (PR 753; same pivot as the small plot). Every other spot is where the small plot has it. SpotBench4 to 6 are not in
-- the model: with counterLine the counter's six places hold the whole bench.
SpaLayout.BIG_SPOTS = table.freeze({
	SpotStray = at(22.4, 0.5, 13.6, math.pi / 2),
	SpotStation4 = at(21.2, 0.5, 1, math.pi / 2), -- turned like the model's Attachment (issue 2330)
	SpotStation5 = at(21.2, 0.5, -6.6, math.pi / 2),
	SpotCrateCorner = at(21.2, 0.5, -11, math.pi / 2), -- (crateCorner) the big spa's side wall
	SpotBuilder = at(-22.5, 0.5, 5, -math.pi / 2), -- issue 878
	SpotVipDoor = at(-7, 0.5, 16.5, 0),
	SpotGardenDoor = at(12, 0.5, 16.5, 0),
	SpotGardenSide = at(-7, 0.5, 16.5, 0),
	SpotWorkerJo = at(-17.5, 0.5, 12.5, 0), -- issue 878: Jo alone right of the VIP door
	SpotWorkerSam = at(6.3, 0.5, 12.5, 0),
	SpotWorkerLou = at(-0.2, 0.5, 12.5, 0),
	SpotWindow1 = at(-21.7, 3.03, -14.2, 0), -- the residents' seat moved to the window left of the entrance
	SpotWindow2 = at(-19.1, 3.03, -14.2, 0),
	SpotWindow3 = at(-16.5, 3.03, -14.2, 0),
	SpotWindow4 = at(-13.9, 3.03, -14.2, 0),
	-- (switch waitLeft, issue 1867) the waiting area outside, left of the entrance, and the spot outside the entrance
	-- where an owner meets their clean cat; all face the spa. Model-Agent's numbers from the built plot, 2026-12-06:
	-- the entrance is x -9 to -1, the Front Garden build stands at x -23 to -12.4, z -21 to -17 and a pot at x -11.55
	-- to -9.25, z -19.35 to -17.05, so the row is at z -22.3, clear of both, where the WaitSeats builds will stand
	-- (pivot -16.5, 0.5, -22.3).
	SpotWait1 = at(-13.5, 0.5, -22.3, TURNED),
	SpotWait2 = at(-16.5, 0.5, -22.3, TURNED),
	SpotWait3 = at(-19.5, 0.5, -22.3, TURNED),
	SpotPickup = at(-5, 0.5, -19.4, TURNED),
	-- (switch waitSeats) where the WaitSeats builds stand, their front to the street: Model-Agent's pivot. Not an
	-- attachment in the plot model, so CatalogueService takes it from here.
	SpotWaitSeats = at(-16.5, 0.5, -22.3, 0),
	SpotSign = at(-17.7, 8.7, -17, 0),
	SpotGift = at(-22.4, 0.5, -9.5, -math.pi / 2),
	SpotBoard = at(-23.1, 0.5, -3.5, -math.pi / 2), -- against the side wall, facing across the room
	-- issue 1527 (Derek, 2026-12-03: the tubs were "a little too close to front counter"): the first three tubs and
	-- the Tools board between them stand 3 studs further back than on the small plot
	SpotTub = at(5, 0.5, 1, 0),
	SpotStation2 = at(-7, 0.5, 2, 0),
	SpotStation3 = at(-13.5, 0.5, 2, 0),
	Tools = at(-1, 0.5, 2, 0), -- left of the tub, 17.6 studs from the counter's first cat (issues 908 and 1527)
	-- the counter window (CounterRules, switch counterLine): customers outside facing in, their cats on the counter
	SpotCounter1 = at(3.4, 0.5, -19.4, TURNED),
	SpotCounter2 = at(6.6, 0.5, -19.4, TURNED),
	SpotCounter3 = at(9.8, 0.5, -19.4, TURNED),
	SpotCounter4 = at(13, 0.5, -19.4, TURNED),
	SpotCounter5 = at(16.2, 0.5, -19.4, TURNED),
	SpotCounter6 = at(19.4, 0.5, -19.4, TURNED),
	SpotCounterCat1 = at(3.4, 3.38, -14.9, TURNED),
	SpotCounterCat2 = at(6.6, 3.38, -14.9, TURNED),
	SpotCounterCat3 = at(9.8, 3.38, -14.9, TURNED),
	SpotCounterCat4 = at(13, 3.38, -14.9, TURNED),
	SpotCounterCat5 = at(16.2, 3.38, -14.9, TURNED),
	SpotCounterCat6 = at(19.4, 3.38, -14.9, TURNED),
	SpotCounterCrate1 = at(3.4, 3.3, -16.62, TURNED), -- (counterCrate) where the set-down carrier's pivot goes
	SpotCounterCrate2 = at(6.6, 3.3, -16.62, TURNED),
	SpotCounterCrate3 = at(9.8, 3.3, -16.62, TURNED),
	SpotCounterCrate4 = at(13, 3.3, -16.62, TURNED),
	SpotCounterCrate5 = at(16.2, 3.3, -16.62, TURNED),
	SpotCounterCrate6 = at(19.4, 3.3, -16.62, TURNED),
}) :: { [string]: Spot }

-- (switch spaInside) The walk-in room's spots that differ from the big plot's, from Model-Agent's
-- CleanACat_Area_SpaPlotInside (same pivot). The whole spa stands 16 studs further back than the big plot's, which
-- leaves the lobby between the front wall and the counter; the counter, its cats and the tip jar are inside it. Every
-- spot here matches an Attachment of that name in the model, which wins while the plot is placed; SpotDoorWay is not
-- in the model (it is the doorway's floor, where a walk in or out turns).
SpaLayout.INSIDE_SPOTS = table.freeze({
	-- the wash floor, behind the counter
	SpotTub = at(5, 0.5, 17, 0),
	SpotRinser = at(5, 0.5, 17, 0), -- fixed to the wall beside the first tub (issue 1939)
	SpotSpawn = at(5, 0.5, 7.5, TURNED),
	SpotStation2 = at(-7, 0.5, 18, 0),
	SpotStation3 = at(-13.5, 0.5, 18, 0),
	SpotStation4 = at(21.2, 0.5, 17, math.pi / 2),
	SpotStation5 = at(21.2, 0.5, 9.4, math.pi / 2),
	Tools = at(-1, 0.5, 18, 0),
	SpotWorkerJo = at(-17.5, 0.5, 28.5, 0),
	SpotWorkerSam = at(6.3, 0.5, 28.5, 0),
	SpotWorkerLou = at(-0.2, 0.5, 28.5, 0),
	SpotStray = at(22.4, 0.5, 29.6, math.pi / 2),
	SpotTowelRack = at(-24, 0.5, 16.9, -math.pi / 2),
	SpotGrooming = at(21.2, 0.5, 22.5, math.pi / 2),
	-- the back doors
	SpotVipDoor = at(-7, 0.5, 32.5, 0),
	SpotGardenDoor = at(12, 0.5, 32.5, 0),
	SpotGardenSide = at(-7, 0.5, 32.5, 0),
	SpotPlant3 = at(18.5, 0.5, 30.4, 0),
	SpotBuilder = at(-22.5, 0.5, 21, -math.pi / 2),
	-- the counter: the customer stands in the lobby facing the wash floor, their cat on the top in front of them
	SpotCounter1 = at(3.4, 0.5, -3.4, TURNED),
	SpotCounter2 = at(6.6, 0.5, -3.4, TURNED),
	SpotCounter3 = at(9.8, 0.5, -3.4, TURNED),
	SpotCounter4 = at(13, 0.5, -3.4, TURNED),
	SpotCounter5 = at(16.2, 0.5, -3.4, TURNED),
	SpotCounter6 = at(19.4, 0.5, -3.4, TURNED),
	SpotCounterCat1 = at(3.4, 3.38, 1.1, TURNED),
	SpotCounterCat2 = at(6.6, 3.38, 1.1, TURNED),
	SpotCounterCat3 = at(9.8, 3.38, 1.1, TURNED),
	SpotCounterCat4 = at(13, 3.38, 1.1, TURNED),
	SpotCounterCat5 = at(16.2, 3.38, 1.1, TURNED),
	SpotCounterCat6 = at(19.4, 3.38, 1.1, TURNED),
	SpotCounterCrate1 = at(3.4, 3.3, -0.62, TURNED),
	SpotCounterCrate2 = at(6.6, 3.3, -0.62, TURNED),
	SpotCounterCrate3 = at(9.8, 3.3, -0.62, TURNED),
	SpotCounterCrate4 = at(13, 3.3, -0.62, TURNED),
	SpotCounterCrate5 = at(16.2, 3.3, -0.62, TURNED),
	SpotCounterCrate6 = at(19.4, 3.3, -0.62, TURNED),
	SpotCounterTier = at(11.2, 0.5, 0, 0), -- where the counter build's own model stands (the Counter line)
	SpotDropOffSign = at(11.4, 8.7, 0.35, 0), -- the picture over the drop off end: a cat with a down arrow
	SpotPickup = at(-0.4, 0.5, -3.4, TURNED), -- the pickup end, where an owner meets their clean cat
	SpotPickupCat = at(-0.4, 3.38, 1.1, 0),
	SpotPickupSign = at(-0.4, 8.7, 0.35, 0),
	SpotWallpaper = at(0, 0.5, 0, 0),
	-- the lobby: the seats face the wash floor, the standing places are by the door, the decor is around them
	SpotWaitSeats = at(12, 0.5, -14.3, TURNED),
	SpotLobbyWait1 = at(-12, 0.5, -9.5, TURNED),
	SpotLobbyWait2 = at(-15, 0.5, -9.5, TURNED),
	SpotLobbyWait3 = at(-18, 0.5, -9.5, TURNED),
	SpotRug = at(12, 0.5, -7.2, 0),
	SpotFishTank = at(24, 3.9, -8, math.pi / 2),
	SpotChandelier = at(-2, 16.47, 19.5, 0), -- under the walk-in room's 16 stud ceiling (issue 3607; 12.47 before)
	SpotPlant1 = at(0.7, 0.5, -14.4, 0),
	SpotPlant2 = at(22.4, 0.5, -14.4, 0),
	SpotCafe = at(24.6, 0.5, -20.3, 0),
	SpotCafeCat = at(24.25, 2.8, -20.3, math.pi / 2),
	SpotCafeSeat = at(22.75, 0.5, -20.3, -math.pi / 2),
	SpotGift = at(-22.4, 0.5, -9.5, -math.pi / 2),
	SpotBoard = at(-23.1, 0.5, -3.5, -math.pi / 2),
	-- the front wall and the street outside it
	SpotDoorWay = at(-5, 0.5, -17, TURNED), -- not in the model: the doorway's floor, the only way in or out
	SpotDoorSign = at(-5, 10.12, -17, 0),
	SpotSign = at(-17.7, 8.7, -17, 0),
	SpotFrontGarden = at(-17.7, 0.5, -17, 0),
	SpotMascot = at(-10.25, 0.5, -14.3, math.rad(230)),
	SpotWindow1 = at(-21.7, 3.03, -14.2, 0),
	SpotWindow2 = at(-19.1, 3.03, -14.2, 0),
	SpotWindow3 = at(-16.5, 3.03, -14.2, 0),
	SpotWindow4 = at(-13.9, 3.03, -14.2, 0),
}) :: { [string]: Spot }

-- (switch counterWall, issue 2579) The counter's spots with the wall counter, as Model's
-- CleanACat_Area_SpaCounterWall has them: the check-in place against the side wall (x 24), places 1 to 6 after it
-- 4.2 apart toward the middle of the room, and where each tier of the Counter line stands (the middle of its length).
local function wallSpots(): { [string]: Spot }
	local out: { [string]: Spot } = {}
	local function x(place: number): number
		return 24 - 4.2 * (place + 0.5)
	end
	for place = 1, 6 do
		out[`SpotCounter{place}`] = at(x(place), 0.5, -3.4, TURNED)
		out[`SpotCounterCat{place}`] = at(x(place), 3.38, 1.1, TURNED)
		out[`SpotCounterCrate{place}`] = at(x(place), 3.3, -0.62, TURNED)
	end
	out.SpotPickup = at(x(0), 0.5, -3.4, TURNED)
	out.SpotPickupCat = at(x(0), 3.38, 1.1, 0)
	out.SpotDropOffSign = at(x(2), 8.7, 0.35, 0)
	out.SpotPickupSign = at(x(0), 8.7, 0.35, 0)
	for tier, places in { 4, 5, 6, 6 } do
		out[`SpotCounterWall{tier}`] = at(24 - 4.2 * (places + 1) / 2, 0.5, 0, 0)
	end
	return table.freeze(out) :: { [string]: Spot }
end
SpaLayout.WALL_SPOTS = wallSpots()

-- Are the big plots the placed ones (switch bigSpa, as PlotService placed them)?
-- Whether `now` (event clock seconds) is inside the winter town's own dates (issue 2331).
function SpaLayout.winterDates(now: number): boolean
	return now >= SpaLayout.WINTER_START and now < SpaLayout.WINTER_FINISH
end

-- Whether the winter town stands: the ring placed, townRing and townWinter on and `now` inside its dates. It does not
-- read christmasEvent or the event's running state (issue 2331).
function SpaLayout.winterOn(ring: boolean, isOn: (string) -> boolean, now: number): boolean
	return ring
		and SpaLayout.winterDates(now)
		and isOn(SpaLayout.RING_FLAG)
		and isOn(SpaLayout.WINTER_FLAG)
end

function SpaLayout.big(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.BIG_ATTRIBUTE) == true
end

-- Are the walk-in plots the placed ones (switch spaInside, as PlotService placed them)? Always with the big spa.
function SpaLayout.inside(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.INSIDE_ATTRIBUTE) == true
end

-- The plot's own spot `name` from the tables, for the big plot when `big` and the walk-in room when `inside`: the
-- room's where it differs, then the big plot's, else the small plot's. Nil for a name none has (the big plot has no
-- SpotBench4 to 6).
function SpaLayout.plotSpotFor(name: string, big: boolean, inside: boolean?): Spot?
	if inside then
		local moved = SpaLayout.INSIDE_SPOTS[name]
		if moved then
			return moved
		end
	end
	if big then
		local moved = SpaLayout.BIG_SPOTS[name]
		if moved then
			return moved
		end
		if string.sub(name, 1, 9) == "SpotBench" then
			return nil
		end
	end
	return SpaLayout.PLOT_SPOTS[name]
end

-- Do the walk-in plots have the wall counter (switch counterWall, as PlotService placed them)?
function SpaLayout.counterWall(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.COUNTER_WALL_ATTRIBUTE) == true
end

-- The plot's own spot `name` from the tables, for the street placed now.
function SpaLayout.plotSpot(name: string): Spot?
	if SpaLayout.inside() and SpaLayout.counterWall() then
		local moved = SpaLayout.WALL_SPOTS[name]
		if moved then
			return moved
		end
	end
	return SpaLayout.plotSpotFor(name, SpaLayout.big(), SpaLayout.inside())
end

-- Is the wide street the placed one (switch wideStreet, as PlotService placed it)? Only ever with the big spa.
function SpaLayout.wide(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.WIDE_ATTRIBUTE) == true
end

-- The pivot-to-pivot step between plots, on the big street when `big`, and on the wide one when `wide` too.
function SpaLayout.spacingFor(big: boolean, wide: boolean?): number
	if big and wide then
		return SpaLayout.WIDE_PLOT_SPACING
	end
	return if big then SpaLayout.BIG_PLOT_SPACING else SpaLayout.PLOT_SPACING
end

-- The pivot-to-pivot step between plots on the street placed now.
function SpaLayout.spacing(): number
	return SpaLayout.spacingFor(SpaLayout.big(), SpaLayout.wide())
end

-- Where plot `slot`'s pivot goes on the street: slot 1 at PIVOT_POSITION, then one step right, one left, two right...
function SpaLayout.slotPivot(slot: number): Vector3
	local steps = slot // 2
	local side = if slot % 2 == 0 then 1 else -1
	return SpaLayout.PIVOT_POSITION + Vector3.new(side * steps * SpaLayout.spacing(), 0, 0)
end

-- (townRing) Plot `slot`'s pivot and yaw: on the ring RING_RADIUS from RING_CENTRE, slot 1 south, then clockwise
-- seen from above, turned so the plot's -Z faces the centre; on the street its slotPivot, unturned. Pure, with no
-- CFrame, so the cloud specs run it.
function SpaLayout.slotPose(slot: number, ring: boolean): (Vector3, number)
	if ring then
		local angle = -(slot - 1) * math.pi / 3
		return SpaLayout.RING_CENTRE
			+ Vector3.new(math.sin(angle), 0, math.cos(angle)) * SpaLayout.RING_RADIUS,
			angle
	end
	return SpaLayout.slotPivot(slot), 0
end

-- `v` turned `yaw` radians about Y, as CFrame.Angles(0, yaw, 0) turns it. Pure.
function SpaLayout.turn(v: Vector3, yaw: number): Vector3
	if yaw == 0 then
		return v
	end
	local c, s = math.cos(yaw), math.sin(yaw)
	return Vector3.new(v.X * c + v.Z * s, v.Y, -v.X * s + v.Z * c)
end

-- Whether the ring is the placed layout (townRing on and its town in the game; PlotService says so).
function SpaLayout.ring(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.RING_ATTRIBUTE) == true
end

-- Plot `slot`'s frame in the placed layout: its pivot, turned on the ring. Plots, signs and closed spas go here.
function SpaLayout.slotFrame(slot: number): CFrame
	local pivot, yaw = SpaLayout.slotPose(slot, SpaLayout.ring())
	return CFrame.new(pivot) * CFrame.Angles(0, yaw, 0)
end

-- A spot's world position and yaw from the tables: plot `slot`'s (default 1) while it is placed, else the
-- room's. A spot the room never had uses the plot's. Nil for an unknown name.
function SpaLayout.place(name: string, onPlot: boolean, slot: number?): (Vector3?, number)
	local room = SpaLayout.ROOM_SPOTS[name]
	if not onPlot and room then
		return room.position, room.yaw
	end
	local plot = SpaLayout.plotSpot(name)
	if plot then
		local pivot, yaw = SpaLayout.slotPose(slot or 1, SpaLayout.ring())
		return pivot + SpaLayout.turn(plot.position, yaw), plot.yaw + yaw
	end
	return nil, 0
end

-- The name of the `index`th spot of a line ("SpotQueue", "SpotWindow"). Past the last listed spot it is the last
-- one, with how many steps further on (0 when listed) and the spot before it, whose gap is one step.
function SpaLayout.lineName(
	prefix: string,
	index: number,
	onPlot: boolean
): (string, number, string)
	local function has(name: string): boolean
		return if onPlot then SpaLayout.plotSpot(name) ~= nil else SpaLayout.ROOM_SPOTS[name] ~= nil
	end
	local last = 0
	while has(prefix .. (last + 1)) do
		last += 1
	end
	if index <= last or last < 2 then
		local name = prefix .. math.max(1, math.min(index, last))
		return name, 0, name
	end
	return prefix .. last, index - last, prefix .. (last - 1)
end

-- The player's slot (the local player on the client), or nil before PlotService gave one.
function SpaLayout.slotOf(player: Player?): number?
	local who = player or Players.LocalPlayer
	local slot = if who then who:GetAttribute(SpaLayout.SLOT_ATTRIBUTE) else nil
	return if type(slot) == "number" then slot else nil
end

local function placed(): boolean
	return ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
end

function SpaLayout.onPlot(player: Player?): boolean
	return placed() and SpaLayout.slotOf(player) ~= nil
end

-- Plot `slot` in Workspace, or nil.
function SpaLayout.plotModel(slot: number): Model?
	local folder = game:GetService("Workspace"):FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local found = if folder then folder:FindFirstChild(`Plot{slot}`) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- (townRing) The placed town's Attachment `name` (Spot_<station>, PathIn<k>, PathJoin<k>), or nil while the town is
-- not placed or has none.
function SpaLayout.townAttachment(name: string): Attachment?
	local folder = game:GetService("Workspace"):FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local found = if town then town:FindFirstChild(name, true) else nil
	return if found and found:IsA("Attachment") then found :: Attachment else nil
end

local function placedAttachment(name: string, slot: number): Attachment?
	local plot = SpaLayout.plotModel(slot)
	local found = if plot then plot:FindFirstChild(name, true) else nil
	return if found and found:IsA("Attachment") then found :: Attachment else nil
end

function SpaLayout.prop(name: string, player: Player?): Model?
	local slot = SpaLayout.slotOf(player)
	if slot == nil or not placed() then
		return nil
	end
	local plot = SpaLayout.plotModel(slot)
	local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
	local found = if props then props:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- A built station's model in the player's plot (the local player on the client), or nil.
function SpaLayout.station(id: string, player: Player?): Model?
	local slot = SpaLayout.slotOf(player)
	if slot == nil or not placed() then
		return nil
	end
	local plot = SpaLayout.plotModel(slot)
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	local found = if folder then folder:FindFirstChild(id) else nil
	return if found
			and found:IsA("Model")
			and found:GetAttribute("Built") == true
		then found :: Model
		else nil
end

-- Switch spaTidy (issue 1756, Derek 2026-12-04: "spa feels a little crowded not need for the tools wall and the extra
-- tub is a full size tub it should be a helper size tub and not even show until you have the next helper, also the
-- 2nd helper is too close to the cat hotel entrance and should be moved more to the right and the helper on right a
-- little to left so not soo much in corner"). With it on:
--   * the Tools wall and the Builds board are not placed while tools and builds are bought in the Build window
--     (ToolsBoardController, BuildBoardController; MenuRules.build);
--   * a built Second, Third or Fourth Tub draws nothing by itself: each helper's own wash stand, which comes with the
--     helper, is the helper-size tub (StationService; Design-Agent's call on the issue). The build still counts for
--     everything it gives;
--   * the helpers' stands move along the back wall by TIDY_SHIFT, away from the Cat Hotel door (x -7) and out of
--     the corner (Design-Agent's numbers on the issue; the same shifts on the small plot).
-- The plot's Attachments are not moved, so the switch off puts every stand back where it was.
SpaLayout.TIDY_FLAG = "spaTidy"
SpaLayout.TIDY_SHIFT = table.freeze({
	SpotWorkerJo = Vector3.new(1.5, 0, 0), -- -17.5 to -16 on the big plot: out of the corner, 9 from the door
	SpotWorkerSam = Vector3.new(0.7, 0, 0), -- 6.3 to 7: keeps 5.5 from Lou
	SpotWorkerLou = Vector3.new(1.7, 0, 0), -- -0.2 to 1.5: 8.5 clear of the door
}) :: { [string]: Vector3 }
SpaLayout.TIDY_HIDES =
	table.freeze({ SecondTub = true, ThirdTub = true, FourthTub = true }) :: { [string]: boolean }

-- Issue 2330 (Derek on dev, 2026-12-08: "Some of the helper tubs are still inside of walls or too close to
-- doorways"). The Cat Hotel's door is SpotGardenDoor (x 12, ExpansionRules.SPOT), not the old VIP door at x -7 that
-- TIDY_SHIFT moved the stands away from, so Sam's stand stood in the hotel door's frame and over its locked sign, and
-- every stand's back touched the back wall's trim. With spaTidy on and the VIP Room out of the game (ONE_DOOR_FLAG,
-- so the back wall has the hotel's door only and the old VIP door is walled in), the three stands stand at
-- STAND_SPOTS instead: evenly along the back wall left of the hotel door, Lou in front of the walled-in VIP door,
-- each STAND_WALL_GAP clear of the walls and its trim, clear of the hotel door's path and of the builder by the side
-- wall. tests/specs/SpaLayout.spec.luau checks every plot against the walls and doors measured from the models. With
-- the VIP door still open the back wall has no room for three stands between two door paths, so the stands keep
-- TIDY_SHIFT. These are plot frame positions, not shifts.
-- Since issue 2325 the plot models' SpotWorker Attachments stand at STAND_SPOTS too (Model's rework moved the
-- markers to the launch layout), so the Attachments are no longer the older places: with spaTidy off or the VIP
-- door open a stand takes its older place from the tables (PLOT_SPOTS, BIG_SPOTS, INSIDE_SPOTS), which still hold
-- them, plus TIDY_SHIFT. Every switch state puts the stands where it did before the markers moved.
SpaLayout.ONE_DOOR_FLAG = "noVipRoom" -- HotelRules.NO_VIP_FLAG (HotelRules requires this module)
local function stands(z: number, jo: number, lou: number, sam: number): { [string]: Spot }
	return table.freeze({
		SpotWorkerJo = at(jo, 0.5, z, 0),
		SpotWorkerLou = at(lou, 0.5, z, 0),
		SpotWorkerSam = at(sam, 0.5, z, 0),
	}) :: { [string]: Spot }
end
SpaLayout.STAND_SPOTS = table.freeze({
	-- back wall z 10, the builder at x -16: tight, 1.2 between stands
	small = stands(5.9, -10.8, -3.6, 3.6),
	big = stands(11.8, -16, -7, 2), -- back wall z 16
	inside = stands(27.8, -16, -7, 2), -- back wall z 32
}) :: { [string]: { [string]: Spot } }

-- Where helper stand `name` stands with spaTidy `tidy` and the back wall's one door `oneDoor`, on the plot `big` and
-- `inside` say; nil when it keeps its Attachment (and TIDY_SHIFT) or for any other name. Pure, for the specs.
function SpaLayout.standSpotFor(
	name: string,
	tidy: boolean,
	oneDoor: boolean,
	big: boolean,
	inside: boolean?
): Spot?
	if not (tidy and oneDoor) then
		return nil
	end
	local key = if inside then "inside" elseif big then "big" else "small"
	return SpaLayout.STAND_SPOTS[key][name]
end

-- Switch helperRow (issue 2839, Derek on dev 2026-12-10: "for the 3 possible helper tub locations ... don't want
-- them just sitting [in] the back ideally make it in line with the rest of tubs"), off by default. With it and
-- spaTidy on, the three helpers' wash stands leave the back wall and stand in one row with the player's wash tub:
-- the same Z as SpotTub on each plot, facing the street like it, at ROW_X. Jo and Sam stand left of the tub on the
-- spots the Tools board and the old second tub used, Lou right of it, about 8 studs from centre to centre, so the
-- row reads Jo, Sam, your tub, Lou. tests/specs/SpaLayout.spec.luau checks every plot's row against the walls, the
-- door paths, the builder and the tub. The row needs the Tools board gone (spaTidy with the Build window:
-- ToolsBoardController) and the extra tubs undrawn (spaTidy: StationService), since both stand in it; otherwise the
-- stands keep their back wall places. Nothing about a stand's place is saved (a save holds only who is hired), so an
-- old save's helpers stand in the row on their next load, and the switch off puts them back.
SpaLayout.ROW_FLAG = "helperRow"
SpaLayout.ROW_X = table.freeze({
	SpotWorkerJo = -11,
	SpotWorkerSam = -3,
	-- the stand's helper side is 3.1 wide: 2 clear of the tub to walk between. Lou, the paid helper (his pass), stands
	-- alone on the tub's other side (Derek 2026-12-10: "make that the paid one since its less common", issue 2848)
	SpotWorkerLou = 13.2,
}) :: { [string]: number }
-- How far in front of the row the helpers walk across the room (HelperFetchRules.ROW_FRONT, JoArrive): clear of a
-- stand's front edge (3.4 in front of its spot) and the tub's (2.35).
SpaLayout.ROW_FRONT = 5
-- The Build window's switches (MenuRules.FLAG, MenuRules.BUILD_FLAG; MenuRules requires BuildRules, which requires
-- this module): with spaTidy, all on means no Tools board in the row.
SpaLayout.ROW_MENU_FLAGS = table.freeze({ "menuOnly", "buildWindow" }) :: { string }

-- Whether the tub row is clear for the helpers' stands with the switch reader `isOn`: helperRow and spaTidy on and no
-- Tools board (the Build window's switches on).
function SpaLayout.rowOn(isOn: (string) -> boolean): boolean
	if not (isOn(SpaLayout.ROW_FLAG) and isOn(SpaLayout.TIDY_FLAG)) then
		return false
	end
	for _, flag in SpaLayout.ROW_MENU_FLAGS do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

-- Where helper stand `name` stands in the tub row with the row on (`row`, rowOn), on the plot `big` and `inside`
-- say; nil when the row is off or for any other name. Pure, for the specs.
function SpaLayout.rowSpotFor(name: string, row: boolean, big: boolean, inside: boolean?): Spot?
	local x: number? = SpaLayout.ROW_X[name]
	if not row or x == nil then
		return nil
	end
	local tub = SpaLayout.plotSpotFor("SpotTub", big, inside) :: Spot
	return at(x, tub.position.Y, tub.position.Z, 0)
end

-- Whether the player's helpers stand in the tub row now (the plot placed and rowOn).
function SpaLayout.inRow(player: Player?): boolean
	return SpaLayout.onPlot(player) and SpaLayout.rowOn(LiveFlags.isOn)
end

-- How far plot spot `name` moves with spaTidy `on`, in the plot's frame (the plots stand unrotated).
function SpaLayout.tidyShift(name: string, on: boolean): Vector3
	local shift = if on then SpaLayout.TIDY_SHIFT[name] else nil
	return shift or Vector3.zero
end

-- Whether station `id` is left undrawn with spaTidy `on`: the extra tubs, built or not.
function SpaLayout.tidyHides(id: string, on: boolean): boolean
	return on and SpaLayout.TIDY_HIDES[id] == true
end

local function spotIn(name: string, slot: number?): CFrame
	local onPlot = slot ~= nil and placed()
	local tidy = onPlot and LiveFlags.isOn(SpaLayout.TIDY_FLAG)
	-- (issue 2839) the helpers' stands in the tub row, else (issue 2330) clear of the walls and the hotel door
	local row = if tidy
		then SpaLayout.rowSpotFor(
			name,
			SpaLayout.rowOn(LiveFlags.isOn),
			SpaLayout.big(),
			SpaLayout.inside()
		)
		else nil
	local stand = if row
		then row
		elseif tidy then SpaLayout.standSpotFor(
			name,
			true,
			LiveFlags.isOn(SpaLayout.ONE_DOOR_FLAG),
			SpaLayout.big(),
			SpaLayout.inside()
		)
		else nil
	if stand then
		return SpaLayout.slotFrame(slot :: number)
			* CFrame.new(stand.position)
			* CFrame.Angles(0, stand.yaw, 0)
	end
	local shift = SpaLayout.tidyShift(name, tidy)
	if onPlot then
		-- the shifts are in the plot's own axes: on the ring the plot is turned
		local _, yaw = SpaLayout.slotPose(slot :: number, SpaLayout.ring())
		shift = SpaLayout.turn(shift, yaw)
		-- (issue 2325) a helper's stand that is not at STAND_SPOTS keeps the tables' older place: its Attachment
		-- marks the launch layout now
		local standShift: Vector3? = SpaLayout.TIDY_SHIFT[name]
		local attachment = if standShift ~= nil then nil else placedAttachment(name, slot :: number)
		if attachment then
			return attachment.WorldCFrame + shift
		end
	end
	local position, yaw = SpaLayout.place(name, onPlot, slot)
	return CFrame.new((position or Vector3.zero) + shift) * CFrame.Angles(0, yaw, 0)
end

function SpaLayout.slotSpot(name: string, slot: number): CFrame
	return spotIn(name, slot)
end

function SpaLayout.spot(name: string, player: Player?): CFrame
	return spotIn(name, SpaLayout.slotOf(player))
end

-- The switch that moves the spawn behind the tub (PlotService) and turns the tub to face it, so the first frame
-- shows the cat's face with the window and the door line beyond (#169).
SpaLayout.VIEW_FLAG = "spawnView"

-- (switch tubTapFar, issue 1877) Derek on dev, 2026-12-06: "the main tub feels like its facing the wrong way it
-- should be [faucet] for water on the far side of spa not closer side to customers just rotate the tub around". The
-- tub's model has its tap on the back rim and the cat faces its front. spawnView's half turn put the tap on the
-- street side, by the customers. With this switch on the tub is not turned: the tap is on the far side and the cat
-- faces the street. Everything placed from the tub's frame (the seat, the wash camera, the bows, the photo camera)
-- turns with it. The spawn spot does not move: it is worked out from the frame spawnView made (spawnFrame).
SpaLayout.TAP_FLAG = "tubTapFar"

-- How far the wash tub is turned from SpotTub, in radians, for the switch reader `isOn`.
function SpaLayout.tubTurn(isOn: (string) -> boolean): number
	if isOn(SpaLayout.VIEW_FLAG) and not isOn(SpaLayout.TAP_FLAG) then
		return math.pi
	end
	return 0
end

local function turnedTub(spot: CFrame): CFrame
	local turn = SpaLayout.tubTurn(LiveFlags.isOn)
	if turn ~= 0 then
		return spot * CFrame.Angles(0, turn, 0)
	end
	return spot
end

-- The frame spawnView's spawn spot is measured from: SpotTub turned half round, whatever way the tub itself stands
-- now (tubTapFar), so the spawn stays behind the tub on the spa's side.
local function spawnFrame(slot: number): CFrame
	return spotIn("SpotTub", slot) * CFrame.Angles(0, math.pi, 0)
end

-- Where the wash tub stands in plot `slot`: SpotTub, facing the street, or with `spawnView` on facing into the spa.
function SpaLayout.slotTubSpot(slot: number): CFrame
	return turnedTub(spotIn("SpotTub", slot))
end

-- Where the wash tub stands for the player (the local player on the client).
function SpaLayout.tubSpot(player: Player?): CFrame
	return turnedTub(spotIn("SpotTub", SpaLayout.slotOf(player)))
end

-- With `spawnView` on, the player spawns SPAWN_FROM_TUB studs in front of the turned tub and SPAWN_SIDE studs to its
-- side (toward the door line), facing the street. SpotSpawn sits 8 studs inside the front window facing in, so the
-- camera (about 12.5 studs behind) starts outside the window and the first frame is a blur of glass and wall
-- (#169). Here the camera rests inside the spa against the solid back wall, with the window and the door line
-- ahead and the cat's face beside the avatar's shoulder. Facing the street (not the tub) keeps the avatar off the
-- line from the camera to the cat.
SpaLayout.SPAWN_FROM_TUB = 5
SpaLayout.SPAWN_SIDE = 5 -- 4 left the avatar over exactly a quarter of the tub on an iPhone 14 (#169)
-- (switch spawnSide, #670) Facing the street, the camera 12.5 studs behind lands on the back wall only 7 studs back,
-- where the wall art sits at camera height: a returning join or a respawn could start with a picture filling the
-- screen. Turned a quarter to face the door line's side (-X in the plot), the camera rests in open room on the tub's
-- side, more than 12.5 studs from the side wall, with the tub beside the avatar and the door line ahead and left.
SpaLayout.SIDE_FLAG = "spawnSide"

-- Where a character in plot `slot` spawns: the base of its feet and the way it faces. PlotService moves characters
-- here; the client points the camera from it (#188).
function SpaLayout.spawnSpot(slot: number): CFrame
	if LiveFlags.isOn(SpaLayout.VIEW_FLAG) then
		-- The turned tub's front (-Z) faces into the spa: stand in front of it and to its right (+X, the door
		-- line's side of the plot), turned back to face the street.
		-- (switch spawnSide, #670) on the same spot, a quarter turn to face the door line's side of the room instead
		local turn = if LiveFlags.isOn(SpaLayout.SIDE_FLAG) then -math.pi / 2 else math.pi
		return spawnFrame(slot)
			* CFrame.new(SpaLayout.SPAWN_SIDE, 0, -SpaLayout.SPAWN_FROM_TUB)
			* CFrame.Angles(0, turn, 0)
	end
	return spotIn("SpotSpawn", slot)
end

-- Where the line's place `index` stands (switch benchGrow): places 4 to 6 on SpotBench<index>, the rest as lineSpot.
function SpaLayout.benchSpot(index: number, player: Player?): CFrame
	local name = `SpotBench{index}`
	if SpaLayout.plotSpot(name) and SpaLayout.onPlot(player) then
		return SpaLayout.spot(name, player)
	end
	return SpaLayout.lineSpot("SpotQueue", index, player)
end

-- The `index`th spot of a line. Past the last listed spot the line goes on, one step (the gap between the last
-- two spots) at a time.
function SpaLayout.lineSpot(prefix: string, index: number, player: Player?): CFrame
	local name, past, before = SpaLayout.lineName(prefix, index, SpaLayout.onPlot(player))
	local cframe = SpaLayout.spot(name, player)
	if past <= 0 then
		return cframe
	end
	return cframe + (cframe.Position - SpaLayout.spot(before, player).Position) * past
end

-- (switch counterLine, issue 746) The plot's Attachment `<prefix><index>` (CounterRules: SpotCounter, SpotCounterCat)
-- in plot `slot`, while the street is placed; nil when the plot has none.
function SpaLayout.counterSpot(prefix: string, index: number, slot: number): CFrame?
	if not placed() then
		return nil
	end
	local attachment = placedAttachment(`{prefix}{index}`, slot)
	if attachment then
		return attachment.WorldCFrame
	end
	-- the plot's own table (its Attachments may not have replicated yet); the small plot has no counter
	local spot = if SpaLayout.big() then SpaLayout.plotSpot(`{prefix}{index}`) else nil
	if spot then
		return SpaLayout.slotFrame(slot) * CFrame.new(spot.position) * CFrame.Angles(0, spot.yaw, 0)
	end
	return nil
end

-- fn() when the street is placed or taken away, the local player gets their slot, or spaTidy or helperRow moves the
-- helpers.
function SpaLayout.changed(fn: () -> ())
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(fn)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.TIDY_FLAG)
		:Connect(fn)
	-- (helperRow) the helpers' stands move into the tub row or back
	local rowFlags = table.clone(SpaLayout.ROW_MENU_FLAGS)
	table.insert(rowFlags, SpaLayout.ROW_FLAG)
	for _, flag in rowFlags do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag):Connect(fn)
	end
	local player = Players.LocalPlayer
	if player then
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(fn)
	end
end

return SpaLayout
