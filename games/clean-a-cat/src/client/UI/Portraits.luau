--!strict
-- Portraits: the ONE place a cat's portrait image is set, for the recap card now and the Cat Index later. Model-Agent
-- renders them (the screens' img/portrait_<Name>_ink.png). Until a group upload exists (rule 18) a name maps to "" and
-- the portrait draws its stand-in: a cat glyph on a tile in the rarity's colour. Portraits are drawn at 48 real px or
-- larger.
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local Portraits = {}

-- cat name -> "rbxassetid://<id>" once uploaded under the group; a missing or "" entry draws the stand-in. Suds, the
-- mascot (#285), has his own key here though he is not in the Cat Index.
Portraits.IMAGES = {
	Suds = "rbxassetid://134546291029280", -- CleanACat_UI_Portrait_Suds, round cheeks, group upload (#784)
	Midas = "rbxassetid://125587914737060", -- CleanACat_UI_Portrait_Pet_Midas, the starter pack's golden pet (#1090)
	-- the 20 cats, clean (#794, upload run 45894254332) and at dirt levels 1 to 4 (the tangle and fluff renders after
	-- #791, upload run 45902777416)
	Bathtile = "rbxassetid://104371157404490",
	Bathtile_Dirty1 = "rbxassetid://139156526949599",
	Bathtile_Dirty2 = "rbxassetid://70663362429604",
	Bathtile_Dirty3 = "rbxassetid://131072418820327",
	Bathtile_Dirty4 = "rbxassetid://116865478696581",
	Cotton = "rbxassetid://80096910425422",
	Cotton_Dirty1 = "rbxassetid://114859924239800",
	Cotton_Dirty2 = "rbxassetid://130521564766189",
	Cotton_Dirty3 = "rbxassetid://94565195519463",
	Cotton_Dirty4 = "rbxassetid://111878139570591",
	Djinn = "rbxassetid://109186971661634",
	Djinn_Dirty1 = "rbxassetid://104938201513784",
	Djinn_Dirty2 = "rbxassetid://71136825395038",
	Djinn_Dirty3 = "rbxassetid://105010225463490",
	Djinn_Dirty4 = "rbxassetid://124587678339342",
	Inky = "rbxassetid://122077934082838",
	Inky_Dirty1 = "rbxassetid://96548148587417",
	Inky_Dirty2 = "rbxassetid://139877835119095",
	Inky_Dirty3 = "rbxassetid://98572961391993",
	Inky_Dirty4 = "rbxassetid://114507032994250",
	Jade = "rbxassetid://92101460375197",
	Jade_Dirty1 = "rbxassetid://109529679809623",
	Jade_Dirty2 = "rbxassetid://110110321934140",
	Jade_Dirty3 = "rbxassetid://91205509807847",
	Jade_Dirty4 = "rbxassetid://77203951376625",
	LilacCloud = "rbxassetid://75943441954449",
	LilacCloud_Dirty1 = "rbxassetid://123601403519347",
	LilacCloud_Dirty2 = "rbxassetid://93761717910944",
	LilacCloud_Dirty3 = "rbxassetid://86047873180553",
	LilacCloud_Dirty4 = "rbxassetid://101825651814740",
	Marble = "rbxassetid://114874094825509",
	Marble_Dirty1 = "rbxassetid://110351669539559",
	Marble_Dirty2 = "rbxassetid://110365581073102",
	Marble_Dirty3 = "rbxassetid://121563404782426",
	Marble_Dirty4 = "rbxassetid://116591089955294",
	Moonstag = "rbxassetid://79993946472684",
	Moonstag_Dirty1 = "rbxassetid://87364487016387",
	Moonstag_Dirty2 = "rbxassetid://73340789586983",
	Moonstag_Dirty3 = "rbxassetid://131770902912993",
	Moonstag_Dirty4 = "rbxassetid://105315092131314",
	Muffin = "rbxassetid://97606052567188",
	Muffin_Dirty1 = "rbxassetid://103732360664273",
	Muffin_Dirty2 = "rbxassetid://135173358834258",
	Muffin_Dirty3 = "rbxassetid://95151893323177",
	Muffin_Dirty4 = "rbxassetid://126041857156058",
	Patches = "rbxassetid://93421070312333", -- face patch moved off the eye, re-uploaded 2026-11-30 (PR 1315)
	Patches_Dirty1 = "rbxassetid://118478520130115",
	Patches_Dirty2 = "rbxassetid://109049669618306",
	Patches_Dirty3 = "rbxassetid://139819824955836",
	Patches_Dirty4 = "rbxassetid://102560781060340",
	Phoenix = "rbxassetid://118082407857643",
	Phoenix_Dirty1 = "rbxassetid://132833230431582",
	Phoenix_Dirty2 = "rbxassetid://126788086927816",
	Phoenix_Dirty3 = "rbxassetid://109785083182074",
	Phoenix_Dirty4 = "rbxassetid://109761525322539",
	Prism = "rbxassetid://74332001223114",
	Prism_Dirty1 = "rbxassetid://77142244148141",
	Prism_Dirty2 = "rbxassetid://100818351454303",
	Prism_Dirty3 = "rbxassetid://122558099778552",
	Prism_Dirty4 = "rbxassetid://84651845088842",
	Rosette = "rbxassetid://123002968671356",
	Rosette_Dirty1 = "rbxassetid://103391589010434",
	Rosette_Dirty2 = "rbxassetid://82402858139633",
	Rosette_Dirty3 = "rbxassetid://138974850982583",
	Rosette_Dirty4 = "rbxassetid://92332868749907",
	Sherbet = "rbxassetid://124924090636385",
	Sherbet_Dirty1 = "rbxassetid://102861276283434",
	Sherbet_Dirty2 = "rbxassetid://80910111657134",
	Sherbet_Dirty3 = "rbxassetid://99309578237973",
	Sherbet_Dirty4 = "rbxassetid://89391291978262",
	Smudge = "rbxassetid://71528379538305",
	Smudge_Dirty1 = "rbxassetid://139293158007169",
	Smudge_Dirty2 = "rbxassetid://102294176625024",
	Smudge_Dirty3 = "rbxassetid://70646736832447",
	Smudge_Dirty4 = "rbxassetid://81708011101647",
	Starcoat = "rbxassetid://73756232054918",
	Starcoat_Dirty1 = "rbxassetid://132431920637167",
	Starcoat_Dirty2 = "rbxassetid://75087967863053",
	Starcoat_Dirty3 = "rbxassetid://117207608160037",
	Starcoat_Dirty4 = "rbxassetid://84400608270214",
	Stardust = "rbxassetid://116822669982867",
	Stardust_Dirty1 = "rbxassetid://72063351520159",
	Stardust_Dirty2 = "rbxassetid://91254485760597",
	Stardust_Dirty3 = "rbxassetid://138588632614896",
	Stardust_Dirty4 = "rbxassetid://135021406840570",
	Toffee = "rbxassetid://130371035242121",
	Toffee_Dirty1 = "rbxassetid://119739945379078",
	Toffee_Dirty2 = "rbxassetid://85593504689652",
	Toffee_Dirty3 = "rbxassetid://127159878345036",
	Toffee_Dirty4 = "rbxassetid://78826708044535",
	Tux = "rbxassetid://109271146277726",
	Tux_Dirty1 = "rbxassetid://118450788350304",
	Tux_Dirty2 = "rbxassetid://118286051415343",
	Tux_Dirty3 = "rbxassetid://81178407753904",
	Tux_Dirty4 = "rbxassetid://80784584092912",
	WhiteTiger = "rbxassetid://85918010213265",
	WhiteTiger_Dirty1 = "rbxassetid://118681560108494",
	WhiteTiger_Dirty2 = "rbxassetid://111573284250160",
	WhiteTiger_Dirty3 = "rbxassetid://105265029405232",
	WhiteTiger_Dirty4 = "rbxassetid://123255647273640",
	-- the 20 moreCats cats, clean and at dirt levels 1 to 4 (switch moreCats, #1274; Model-Agent PR 1302 renders, PR 1315,
	-- group upload 2026-11-30)
	Acorn = "rbxassetid://77265033675128",
	Acorn_Dirty1 = "rbxassetid://136859052536015",
	Acorn_Dirty2 = "rbxassetid://117834744147544",
	Acorn_Dirty3 = "rbxassetid://80108859208622",
	Acorn_Dirty4 = "rbxassetid://79612073148826",
	Aurora = "rbxassetid://90571191855430",
	Aurora_Dirty1 = "rbxassetid://121824878136029",
	Aurora_Dirty2 = "rbxassetid://99208297747456",
	Aurora_Dirty3 = "rbxassetid://76721162011735",
	Aurora_Dirty4 = "rbxassetid://92344182871160",
	Biscuit = "rbxassetid://80251146477465",
	Biscuit_Dirty1 = "rbxassetid://110588831326517",
	Biscuit_Dirty2 = "rbxassetid://74572608927003",
	Biscuit_Dirty3 = "rbxassetid://104537674117427",
	Biscuit_Dirty4 = "rbxassetid://80725975278021",
	Bluebell = "rbxassetid://139011043654182",
	Bluebell_Dirty1 = "rbxassetid://101927479109155",
	Bluebell_Dirty2 = "rbxassetid://110318121766647",
	Bluebell_Dirty3 = "rbxassetid://113366652088905",
	Bluebell_Dirty4 = "rbxassetid://96588761523860",
	Bramble = "rbxassetid://134184220885956",
	Bramble_Dirty1 = "rbxassetid://95858827116902",
	Bramble_Dirty2 = "rbxassetid://106343376649439",
	Bramble_Dirty3 = "rbxassetid://100444737632610",
	Bramble_Dirty4 = "rbxassetid://102009568128701",
	Copper = "rbxassetid://85236104325604",
	Copper_Dirty1 = "rbxassetid://91081074904247",
	Copper_Dirty2 = "rbxassetid://132209879725403",
	Copper_Dirty3 = "rbxassetid://91471716603115",
	Copper_Dirty4 = "rbxassetid://114362097812920",
	Cosmo = "rbxassetid://121110155576410",
	Cosmo_Dirty1 = "rbxassetid://140585483143540",
	Cosmo_Dirty2 = "rbxassetid://87278589511801",
	Cosmo_Dirty3 = "rbxassetid://70623127145946",
	Cosmo_Dirty4 = "rbxassetid://86289306722753",
	Domino = "rbxassetid://114206335653902",
	Domino_Dirty1 = "rbxassetid://81122305300852",
	Domino_Dirty2 = "rbxassetid://89089421894683",
	Domino_Dirty3 = "rbxassetid://125712469673681",
	Domino_Dirty4 = "rbxassetid://106729197698372",
	Latte = "rbxassetid://117347111956154",
	Latte_Dirty1 = "rbxassetid://115683288710708",
	Latte_Dirty2 = "rbxassetid://86021848663610",
	Latte_Dirty3 = "rbxassetid://132636718689362",
	Latte_Dirty4 = "rbxassetid://78967483708191",
	Misty = "rbxassetid://113572906856671",
	Misty_Dirty1 = "rbxassetid://140588205394977",
	Misty_Dirty2 = "rbxassetid://109192326138096",
	Misty_Dirty3 = "rbxassetid://131948874361724",
	Misty_Dirty4 = "rbxassetid://106574607663510",
	Mocha = "rbxassetid://130387387355598",
	Mocha_Dirty1 = "rbxassetid://121005039750076",
	Mocha_Dirty2 = "rbxassetid://100332188515035",
	Mocha_Dirty3 = "rbxassetid://105360112291406",
	Mocha_Dirty4 = "rbxassetid://97698598556359",
	Mossy = "rbxassetid://78985591690669",
	Mossy_Dirty1 = "rbxassetid://96294295708754",
	Mossy_Dirty2 = "rbxassetid://107969826906596",
	Mossy_Dirty3 = "rbxassetid://73065064892247",
	Mossy_Dirty4 = "rbxassetid://90568770010200",
	Peaches = "rbxassetid://89105638571145",
	Peaches_Dirty1 = "rbxassetid://139005295344375",
	Peaches_Dirty2 = "rbxassetid://115316866536258",
	Peaches_Dirty3 = "rbxassetid://118934406144455",
	Peaches_Dirty4 = "rbxassetid://74714100428358",
	Pepper = "rbxassetid://102438953612201",
	Pepper_Dirty1 = "rbxassetid://118326075193966",
	Pepper_Dirty2 = "rbxassetid://103768217454426",
	Pepper_Dirty3 = "rbxassetid://133487057252581",
	Pepper_Dirty4 = "rbxassetid://72913868498033",
	Pumpkin = "rbxassetid://104802226594976",
	Pumpkin_Dirty1 = "rbxassetid://127519544759462",
	Pumpkin_Dirty2 = "rbxassetid://136334649248399",
	Pumpkin_Dirty3 = "rbxassetid://140250822154545",
	Pumpkin_Dirty4 = "rbxassetid://123721466632001",
	Seafoam = "rbxassetid://78109808898141",
	Seafoam_Dirty1 = "rbxassetid://122833186712701",
	Seafoam_Dirty2 = "rbxassetid://125340470986398",
	Seafoam_Dirty3 = "rbxassetid://134783146429430",
	Seafoam_Dirty4 = "rbxassetid://128615685147234",
	Smoky = "rbxassetid://85161268987713",
	Smoky_Dirty1 = "rbxassetid://122979802383908",
	Smoky_Dirty2 = "rbxassetid://94620150232843",
	Smoky_Dirty3 = "rbxassetid://73001769552779",
	Smoky_Dirty4 = "rbxassetid://131811610288627",
	Sprinkles = "rbxassetid://125658853943013",
	Sprinkles_Dirty1 = "rbxassetid://73435887933832",
	Sprinkles_Dirty2 = "rbxassetid://95576670131140",
	Sprinkles_Dirty3 = "rbxassetid://121112939406083",
	Sprinkles_Dirty4 = "rbxassetid://138341061072751",
	Sunbeam = "rbxassetid://120450987545993",
	Sunbeam_Dirty1 = "rbxassetid://72821995285726",
	Sunbeam_Dirty2 = "rbxassetid://112003192053391",
	Sunbeam_Dirty3 = "rbxassetid://97423436552218",
	Sunbeam_Dirty4 = "rbxassetid://114935038435481",
	Tigerlily = "rbxassetid://126678821947051",
	Tigerlily_Dirty1 = "rbxassetid://128102111742765",
	Tigerlily_Dirty2 = "rbxassetid://119012711187064",
	Tigerlily_Dirty3 = "rbxassetid://123043935450496",
	Tigerlily_Dirty4 = "rbxassetid://91274194914245",
	-- the eight new coats (newCoats, issues 1770 and 1887), clean and at dirt levels 1 to 4: Model-Agent's PR 1908,
	-- group upload run 47706917390
	Firefly = "rbxassetid://75628758875712",
	Firefly_Dirty1 = "rbxassetid://74943242763644",
	Firefly_Dirty2 = "rbxassetid://73110219913919",
	Firefly_Dirty3 = "rbxassetid://129665607107207",
	Firefly_Dirty4 = "rbxassetid://97474535465509",
	HarvestMoon = "rbxassetid://138502317148531",
	HarvestMoon_Dirty1 = "rbxassetid://76838962163461",
	HarvestMoon_Dirty2 = "rbxassetid://110704469944180",
	HarvestMoon_Dirty3 = "rbxassetid://119498989706232",
	HarvestMoon_Dirty4 = "rbxassetid://95275398180649",
	Maple = "rbxassetid://103903395188742",
	Maple_Dirty1 = "rbxassetid://114203072567372",
	Maple_Dirty2 = "rbxassetid://134816258721259",
	Maple_Dirty3 = "rbxassetid://138687360278242",
	Maple_Dirty4 = "rbxassetid://116685376472951",
	Peppermint = "rbxassetid://133335978599909",
	Peppermint_Dirty1 = "rbxassetid://103688772469211",
	Peppermint_Dirty2 = "rbxassetid://136808192063774",
	Peppermint_Dirty3 = "rbxassetid://89930941035704",
	Peppermint_Dirty4 = "rbxassetid://125049164654650",
	Pharaoh = "rbxassetid://110576371772265",
	Pharaoh_Dirty1 = "rbxassetid://120955008432686",
	Pharaoh_Dirty2 = "rbxassetid://116133522948754",
	Pharaoh_Dirty3 = "rbxassetid://77847689217619",
	Pharaoh_Dirty4 = "rbxassetid://71269537306239",
	Splash = "rbxassetid://124363217772341",
	Splash_Dirty1 = "rbxassetid://84538334343631",
	Splash_Dirty2 = "rbxassetid://76794410285330",
	Splash_Dirty3 = "rbxassetid://71980294606827",
	Splash_Dirty4 = "rbxassetid://111627858322131",
	Toadstool = "rbxassetid://91485622977358",
	Toadstool_Dirty1 = "rbxassetid://123912816340928",
	Toadstool_Dirty2 = "rbxassetid://86280399404763",
	Toadstool_Dirty3 = "rbxassetid://112581522914718",
	Toadstool_Dirty4 = "rbxassetid://107025915434837",
	Wisp = "rbxassetid://139608433176012",
	Wisp_Dirty1 = "rbxassetid://122615793295421",
	Wisp_Dirty2 = "rbxassetid://115890170623322",
	Wisp_Dirty3 = "rbxassetid://137565469300721",
	Wisp_Dirty4 = "rbxassetid://117178706447416",
	-- the eight crate pets under their new names (issue 883, Model-Agent's PR 962), group owned
	Clover = "rbxassetid://77963078642728", -- redrawn 2026-11-27 (Model-Agent PR 997)
	Ghost = "rbxassetid://85397860599687",
	Ooze = "rbxassetid://129987399664489",
	Glitch = "rbxassetid://80341127367421", -- redrawn 2026-11-27 (Model-Agent PR 997)
	Angler = "rbxassetid://107617453014958",
	Nebula = "rbxassetid://120978306165975", -- face redone, re-uploaded 2026-11-30 (PR 1315)
	Dragon = "rbxassetid://119730475255717",
	Blaze = "rbxassetid://133643213662061",
} :: { [string]: string }

-- The stand-in glyph for a cat with no image yet; the cat glyph when not listed. One code point each: a joined emoji
-- such as the black cat (cat + zero width joiner + black square) splits into two glyphs on some phones (Sync-Agent).
Portraits.GLYPHS = {
	Suds = "🐈",
} :: { [string]: string }

local TILE_TINT = 0.55 -- how far the stand-in tile's rarity colour is lightened toward white

-- The picture for `cat` at dirt level `dirt` (1 to 4, DirtRules): "<Cat>_Dirty<n>" when uploaded, else the nearest
-- lower level that is, else the clean picture; "" when there is none yet (the stand-in draws).
function Portraits.imageFor(cat: string, dirt: number?): string
	local level = dirt or 0
	while level >= 1 do
		local dirty: string? = Portraits.IMAGES[`{cat}_Dirty{level}`]
		if dirty ~= nil and dirty ~= "" then
			return dirty
		end
		level -= 1
	end
	return Portraits.IMAGES[cat] or ""
end

-- Puts `cat`'s portrait inside `parent` on a tile framed in the rarity's colour, filling it, and returns the tile.
-- `round` draws a round face with no frame of its own (the HUD's waiting faces, whose button has the outline).
-- `dirt` shows the cat at that dirt level when its picture exists (the bench card, switch dirtLevels).
function Portraits.draw(
	cat: string,
	rarity: string,
	parent: GuiObject,
	round: boolean?,
	dirt: number?
): Frame
	local old = parent:FindFirstChild("Portrait")
	if old then
		old:Destroy()
	end
	local colour = Kit.RARITY[rarity] or Kit.RARITY.Common
	local tile = Instance.new("Frame")
	tile.Name = "Portrait"
	tile.Size = UDim2.fromScale(1, 1)
	tile.BackgroundColor3 = colour:Lerp(Kit.WHITE, TILE_TINT)
	Kit.corner(tile, UDim.new(if round then 0.5 else 0.14, 0))
	if not round then
		local frame = Kit.stroke(tile, 4)
		frame.Color = Kit.INK
	end
	local image = Portraits.imageFor(cat, dirt)
	local function glyphIn()
		local glyph = Instance.new("TextLabel")
		glyph.Name = "Glyph"
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Size = UDim2.fromScale(0.7, 0.7)
		glyph.Text = Portraits.GLYPHS[cat] or "🐱"
		glyph.TextScaled = true -- an emoji stand-in, not words: it fills its tile
		glyph.ZIndex = tile.ZIndex
		glyph.Parent = tile
	end
	if image ~= "" and not Icons.hasFailed(image) then
		local label = Instance.new("ImageLabel")
		label.Name = "Image"
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(0.92, 0.92)
		label.Image = image
		label.ScaleType = Enum.ScaleType.Fit
		label.Parent = tile
		-- a portrait that will not load shows its emoji, never a bare tinted circle (issue 1034)
		Icons.onFail(label, image, function()
			label:Destroy()
			glyphIn()
		end)
	else
		glyphIn()
	end
	tile.Parent = parent
	return tile
end

return Portraits
