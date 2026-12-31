--!strict
-- The BAG lists unused items and gear. HEROES holds unopened Secret+ copies and sealed skins; sealed gamepasses are in
-- MISC (owner, 2026-12-31). USE asks before consuming one copy to unlock a hero or skin, add a grade or turn a pass on.
-- Its tile on the left rail has a red dot while something new waits (NEWS), and it opens on that.
-- - Left: a search box, rarest first, and a grid. Items that stack (BagItems: eggs, scrolls, emblem
--   tokens) are one tile each with how many you have, shown only when you have some; gear is one
--   tile a piece, with its grade and who wears it.
-- - Right: the chosen tile's details: its picture, name, rarity and kind, what it does (a piece's
--   stats), where it's found, how many you have (or who wears the piece), and its button:
--   - USE on an egg hatches one (the PETS hatch reveal);
--   - USE on a scroll or an emblem token, and EQUIP on gear, open CHOOSE HERO (HeroChooser): a
--     scroll's XP goes to the hero picked there, an emblem token opens EMBLEMS on it, and gear goes
--     on to the compare screen (GearCompare), whose EQUIP puts it on;
--   - OPEN on ore or a chapter's crafting material opens Heroes > UPGRADE > GEAR on REFORGE, or on
--     CRAFT with that chapter's pieces (owner, 2026-12-11);
--   - USE on mythic tokens, with SummonConfig.CRAFT_TOKENS or more, opens CRAFT MYTHIC
--     (MythicCrafter), and the hero a craft gives gets the summon reveal (owner, 2026-12-16).
--   Gear also has LOCK (UNLOCK on a locked piece; owner, 2026-12-28): a locked piece has a padlock
--   and can't be sold, ticked, used as a Limit Break copy or traded until it's unlocked.
-- - The GEAR tab's bar sells gear the way the Pets menu sells pets (owner, 2026-12-24), all of it
--   free: SELL (the chosen piece) and MULTI SELL (tick pieces, or a whole rarity with the row that
--   opens under the bar, then SELL sells them all). SELL asks "SURE?" first; a worn or locked piece
--   can't be sold. MULTI SELL is CANCEL while it's on.
-- - The bar's AUTO SELL needs the Auto Sell pass (owner, 2026-12-24): without it the button has a
--   lock and a tap opens the pass's purchase. It opens the AUTO SELL screen: the rarity-by-grade
--   grid (AutoSellGrid) of drops sold the moment they drop.
-- Back arrows go one screen back; X closes the BAG. Items without art yet show a letter on their
-- rarity's color.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BagItems = require(ReplicatedStorage.Features.Bag.BagItems)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local StatChips = require(script.Parent.Parent.UI.StatChips)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local RarityTicks = require(script.Parent.Parent.UI.RarityTicks)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AutoSellGrid = require(script.Parent.Parent.Gear.AutoSellGrid)
local GearTile = require(script.Parent.Parent.Gear.GearTile)
local ArenaMenu = require(script.Parent.Parent.Arena.ArenaMenu)
local BagArt = require(script.Parent.BagArt)
local GearCompare = require(script.Parent.GearCompare)
local HeroChooser = require(script.Parent.HeroChooser)
local ItemWindow = require(script.Parent.ItemWindow)
local MythicCrafter = require(script.Parent.MythicCrafter)
local CrystalScene = require(script.Parent.Parent.Raids.CrystalScene)
local SummonReveal = require(script.Parent.Parent.Summon.SummonReveal)

type PlayerView = PlayerDataTypes.PlayerView
type Tab = BagItems.Tab
type TabName = "All" | Tab
type Entry = BagArt.Entry
type Picture = BagArt.Picture
-- One BAG screen shows at a time.
type Screen = "Bag" | "ConfirmHero" | "Choose" | "Compare" | "AutoSell" | "Craft"

local COLORS = SuperheroTheme.COLORS
local GRADE_COLORS = MenuKit.GRADE_COLORS

-- The grid: tiles across, the gap between them in pixels, and a tile's width over its height.
local GRID_COLUMNS = 5
local GRID_GAP = 8
local TILE_ASPECT = 0.82
local DESC_TEXT_RATIO = 0.034
-- The grid's top, and with MULTI SELL's rarity row (RarityTicks) above it.
local LIST_TOP = 0.09
local LIST_TOP_MULTI = 0.218
-- How long SELL waits on "SURE?" for the second tap.
local SELL_CONFIRM_TIME = 3
-- The gap between the details' STATS, PASSIVE and ability cards, a share of their height.
local CARD_GAP = 0.024

local TABS: { { key: TabName, title: string } } = {
	-- Owner, 2026-12-18: gear, eggs, misc, scrolls, heroes.
	{ key = "All", title = "ALL" },
	{ key = "Gear", title = "GEAR" },
	{ key = "Eggs", title = "EGGS" },
	{ key = "Misc", title = "MISC" },
	{ key = "Scrolls", title = "SCROLLS" },
	{ key = "Heroes", title = "HEROES" },
}
-- Within a rarity, the ALL tab lists the tabs' things in this order (the tabs' order).
local TAB_ORDER: { [string]: number } = { Gear = 0, Eggs = 1, Misc = 2, Scrolls = 3, Heroes = 4 }
local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }

local TAB_ACTIVE = SuperheroTheme.BUTTONS.Gold
local TAB_IDLE = SuperheroTheme.BUTTONS.Cobalt
local ACTION = SuperheroTheme.BUTTONS.Gold
-- The items whose button says OPEN.
local OPENS = { "Hatch", "Gear", "LootBag", "GuildBag" }
-- USE on mythic tokens while there are too few to craft.
local ACTION_LOCKED = SuperheroTheme.BUTTONS.Disabled
-- The GEAR tab's AUTO SELL, SELL and MULTI SELL.
local SELL_PALETTE = SuperheroTheme.BUTTONS.Red
-- AUTO SELL without its pass.
local PASS_LOCKED = SuperheroTheme.BUTTONS.Purple
-- MULTI SELL's CANCEL.
local CANCEL = SuperheroTheme.BUTTONS.Red
-- What puts the red dot on the BAG's tile until it's opened, by the item's USE: what a purchase, a gift, a trade or a
-- recruit brings, not what fights drop all day.
local NEWS = { "Hero", "Skin", "Pass", "Recruit", "GuildBag" }
local FORGE_ACTION: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 166, 76),
	mid = Color3.fromRGB(218, 92, 32),
	deep = Color3.fromRGB(132, 42, 16),
	text = COLORS.White,
	slice = UiIcons.Slices.Buttons.Ember,
}

export type Callbacks = {
	-- The BAG closed: the battle picks up new levels and gear (SetTeam).
	onClose: () -> (),
	-- OPEN on an egg: close the BAG and open PETS on the HATCHERY tab.
	onHatchery: () -> (),
	-- USE on a scroll: one `kind` scroll's XP to the hero.
	onUseScroll: (heroId: string, kind: string) -> (),
	-- EQUIP on the compare screen. gearAnswered passes the server's answer back.
	onEquip: (pieceId: number, heroId: string) -> (),
	-- USE on an emblem token, then a hero: open EMBLEMS on it (the BAG hides; resume shows it again).
	onEmblems: (heroId: string) -> (),
	-- USE on ore or a crafting material: open GEAR on `tab` (and `act`'s `chapter`'s pieces) (the BAG
	-- hides; resume shows it again).
	onGear: (tab: "Reforge" | "Craft", act: number?, chapter: number?) -> (),
	-- AUTO SELL's ticked boxes changed: every ticked box. autoSellAnswered passes the answer back.
	onAutoSell: (keys: { string }) -> (),
	-- The locked AUTO SELL was tapped: opens the pass's Roblox purchase.
	onBuyPass: (passId: string) -> (),
	-- SELL on one piece or the ticked ones. gearAnswered passes the server's answer back ("Sold" or
	-- "Refused").
	onSell: (ids: { number }) -> (),
	-- LOCK or UNLOCK on a piece. gearAnswered passes the server's answer back ("Locked" or
	-- "LockRefused").
	onLock: (pieceId: number, locked: boolean) -> (),
	-- Loot is granted by the server, once per accepted request.
	onOpenBag: (bagId: string, all: boolean) -> (),
	-- USE on a Lucky Recruit: close the BAG and open RECRUIT, where the player picks the banner.
	onRecruit: () -> (),
	-- USE on an Arena Ticket: close the BAG and open the ARENA.
	onArena: () -> (),
	-- A boss ticket: the guild's WAR ROOM.
	onGuildBoss: () -> (),
	-- CRAFT MYTHIC's CRAFT on a hero. craftAnswered passes the server's answer back.
	onCraft: (heroId: string) -> (),
	onUseHeroItem: (heroId: string, expectedGrade: number) -> (),
	-- USE ONE on a sealed skin. skinItemAnswered passes the server's answer back.
	onUseSkinItem: (skinId: string) -> (),
	-- USE ONE on a sealed gamepass. passAnswered passes the server's answer back.
	onUsePass: (passId: string) -> (),
	-- Something new waits in the BAG (NEWS), or the player has opened it since.
	onFresh: (fresh: boolean) -> (),
}

type Tile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	count: TextLabel,
	wornBy: TextLabel,
	rarity: string,
	rarityColor: Color3,
	-- A piece's grade badge and letter (a reforge can change them).
	gradeBadge: Frame?,
	gradeLetter: TextLabel?,
	-- A piece's equipped hero portrait icon in the top-right corner.
	heroBadge: MenuKit.HeroBadge?,
	-- A piece's padlock, shown while it's locked.
	lockBadge: Frame?,
	-- A piece's MULTI SELL tick box, and the tick in it.
	markBox: Frame?,
	markTick: ImageLabel?,
}

type Details = {
	panelRimGradient: UIGradient,
	filled: Frame,
	empty: TextLabel,
	pedestalRimGradient: UIGradient,
	pedestalPlateGradient: UIGradient,
	pedestalGlow: Frame,
	picture: Picture,
	gradeBadge: Frame,
	gradeText: TextLabel,
	levelBadge: Frame,
	levelBadgeText: TextLabel,
	heroBadge: MenuKit.HeroBadge,
	lockBadge: Frame,
	rarityBadge: SuperheroTheme.RarityBadge,
	kindPill: Frame,
	kindPillStroke: UIStroke,
	kindText: TextLabel,
	name: TextLabel,
	gearMeta: Frame,
	levelPill: Frame,
	levelPillStroke: UIStroke,
	levelPillText: TextLabel,
	rollLabel: TextLabel,
	rollFill: Frame,
	itemMeta: Frame,
	itemMetaText: TextLabel,
	gearBody: Frame,
	statsBonusLabel: TextLabel,
	statChips: StatChips.StatChips,
	passiveCard: Frame,
	passiveName: TextLabel,
	passiveDesc: TextLabel,
	abilityCard: Frame,
	abilityStroke: UIStroke,
	abilityAccent: Frame,
	abilityName: TextLabel,
	abilityCooldown: TextLabel,
	abilityDesc: TextLabel,
	itemBody: Frame,
	about: TextLabel,
	found: TextLabel,
	action: SuperheroTheme.ArcadeButton,
	openAll: SuperheroTheme.ArcadeButton,
	lockButton: SuperheroTheme.ArcadeButton,
	forgeButton: SuperheroTheme.ArcadeButton,
	fitDescriptions: () -> (),
	resetScroll: (shown: string) -> (),
	body: Frame,
}

export type BagMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	tabs: { [TabName]: SuperheroTheme.ArcadeButton },
	tab: TabName,
	searchWrap: Frame,
	search: TextBox,
	countLabel: TextLabel,
	list: ScrollingFrame,
	grid: UIGridLayout,
	listEmpty: TextLabel,
	tiles: { [string]: Tile },
	details: Details,
	chooser: HeroChooser.HeroChooser,
	compare: GearCompare.GearCompare,
	crafter: MythicCrafter.MythicCrafter,
	heroConfirm: SuperheroTheme.Modal,
	heroPending: boolean,
	-- The newest thing (BagItems' id) that came since the BAG was last open.
	fresh: string?,
	-- Where the summon reveal plays for a crafted hero (over the menus).
	revealLayer: Frame?,
	-- AUTO SELL: the GEAR tab's button, its screen and grid, and the changes sent and not answered
	-- yet (the grid waits for them all, so quick taps don't flicker back).
	sortLabel: TextLabel,
	autoSellButton: SuperheroTheme.ArcadeButton,
	autoSellModal: SuperheroTheme.Modal,
	autoSell: AutoSellGrid.AutoSellGrid,
	autoSellPending: number,
	-- SELL and MULTI SELL: their buttons and the rarity row, whether MULTI SELL is on and the ticked
	-- tiles' keys, the pieces SELL asked "SURE?" about (saleKey; a second tap sells them), and
	-- whether a sale waits for the server.
	sellButton: SuperheroTheme.ArcadeButton,
	multiButton: SuperheroTheme.ArcadeButton,
	rarityTicks: RarityTicks.RarityTicks,
	multi: boolean,
	marked: { [string]: boolean },
	sellArmed: string?,
	sellPending: boolean,
	view: PlayerView?,
	-- The chosen tile's key, and its place in the grid: when it's sold, the one that takes its place
	-- is chosen, never the best piece at the top.
	selected: string?,
	selectedAt: number,
	-- The screen showing (nil while the BAG is closed), and the one `resume` goes back to.
	screen: Screen?,
	resumeScreen: Screen,
	-- The entry CHOOSE HERO and the compare screen are for.
	using: Entry?,
	-- Waiting for the server: an EQUIP.
	equipping: boolean,
	opening: boolean,
}

local BagMenu = {}

-- Everything to show, rarest first: within a rarity in the tabs' order (TAB_ORDER), gear by grade,
-- then by name.
local function entries(view: PlayerView): { Entry }
	local list: { Entry } = {}
	for _, item in BagItems do
		local count = item.count(view)
		if count > 0 then
			table.insert(list, {
				key = `item:{item.id}`,
				name = item.name,
				rarity = item.rarity,
				tab = item.tab,
				item = item,
				piece = nil,
				count = count,
			})
		end
	end
	for _, piece in view.gear do
		local definition = GearDefinitions[piece.gearId]
		if definition then
			table.insert(list, {
				-- With the gear in it: admin mode swaps in its own save, whose piece ids start over.
				key = `gear:{piece.id}:{piece.gearId}`,
				name = definition.name,
				rarity = definition.rarity,
				tab = "Gear",
				item = nil,
				piece = piece,
				count = 1,
			})
		end
	end
	local function grade(entry: Entry): number
		local piece = entry.piece
		return if piece then GRADE_RANK[GearStats.grade(piece.quality)] else 0
	end
	-- A crafting material's place in the story, act by act; 0 for anything else, which goes first.
	local function storyPlace(entry: Entry): number
		local item = entry.item
		return if item and item.chapter then (item.act or 1) * 100 + item.chapter else 0
	end
	table.sort(list, function(a: Entry, b: Entry): boolean
		local aRarity = MenuKit.RARITY_RANK[a.rarity] or 0
		local bRarity = MenuKit.RARITY_RANK[b.rarity] or 0
		if aRarity ~= bRarity then
			return aRarity > bRarity
		end
		if a.tab ~= b.tab then
			return TAB_ORDER[a.tab] < TAB_ORDER[b.tab]
		end
		if grade(a) ~= grade(b) then
			return grade(a) > grade(b)
		end
		if storyPlace(a) ~= storyPlace(b) then
			return storyPlace(a) < storyPlace(b)
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		local aPiece, bPiece = a.piece, b.piece
		if aPiece and bPiece and aPiece.quality ~= bPiece.quality then
			return aPiece.quality > bPiece.quality
		end
		return a.key < b.key
	end)
	return list
end

-- The entries the current tab and search show.
local function shown(menu: BagMenu, all: { Entry }): { Entry }
	local query = string.lower(menu.search.Text)
	local list = {}
	for _, entry in all do
		local inTab = menu.tab == "All" or entry.tab == menu.tab
		local matches = query == "" or string.find(string.lower(entry.name), query, 1, true) ~= nil
		if inTab and matches then
			table.insert(list, entry)
		end
	end
	return list
end

local function buildTile(entry: Entry, list: ScrollingFrame): Tile
	local rarityColor = COLORS.Rarity[entry.rarity] or COLORS.Steel

	local button = Instance.new("TextButton")
	button.Name = entry.key
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	local rimGradient = SuperheroTheme.gradient(button, COLORS.White, COLORS.White, 90)
	local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = button
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.styleRarityPlate(plateGradient, entry.rarity)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	-- The rarity's light rising from the bottom of the tile.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = rarityColor
	glow.BackgroundTransparency = 0.55
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.95),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow
	SuperheroTheme.styleRarityGlow(glow, entry.rarity, true)

	-- A hero (or one in a skin) stands on the name's divider, as big as the tile allows; anything else floats
	-- above it.
	local isHero = entry.item ~= nil and (entry.item.heroId ~= nil or entry.item.skinId ~= nil)
	local picture = BagArt.buildPicture(
		plate,
		UDim2.fromScale(0.5, if isHero then 0.41 else 0.37),
		if isHero then UDim2.fromScale(0.9, 0.72) else UDim2.fromScale(0.68, 0.48),
		8
	)
	BagArt.showEntry(picture, entry)
	SuperheroTheme.styleCard(glow, picture.image, entry.rarity, "Item")

	-- Top left: a piece's grade; top right: the equipped hero's icon.
	local piece = entry.piece
	local tileGrade: Frame? = nil
	local tileLetter: TextLabel? = nil
	local tileHeroBadge: MenuKit.HeroBadge? = nil
	local tileLockBadge: Frame? = nil
	if piece then
		local grade = GearStats.grade(piece.quality)
		local gradeBadge = Instance.new("Frame")
		tileGrade = gradeBadge
		gradeBadge.Name = "Grade"
		gradeBadge.Position = UDim2.fromScale(0.04, 0.03)
		gradeBadge.Size = UDim2.fromScale(0.26, 0.19)
		gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
		gradeBadge.BorderSizePixel = 0
		gradeBadge.ZIndex = 10
		gradeBadge.Parent = plate
		SuperheroTheme.corner(gradeBadge, 2)
		SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)
		tileLetter = SuperheroTheme.text(
			"Letter",
			grade,
			COLORS.White,
			UDim2.fromScale(0.05, 0.06),
			UDim2.fromScale(0.9, 0.88),
			gradeBadge,
			{ strokeThickness = 1.4, zIndex = 11 }
		)
		tileHeroBadge =
			MenuKit.heroBadge(plate, UDim2.fromScale(0.96, 0.03), UDim2.fromScale(0.32, 0.32), 10, COLORS.Cyan)
		tileLockBadge = MenuKit.lockBadge(plate, GearTile.LOCK_POSITION, GearTile.LOCK_SIZE, 10)
	end

	-- How many (a stack), or power-up level under grade (a piece).
	local count = SuperheroTheme.text(
		"Count",
		"",
		COLORS.White,
		if piece then UDim2.fromScale(0.04, 0.23) else UDim2.fromScale(0.3, 0.635),
		if piece then UDim2.fromScale(0.35, 0.13) else UDim2.fromScale(0.66, 0.14),
		plate,
		{
			align = if piece then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			strokeThickness = if piece then 1.4 else 1.6,
			zIndex = 10,
		}
	)
	local wornBy = SuperheroTheme.text(
		"WornBy",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.66),
		UDim2.fromScale(0.92, 0.11),
		plate,
		{ strokeThickness = 1.3, zIndex = 10 }
	)
	SuperheroTheme.text(
		"Name",
		string.upper(entry.name),
		COLORS.White,
		UDim2.fromScale(0.04, 0.8),
		UDim2.fromScale(0.92, 0.15),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	-- Top right, where a worn piece has its hero: MULTI SELL's tick box, as the pets have.
	local markBox: Frame? = nil
	local markTick: ImageLabel? = nil
	if piece then
		local box = Instance.new("Frame")
		markBox = box
		box.Name = "Mark"
		box.AnchorPoint = Vector2.new(1, 0)
		box.Position = UDim2.fromScale(0.96, 0.03)
		box.Size = UDim2.fromScale(0.28, 0.2)
		box.BorderSizePixel = 0
		box.Visible = false
		box.ZIndex = 10
		box.Parent = plate
		SuperheroTheme.corner(box, 2)
		SuperheroTheme.stroke(box, COLORS.White, 1.4)
		local tick =
			SuperheroTheme.icon("Tick", UiIcons.Check, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), box, true)
		markTick = tick
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.ZIndex = 11
	end

	return {
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		count = count,
		wornBy = wornBy,
		rarity = entry.rarity,
		rarityColor = rarityColor,
		gradeBadge = tileGrade,
		gradeLetter = tileLetter,
		heroBadge = tileHeroBadge,
		lockBadge = tileLockBadge,
		markBox = markBox,
		markTick = markTick,
	}
end

-- `marked`: ticked for MULTI SELL, or nil while that's off (no tick box).
local function styleTile(tile: Tile, entry: Entry, view: PlayerView, selected: boolean, marked: boolean?)
	local piece = entry.piece
	-- A piece shows its power-up level (+0 shows nothing); a stack, how many.
	tile.count.Text = if piece
		then (if piece.level > 0 then `+{piece.level}` else "")
		else `x{MenuKit.withCommas(entry.count)}`
	tile.count.TextColor3 = if piece then COLORS.GoldLight else COLORS.White
	local gradeBadge = tile.gradeBadge
	local gradeLetter = tile.gradeLetter
	if piece and gradeBadge and gradeLetter then
		local grade = GearStats.grade(piece.quality)
		gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
		gradeLetter.Text = grade
	end
	local heroBadge = tile.heroBadge
	if heroBadge then
		local heroId = if piece and piece.hero ~= "" then piece.hero else nil
		local heroSave = if heroId then view.heroes[heroId] else nil
		MenuKit.showHeroBadge(
			heroBadge,
			heroId,
			if heroSave then heroSave.ascended else nil,
			nil,
			if heroSave then heroSave.skin else nil
		)
	end
	tile.wornBy.Text = if piece and piece.hero ~= "" then `ON {BagArt.heroName(piece.hero)}` else ""
	local lockBadge = tile.lockBadge
	if lockBadge then
		lockBadge.Visible = piece ~= nil and piece.locked == true
	end
	local markBox, markTick = tile.markBox, tile.markTick
	if piece and markBox and markTick then
		markBox.Visible = marked ~= nil and GearUpgrade.canSell(piece)
		markBox.BackgroundColor3 = if marked then COLORS.Crimson else COLORS.Ink
		markBox.BackgroundTransparency = if marked then 0 else 0.35
		markTick.Visible = marked == true
	end
	if marked then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.CrimsonLight, COLORS.Crimson)
		tile.rimStroke.Color = COLORS.CrimsonLight
		tile.rimStroke.Thickness = 2.5
	elseif selected then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	else
		SuperheroTheme.styleRarityRim(tile.rimGradient, tile.rarity)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	end
end

-- The grid's cells fill the list's width: GRID_COLUMNS across.
local function sizeGrid(menu: BagMenu)
	local list = menu.list
	local scale = BagArt.scaleAbove(list)
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_GAP * (GRID_COLUMNS + 1)
	if width <= 0 then
		return
	end
	local cellW = math.floor(width / GRID_COLUMNS)
	menu.grid.CellSize = UDim2.fromOffset(cellW, math.floor(cellW / TILE_ASPECT))
end

local function scrollingLabel(
	name: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	parent: Instance,
	zIndex: number
): (TextLabel, ScrollingFrame)
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = `{name}Scroll`
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.Position = position
	scroller.Size = size
	scroller.ScrollingDirection = Enum.ScrollingDirection.Y
	scroller.ScrollBarThickness = 4
	scroller.ScrollBarImageColor3 = COLORS.Gold
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroller.CanvasSize = UDim2.new()
	scroller.ZIndex = zIndex
	scroller.Parent = parent

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = scroller

	local label = SuperheroTheme.text(
		name,
		"",
		color,
		UDim2.new(),
		-- Clear of the scroll bar, which cut the last letter of a full line.
		UDim2.new(1, -10, 0, 0),
		scroller,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = zIndex + 1 }
	)
	label.TextScaled = false
	label.TextSize = 14
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	SuperheroTheme.growToText(label)
	return label, scroller
end

local function makeSubCard(
	name: string,
	position: UDim2,
	size: UDim2,
	accentColor: Color3,
	parent: Instance,
	zIndex: number
): (Frame, UIStroke, Frame)
	local card = Instance.new("Frame")
	card.Name = name
	card.BackgroundColor3 = COLORS.White
	card.BorderSizePixel = 0
	card.Position = position
	card.Size = size
	card.ClipsDescendants = true
	card.ZIndex = zIndex
	card.Parent = parent
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.gradient(card, Color3.fromRGB(24, 34, 66), Color3.fromRGB(13, 19, 40), 90)
	local stroke = SuperheroTheme.stroke(card, COLORS.Ink, 1.6)

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BackgroundColor3 = accentColor
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(0, 3, 1, 0)
	accent.ZIndex = zIndex + 1
	accent.Parent = card

	return card, stroke, accent
end

local function buildDetails(parent: Frame): Details
	local panel = SuperheroTheme.panel({
		name = "Details",
		position = UDim2.fromScale(0.635, 0.102),
		size = UDim2.fromScale(0.365, 0.898),
		parent = parent,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = Color3.fromRGB(26, 38, 72),
		bodyBottom = Color3.fromRGB(11, 16, 36),
		rimPixels = 3,
		rivets = true,
		zIndex = 6,
	})
	local body = panel.body

	local empty = SuperheroTheme.text(
		"Empty",
		"PICK SOMETHING TO SEE IT HERE",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.4),
		UDim2.fromScale(0.84, 0.12),
		body,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	empty.TextWrapped = true

	local filled = Instance.new("Frame")
	filled.Name = "Filled"
	filled.BackgroundTransparency = 1
	filled.Size = UDim2.fromScale(1, 1)
	filled.ZIndex = 7
	filled.Parent = body

	--------------------------------------------------------------------------------------------
	-- Top Showcase Header: Rarity-Framed Pedestal (left) + Identity & Telemetry (right)
	--------------------------------------------------------------------------------------------
	local pedestal = Instance.new("Frame")
	pedestal.Name = "Pedestal"
	pedestal.BackgroundColor3 = COLORS.White
	pedestal.BorderSizePixel = 0
	pedestal.Position = UDim2.fromScale(0.032, 0.022)
	pedestal.Size = UDim2.fromScale(0.295, 0.225)
	pedestal.ZIndex = 7
	pedestal.Parent = filled
	SuperheroTheme.corner(pedestal, 4)
	local pedestalRimGradient = SuperheroTheme.gradient(pedestal, COLORS.SteelLight, COLORS.SteelDeep, 90)
	SuperheroTheme.stroke(pedestal, COLORS.Ink, 2)
	local pedestalAspect = Instance.new("UIAspectRatioConstraint")
	pedestalAspect.AspectRatio = 1
	pedestalAspect.Parent = pedestal

	local pedestalPlate = Instance.new("Frame")
	pedestalPlate.Name = "Plate"
	pedestalPlate.BackgroundColor3 = COLORS.White
	pedestalPlate.BorderSizePixel = 0
	pedestalPlate.Position = UDim2.fromOffset(3, 3)
	pedestalPlate.Size = UDim2.new(1, -6, 1, -6)
	pedestalPlate.ClipsDescendants = true
	pedestalPlate.ZIndex = 8
	pedestalPlate.Parent = pedestal
	SuperheroTheme.corner(pedestalPlate, 3)
	local pedestalPlateGradient = SuperheroTheme.gradient(pedestalPlate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(pedestalPlate, COLORS.Ink, 1.2)
	SuperheroTheme.addHalftoneStrip(pedestalPlate, 10, true, 0.84)

	local pedestalGlow = Instance.new("Frame")
	pedestalGlow.Name = "Glow"
	pedestalGlow.BackgroundColor3 = COLORS.Rarity.Rare
	pedestalGlow.BackgroundTransparency = 0.5
	pedestalGlow.BorderSizePixel = 0
	pedestalGlow.Size = UDim2.fromScale(1, 1)
	pedestalGlow.ZIndex = 8
	pedestalGlow.Parent = pedestalPlate
	local pedestalGlowGrad = Instance.new("UIGradient")
	pedestalGlowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(1, 0.14),
	})
	pedestalGlowGrad.Rotation = 90
	pedestalGlowGrad.Parent = pedestalGlow

	local picture = BagArt.buildPicture(pedestalPlate, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.82, 0.82), 9)
	TweenService:Create(
		picture.image,
		TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.47) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.05, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.31, 0.31)
	gradeBadge.BackgroundColor3 = GRADE_COLORS.S
	gradeBadge.BorderSizePixel = 0
	gradeBadge.Rotation = -6
	gradeBadge.ZIndex = 11
	gradeBadge.Parent = pedestalPlate
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.8)
	local gradeText = SuperheroTheme.text(
		"Letter",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.8, zIndex = 12 }
	)

	local levelBadge = Instance.new("Frame")
	levelBadge.Name = "LevelBadge"
	levelBadge.AnchorPoint = Vector2.new(1, 1)
	levelBadge.Position = UDim2.fromScale(0.96, 0.96)
	levelBadge.Size = UDim2.fromScale(0.46, 0.24)
	levelBadge.BackgroundColor3 = COLORS.Ink
	levelBadge.BackgroundTransparency = 0.08
	levelBadge.BorderSizePixel = 0
	levelBadge.Visible = false
	levelBadge.ZIndex = 11
	levelBadge.Parent = pedestalPlate
	SuperheroTheme.corner(levelBadge, 3)
	SuperheroTheme.stroke(levelBadge, COLORS.Gold, 1.4)
	local levelBadgeText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		levelBadge,
		{ strokeThickness = 1.4, zIndex = 12 }
	)

	local heroBadge =
		MenuKit.heroBadge(pedestalPlate, UDim2.fromScale(0.95, 0.05), UDim2.fromScale(0.34, 0.34), 11, COLORS.Cyan)
	local lockBadge = MenuKit.lockBadge(pedestalPlate, UDim2.fromScale(0.95, 0.42), UDim2.fromScale(0.27, 0.27), 11)

	-- Right Identity Column
	local headerRight = Instance.new("Frame")
	headerRight.Name = "HeaderRight"
	headerRight.BackgroundTransparency = 1
	headerRight.Position = UDim2.fromScale(0.348, 0.022)
	headerRight.Size = UDim2.fromScale(0.620, 0.225)
	headerRight.ZIndex = 7
	headerRight.Parent = filled

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "Rarity",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.51, 0.25),
		parent = headerRight,
		cornerPixels = 3,
		strokeThickness = 1.5,
		textStrokeThickness = 1.5,
		zIndex = 8,
	})

	local kindPill = Instance.new("Frame")
	kindPill.Name = "KindPill"
	kindPill.BackgroundColor3 = COLORS.Inset
	kindPill.BorderSizePixel = 0
	kindPill.Position = UDim2.fromScale(0.54, 0.01)
	kindPill.Size = UDim2.fromScale(0.46, 0.23)
	kindPill.ZIndex = 8
	kindPill.Parent = headerRight
	SuperheroTheme.corner(kindPill, 3)
	local kindPillStroke = SuperheroTheme.stroke(kindPill, COLORS.Steel, 1.3)
	local kindText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		kindPill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.28),
		UDim2.fromScale(1, 0.38),
		headerRight,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 8 }
	)
	name.TextWrapped = true
	local nameLimit = Instance.new("UITextSizeConstraint")
	nameLimit.MinTextSize = 10
	nameLimit.MaxTextSize = 18
	nameLimit.Parent = name

	-- Gear Meta Row: Level Pill + Quality Roll Bar
	local gearMeta = Instance.new("Frame")
	gearMeta.Name = "GearMeta"
	gearMeta.BackgroundTransparency = 1
	gearMeta.Position = UDim2.fromScale(0, 0.69)
	gearMeta.Size = UDim2.fromScale(1, 0.31)
	gearMeta.ZIndex = 8
	gearMeta.Parent = headerRight

	local levelPill = Instance.new("Frame")
	levelPill.Name = "LevelPill"
	levelPill.BackgroundColor3 = COLORS.Inset
	levelPill.BorderSizePixel = 0
	levelPill.Position = UDim2.fromScale(0, 0.08)
	levelPill.Size = UDim2.fromScale(0.45, 0.84)
	levelPill.ZIndex = 8
	levelPill.Parent = gearMeta
	SuperheroTheme.corner(levelPill, 3)
	local levelPillStroke = SuperheroTheme.stroke(levelPill, COLORS.Steel, 1.4)
	local levelPillText = SuperheroTheme.text(
		"Text",
		"LV +0/10",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		levelPill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	local rollBox = Instance.new("Frame")
	rollBox.Name = "RollBox"
	rollBox.BackgroundTransparency = 1
	rollBox.Position = UDim2.fromScale(0.48, 0)
	rollBox.Size = UDim2.fromScale(0.52, 1)
	rollBox.ZIndex = 8
	rollBox.Parent = gearMeta
	local rollLabel = SuperheroTheme.text(
		"Label",
		"ROLL 100%",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 0.54),
		rollBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 9 }
	)
	local rollTrack = Instance.new("Frame")
	rollTrack.Name = "Track"
	rollTrack.BackgroundColor3 = COLORS.Track
	rollTrack.BorderSizePixel = 0
	rollTrack.Position = UDim2.fromScale(0, 0.60)
	rollTrack.Size = UDim2.fromScale(1, 0.34)
	rollTrack.ClipsDescendants = true
	rollTrack.ZIndex = 8
	rollTrack.Parent = rollBox
	SuperheroTheme.corner(rollTrack, 2)
	SuperheroTheme.stroke(rollTrack, COLORS.Ink, 1.3)
	local rollFill = Instance.new("Frame")
	rollFill.Name = "Fill"
	rollFill.BackgroundColor3 = COLORS.Gold
	rollFill.BorderSizePixel = 0
	rollFill.Size = UDim2.fromScale(1, 1)
	rollFill.ZIndex = 9
	rollFill.Parent = rollTrack
	SuperheroTheme.corner(rollFill, 2)

	-- Item Meta Row (non-gear items)
	local itemMeta = Instance.new("Frame")
	itemMeta.Name = "ItemMeta"
	itemMeta.BackgroundColor3 = COLORS.Inset
	itemMeta.BorderSizePixel = 0
	itemMeta.Position = UDim2.fromScale(0, 0.72)
	itemMeta.Size = UDim2.fromScale(1, 0.26)
	itemMeta.Visible = false
	itemMeta.ZIndex = 8
	itemMeta.Parent = headerRight
	SuperheroTheme.corner(itemMeta, 3)
	SuperheroTheme.stroke(itemMeta, COLORS.CyanDeep, 1.4)
	local itemMetaText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		itemMeta,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 9 }
	)

	--------------------------------------------------------------------------------------------
	-- Middle Gear Body: Stats Chips + Passive Card + Active Ability Card
	--------------------------------------------------------------------------------------------
	local gearBody = Instance.new("Frame")
	gearBody.Name = "GearBody"
	gearBody.BackgroundTransparency = 1
	gearBody.Position = UDim2.fromScale(0.032, 0.264)
	gearBody.Size = UDim2.fromScale(0.936, 0.594)
	gearBody.ZIndex = 7
	gearBody.Parent = filled

	-- Card 1: STATS
	local statsCard =
		makeSubCard("StatsCard", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.22), COLORS.Gold, gearBody, 7)
	local statsHeader = SuperheroTheme.text(
		"Header",
		"STATS",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.06),
		UDim2.fromScale(0.32, 0.28),
		statsCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	local statsBonusLabel = SuperheroTheme.text(
		"Bonus",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.36, 0.08),
		UDim2.fromScale(0.61, 0.24),
		statsCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 9 }
	)
	local statChips = StatChips.create(statsCard, 9, { 1, 1.4, 1.75 }, { statsHeader, statsBonusLabel })

	-- Card 2: PASSIVE
	local passiveCard =
		makeSubCard("PassiveCard", UDim2.fromScale(0, 0.244), UDim2.fromScale(1, 0.362), COLORS.Cyan, gearBody, 7)
	local passiveTag = Instance.new("Frame")
	passiveTag.Name = "Tag"
	passiveTag.BackgroundColor3 = COLORS.Cobalt
	passiveTag.BorderSizePixel = 0
	passiveTag.Position = UDim2.fromScale(0.035, 0.07)
	passiveTag.Size = UDim2.fromScale(0.24, 0.20)
	passiveTag.ZIndex = 9
	passiveTag.Parent = passiveCard
	SuperheroTheme.corner(passiveTag, 2)
	SuperheroTheme.stroke(passiveTag, COLORS.Ink, 1.2)
	SuperheroTheme.text(
		"Text",
		"PASSIVE",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		passiveTag,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	local passiveName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.295, 0.06),
		UDim2.fromScale(0.675, 0.22),
		passiveCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local passiveDesc, passiveScroll = scrollingLabel(
		"Desc",
		UDim2.fromScale(0.035, 0.32),
		UDim2.fromScale(0.935, 0.62),
		COLORS.OffWhite,
		passiveCard,
		9
	)

	-- Card 3: ACTIVE ABILITY (Mythic / Secret / Divine)
	local abilityCard, abilityStroke, abilityAccent =
		makeSubCard("AbilityCard", UDim2.fromScale(0, 0.630), UDim2.fromScale(1, 0.370), COLORS.Gold, gearBody, 7)
	local abilitySpark = SuperheroTheme.icon(
		"Spark",
		UiIcons.Spark,
		UDim2.fromScale(0.032, 0.06),
		UDim2.fromScale(0.075, 0.21),
		abilityCard,
		true
	)
	abilitySpark.ZIndex = 9
	local abilityName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.115, 0.055),
		UDim2.fromScale(0.62, 0.22),
		abilityCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local cdPill = Instance.new("Frame")
	cdPill.Name = "Cooldown"
	cdPill.AnchorPoint = Vector2.new(1, 0)
	cdPill.BackgroundColor3 = COLORS.Track
	cdPill.BorderSizePixel = 0
	cdPill.Position = UDim2.fromScale(0.97, 0.065)
	cdPill.Size = UDim2.fromScale(0.22, 0.20)
	cdPill.ZIndex = 9
	cdPill.Parent = abilityCard
	SuperheroTheme.corner(cdPill, 2)
	SuperheroTheme.stroke(cdPill, COLORS.Cyan, 1.2)
	local abilityCooldown = SuperheroTheme.text(
		"Text",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		cdPill,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	local abilityDesc, abilityScroll = scrollingLabel(
		"Desc",
		UDim2.fromScale(0.035, 0.31),
		UDim2.fromScale(0.935, 0.63),
		COLORS.AmberLight,
		abilityCard,
		9
	)

	--------------------------------------------------------------------------------------------
	-- Middle Non-Gear Item Body: ABOUT + FOUND IN
	--------------------------------------------------------------------------------------------
	local itemBody = Instance.new("Frame")
	itemBody.Name = "ItemBody"
	itemBody.BackgroundTransparency = 1
	itemBody.Position = UDim2.fromScale(0.032, 0.264)
	itemBody.Size = UDim2.fromScale(0.936, 0.594)
	itemBody.Visible = false
	itemBody.ZIndex = 7
	itemBody.Parent = filled

	local aboutCard =
		makeSubCard("AboutCard", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.48), COLORS.Gold, itemBody, 7)
	SuperheroTheme.text(
		"Header",
		"ABOUT",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.06),
		UDim2.fromScale(0.9, 0.16),
		aboutCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local about, aboutScroll =
		scrollingLabel("Text", UDim2.fromScale(0.035, 0.26), UDim2.fromScale(0.935, 0.68), COLORS.White, aboutCard, 9)

	local foundCard =
		makeSubCard("FoundCard", UDim2.fromScale(0, 0.52), UDim2.fromScale(1, 0.48), COLORS.Cyan, itemBody, 7)
	SuperheroTheme.text(
		"Header",
		"FOUND IN",
		COLORS.CyanLight,
		UDim2.fromScale(0.035, 0.06),
		UDim2.fromScale(0.9, 0.17),
		foundCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local found, foundScroll = scrollingLabel(
		"Text",
		UDim2.fromScale(0.035, 0.27),
		UDim2.fromScale(0.935, 0.67),
		COLORS.OffWhite,
		foundCard,
		9
	)

	--------------------------------------------------------------------------------------------
	-- Bottom Action Row (EQUIP, LOCK + FORGE for gear; single USE/OPEN for items)
	--------------------------------------------------------------------------------------------
	local action = SuperheroTheme.arcadeButton({
		name = "Action",
		text = "EQUIP",
		position = UDim2.fromScale(0.032, 0.876),
		size = UDim2.fromScale(0.336, 0.106),
		parent = filled,
		palette = ACTION,
		zIndex = 8,
	})
	local openAll = SuperheroTheme.arcadeButton({
		name = "OpenAll",
		text = "OPEN ALL",
		position = UDim2.fromScale(0.512, 0.876),
		size = UDim2.fromScale(0.456, 0.106),
		parent = filled,
		palette = FORGE_ACTION,
		zIndex = 8,
	})
	openAll.root.Visible = false
	local lockButton = SuperheroTheme.arcadeButton({
		name = "Lock",
		text = "LOCK",
		position = UDim2.fromScale(0.384, 0.876),
		size = UDim2.fromScale(0.268, 0.106),
		parent = filled,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 8,
	})
	local forgeButton = SuperheroTheme.arcadeButton({
		name = "Forge",
		text = "FORGE",
		position = UDim2.fromScale(0.668, 0.876),
		size = UDim2.fromScale(0.3, 0.106),
		parent = filled,
		palette = FORGE_ACTION,
		icon = UiIcons.Forge,
		zIndex = 8,
	})

	local descLabels = { passiveDesc, abilityDesc, about, found }
	local descScrollers = { passiveScroll, abilityScroll, aboutScroll, foundScroll }
	local function fitDescriptions()
		local height = body.AbsoluteSize.Y / BagArt.scaleAbove(body)
		if height <= 0 then
			return
		end
		local size = math.max(10, math.floor(height * DESC_TEXT_RATIO))
		for _, label in descLabels do
			label.TextSize = size
		end
	end
	-- Back to the top for another item only: the details are filled again on every save update (every
	-- few seconds in a fight), which must not take a reader back up.
	local lastShown = ""
	local function resetScroll(shown: string)
		if shown == lastShown then
			return
		end
		lastShown = shown
		for _, scroller in descScrollers do
			scroller.CanvasPosition = Vector2.zero
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDescriptions)

	return {
		panelRimGradient = panel.rimGradient,
		filled = filled,
		empty = empty,
		pedestalRimGradient = pedestalRimGradient,
		pedestalPlateGradient = pedestalPlateGradient,
		pedestalGlow = pedestalGlow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		levelBadge = levelBadge,
		levelBadgeText = levelBadgeText,
		heroBadge = heroBadge,
		lockBadge = lockBadge,
		rarityBadge = rarityBadge,
		kindPill = kindPill,
		kindPillStroke = kindPillStroke,
		kindText = kindText,
		name = name,
		gearMeta = gearMeta,
		levelPill = levelPill,
		levelPillStroke = levelPillStroke,
		levelPillText = levelPillText,
		rollLabel = rollLabel,
		rollFill = rollFill,
		itemMeta = itemMeta,
		itemMetaText = itemMetaText,
		gearBody = gearBody,
		statsBonusLabel = statsBonusLabel,
		statChips = statChips,
		passiveCard = passiveCard,
		passiveName = passiveName,
		passiveDesc = passiveDesc,
		abilityCard = abilityCard,
		abilityStroke = abilityStroke,
		abilityAccent = abilityAccent,
		abilityName = abilityName,
		abilityCooldown = abilityCooldown,
		abilityDesc = abilityDesc,
		itemBody = itemBody,
		about = about,
		found = found,
		action = action,
		openAll = openAll,
		lockButton = lockButton,
		forgeButton = forgeButton,
		fitDescriptions = fitDescriptions,
		resetScroll = resetScroll,
		body = body,
	}
end

local function refreshDetails(menu: BagMenu, entry: Entry?)
	local details = menu.details
	if entry == nil then
		details.filled.Visible = false
		details.empty.Visible = true
		SuperheroTheme.stopRarityShimmer(details.panelRimGradient)
		details.panelRimGradient.Rotation = 90
		details.panelRimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.SteelLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Steel),
			ColorSequenceKeypoint.new(1, COLORS.SteelDeep),
		})
		return
	end
	details.openAll.root.Visible = false
	details.filled.Visible = true
	details.empty.Visible = false
	details.fitDescriptions()
	details.resetScroll(entry.key)

	local rarityColor = COLORS.Rarity[entry.rarity] or COLORS.Steel
	SuperheroTheme.styleRarityRim(details.panelRimGradient, entry.rarity)
	SuperheroTheme.styleRarityRim(details.pedestalRimGradient, entry.rarity)
	SuperheroTheme.styleRarityPlate(details.pedestalPlateGradient, entry.rarity)
	SuperheroTheme.styleRarityGlow(details.pedestalGlow, entry.rarity, true)
	SuperheroTheme.setRarityBadge(details.rarityBadge, entry.rarity)
	BagArt.showEntry(details.picture, entry)
	SuperheroTheme.styleCard(details.pedestalGlow, details.picture.image, entry.rarity, "Preview")
	details.name.Text = string.upper(entry.name)

	local piece = entry.piece
	local item = entry.item
	if piece then
		local definition = GearDefinitions[piece.gearId]
		local grade = GearStats.grade(piece.quality)
		local gradeColor = GRADE_COLORS[grade] or COLORS.Gold
		local level = piece.level or 0
		local maxLevel = GearConfig.MAX_LEVEL

		details.gradeBadge.Visible = true
		details.gradeBadge.BackgroundColor3 = gradeColor
		details.gradeText.Text = grade
		details.levelBadge.Visible = level > 0
		details.levelBadgeText.Text = `+{level}`
		details.levelBadgeText.TextColor3 = if level > GearConfig.GEM_LEVELS then COLORS.CyanLight else COLORS.GoldLight
		local equippedHero = if piece.hero ~= "" then piece.hero else nil
		local heroSave = if equippedHero and menu.view then menu.view.heroes[equippedHero] else nil
		MenuKit.showHeroBadge(
			details.heroBadge,
			equippedHero,
			if heroSave then heroSave.ascended else nil,
			nil,
			if heroSave then heroSave.skin else nil
		)
		details.lockBadge.Visible = piece.locked == true
		if equippedHero then
			details.kindText.Text = `ON {BagArt.heroName(equippedHero)}`
			details.kindText.TextColor3 = COLORS.CyanLight
			details.kindPillStroke.Color = COLORS.Cyan
		else
			details.kindText.Text = SLOT_WORDS[definition.slot] or "GEAR"
			details.kindText.TextColor3 = COLORS.OffWhite
			details.kindPillStroke.Color = COLORS.Steel
		end

		-- Header gear telemetry: level pill + quality roll bar
		details.gearMeta.Visible = true
		details.itemMeta.Visible = false
		if level >= maxLevel then
			details.levelPillText.Text = `MAX +{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.EmeraldLight
			details.levelPillStroke.Color = COLORS.Emerald
		elseif level > GearConfig.GEM_LEVELS then
			details.levelPillText.Text = `LB +{level}/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.CyanLight
			details.levelPillStroke.Color = COLORS.Cyan
		elseif level > 0 then
			details.levelPillText.Text = `LV +{level}/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.GoldLight
			details.levelPillStroke.Color = COLORS.Gold
		else
			details.levelPillText.Text = `LV +0/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.OffWhite
			details.levelPillStroke.Color = COLORS.Steel
		end

		local rollPct = math.round(math.clamp(piece.quality, 0, 1) * 100)
		details.rollLabel.Text = `GRADE {grade} • {rollPct}%`
		details.rollLabel.TextColor3 = gradeColor
		details.rollFill.BackgroundColor3 = gradeColor
		details.rollFill.Size = UDim2.fromScale(math.max(0.06, math.clamp(piece.quality, 0, 1)), 1)

		-- Switch to gear cards
		details.gearBody.Visible = true
		details.itemBody.Visible = false

		-- Card 1: Stat chips
		local statLines = GearStats.describePiece(piece)
		local levelPct = math.round(level * GearConfig.LEVEL_GAIN * 100)
		details.statsBonusLabel.Text = if levelPct > 0 then `+{levelPct}% FROM LV` else "GRADE SCALED"
		details.statsBonusLabel.TextColor3 = if levelPct > 0 then COLORS.EmeraldLight else COLORS.Muted
		local statsHeight = StatChips.show(details.statChips, statLines)

		-- Card 2: Passive
		local passiveName, passiveDesc = GearStats.describePassive(piece.gearId, piece.quality)
		local abilityName, abilityDesc, abilityCd = GearStats.describeAbility(piece.gearId, piece.quality)
		local hasAbility = abilityName ~= nil and abilityDesc ~= nil

		details.passiveCard.Visible = passiveName ~= nil
		if passiveName and passiveDesc then
			details.passiveName.Text = string.upper(passiveName)
			details.passiveDesc.RichText = true
			StatusTip.attach(details.passiveDesc)
			details.passiveDesc.Text = StatusEffects.richText(passiveDesc)
		end

		-- Card 3: Active Ability (Mythic / Secret / Divine)
		details.abilityCard.Visible = hasAbility
		if hasAbility and abilityName and abilityDesc then
			details.abilityName.Text = string.upper(abilityName)
			details.abilityCooldown.Text = `{abilityCd or 0}S CD`
			details.abilityDesc.RichText = true
			StatusTip.attach(details.abilityDesc)
			details.abilityDesc.Text = StatusEffects.richText(abilityDesc)
			details.abilityAccent.BackgroundColor3 = rarityColor
			SuperheroTheme.rarityStroke(details.abilityStroke, entry.rarity)
		end
		-- The three cards share the height: PASSIVE and the ability split what STATS leaves.
		local left = 1 - statsHeight - CARD_GAP
		local half = (left - CARD_GAP) / 2
		details.passiveCard.Position = UDim2.fromScale(0, statsHeight + CARD_GAP)
		details.passiveCard.Size = UDim2.fromScale(1, if hasAbility then half else left)
		details.abilityCard.Position = UDim2.fromScale(0, 1 - half)
		details.abilityCard.Size = UDim2.fromScale(1, half)

		details.action.root.Position = UDim2.fromScale(0.032, 0.876)
		details.action.root.Size = UDim2.fromScale(0.336, 0.106)
		details.action.setText("EQUIP")
		details.action.setPalette(SuperheroTheme.BUTTONS.Green)
		details.lockButton.setText(if piece.locked then "UNLOCK" else "LOCK")
		details.lockButton.root.Visible = true
		details.forgeButton.root.Visible = true
	elseif item then
		details.gradeBadge.Visible = false
		details.levelBadge.Visible = false
		MenuKit.showHeroBadge(details.heroBadge, nil)
		details.lockBadge.Visible = false
		details.kindText.Text = string.upper(item.tab)
		details.kindText.TextColor3 = COLORS.OffWhite
		details.kindPillStroke.Color = COLORS.Steel
		details.gearMeta.Visible = false
		details.itemMeta.Visible = true
		details.itemMetaText.Text = `OWNED  x{MenuKit.withCommas(entry.count)}`

		details.gearBody.Visible = false
		details.itemBody.Visible = true
		details.about.Text = item.about
		details.found.Text = item.found

		local bulk = item.use == "LootBag" and entry.count > 1
		details.openAll.root.Visible = bulk
		details.action.root.Position = UDim2.fromScale(if bulk then 0.032 else 0.08, 0.876)
		details.action.root.Size = UDim2.fromScale(if bulk then 0.456 else 0.84, 0.106)
		local view = menu.view
		local hero = if view and item.heroId then view.heroes[item.heroId] else nil
		local maxed = hero ~= nil and hero.grade >= SummonConfig.MAX_GRADE
		if item.heroId then
			details.kindText.Text = "HERO"
			details.itemMetaText.Text = `TRADEABLE   x{MenuKit.withCommas(entry.count)}`
			details.about.Text = if maxed
				then "Already at max grade. Keep this copy for trading."
				elseif
					hero
				then `Use one copy to upgrade from +{hero.grade} to +{hero.grade + 1}. Used copies cannot be traded.`
				else item.about
		end
		local skin = if item.skinId then SkinDefinitions[item.skinId] else nil
		local unusable = if view and item.skinId then Skins.useProblem(item.skinId, view.skins, view.heroes) else nil
		local passOn = item.passId ~= nil and Passes.has(view, item.passId)
		if item.passId then
			details.kindText.Text = "GAMEPASS"
			details.itemMetaText.Text = `TRADEABLE   x{MenuKit.withCommas(entry.count)}`
			details.about.Text = if passOn
				then "You have this pass already. Keep this copy for trading."
				else item.about
		end
		if skin then
			details.kindText.Text = "SKIN"
			details.itemMetaText.Text = `TRADEABLE   x{MenuKit.withCommas(entry.count)}`
			details.about.Text = if unusable == "Owned"
				then "You have this skin already. Keep this copy for trading."
				elseif
					unusable == "Hero"
				then `{item.about} You don't have the hero yet: recruit them first, or keep this copy for trading.`
				else item.about
		end
		local tooFew = item.use == "Craft" and entry.count < SummonConfig.CRAFT_TOKENS
		local shut = if item.use == "Arena" then ArenaMenu.locked() else nil
		details.action.setText(
			if maxed
				then "MAX GRADE"
				elseif unusable == "Owned" or passOn then "OWNED"
				elseif skin and unusable then `NEEDS {BagArt.heroName(skin.hero)}`
				elseif skin or item.passId then "USE  /  UNLOCK"
				elseif item.heroId then (if hero then "USE  +1 GRADE" else "USE  /  UNLOCK")
				elseif tooFew then `NEED {SummonConfig.CRAFT_TOKENS}`
				elseif shut then shut
				elseif table.find(OPENS, item.use) then "OPEN"
				else "USE"
		)
		details.action.setPalette(if tooFew or maxed or unusable or passOn or shut then ACTION_LOCKED else ACTION)
		details.lockButton.root.Visible = false
		details.forgeButton.root.Visible = false
	end
end

-- The entry with this key in the player's things now (nil once it's gone).
local function findEntry(view: PlayerView, key: string): Entry?
	for _, entry in entries(view) do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

-- Shows one of the BAG's screens and hides the others (nil hides them all).
local function showScreen(menu: BagMenu, screen: Screen?)
	local modals: { [Screen]: SuperheroTheme.Modal } = {
		Bag = menu.modal,
		Choose = menu.chooser.modal,
		Compare = menu.compare.modal,
		AutoSell = menu.autoSellModal,
		Craft = menu.crafter.modal,
		ConfirmHero = menu.heroConfirm,
	}
	for name, modal in modals do
		local isShown = name == screen
		if isShown and not modal.shade.Visible then
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("ui_modal_open")
		end
		modal.shade.Visible = isShown
	end
	menu.screen = screen
end

-- The pieces SELL would sell now, in the grid's order: the ticked ones during MULTI SELL (whatever the
-- search shows), else the chosen one. A worn or locked piece can't be sold.
local function toSell(menu: BagMenu, all: { Entry }): { Entry }
	local list: { Entry } = {}
	for _, entry in all do
		local wanted = if menu.multi then menu.marked[entry.key] == true else entry.key == menu.selected
		if wanted and entry.piece and GearUpgrade.canSell(entry.piece) then
			table.insert(list, entry)
		end
	end
	return list
end

-- Says why a piece can't be sold.
local function sayUnsellable(menu: BagMenu, piece: GearTypes.GearSave)
	local why = if piece.hero ~= "" then "TAKE IT OFF FIRST" else "UNLOCK IT FIRST"
	BagArt.popUp(menu.details.body, why, COLORS.CrimsonLight, 0.8)
end

-- What SELL asks "SURE?" about: any change to the pieces to sell makes it ask again.
local function saleKey(list: { Entry }): string
	local keys = {}
	for _, entry in list do
		table.insert(keys, entry.key)
	end
	return table.concat(keys, ",")
end

local function saleGems(list: { Entry }): number
	local gems = 0
	for _, entry in list do
		gems += GearConfig.SELL_GEMS[entry.rarity] or 0
	end
	return gems
end

-- The pieces a rarity button ticks: that rarity's pieces showing, never a worn or locked one.
local function rarityKeys(menu: BagMenu, all: { Entry }, rarity: string): { string }
	local keys: { string } = {}
	for _, entry in shown(menu, all) do
		if entry.rarity == rarity and entry.piece and GearUpgrade.canSell(entry.piece) then
			table.insert(keys, entry.key)
		end
	end
	return keys
end

local function allMarked(menu: BagMenu, keys: { string }): boolean
	for _, key in keys do
		if not menu.marked[key] then
			return false
		end
	end
	return #keys > 0
end

-- Turns MULTI SELL on or off, with nothing ticked. The caller refreshes.
local function setMulti(menu: BagMenu, on: boolean)
	menu.multi = on
	menu.marked = {}
	menu.sellArmed = nil
end

local function setBarButton(
	button: SuperheroTheme.ArcadeButton,
	text: string,
	palette: SuperheroTheme.ButtonPalette,
	enabled: boolean
)
	button.setText(text)
	button.setPalette(if enabled then palette else ACTION_LOCKED)
	button.face.ImageColor3 = if enabled then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(184, 188, 204)
end

-- The row over the grid. The GEAR tab has AUTO SELL, SELL and MULTI SELL where the others say how
-- they're sorted; during MULTI SELL, SELL takes AUTO SELL's place too and the rarity row opens.
local function layoutBar(menu: BagMenu)
	local gearTab = menu.tab == "Gear"
	menu.searchWrap.Size = UDim2.fromScale(if gearTab then 0.2 else 0.42, 0.075)
	menu.sortLabel.Visible = not gearTab
	menu.autoSellButton.root.Visible = gearTab and not menu.multi
	menu.sellButton.root.Visible = gearTab
	menu.multiButton.root.Visible = gearTab
	menu.sellButton.root.Position = UDim2.fromScale(if menu.multi then 0.212 else 0.404, 0)
	menu.sellButton.root.Size = UDim2.fromScale(if menu.multi then 0.382 else 0.19, 0.075)
	menu.countLabel.Position = UDim2.fromScale(if gearTab then 0.805 else 0.7, 0.014)
	menu.countLabel.Size = UDim2.fromScale(if gearTab then 0.195 else 0.3, 0.048)
	menu.rarityTicks.root.Visible = menu.multi
	local top = if menu.multi then LIST_TOP_MULTI else LIST_TOP
	menu.list.Position = UDim2.fromScale(0, top)
	menu.list.Size = UDim2.fromScale(1, 1 - top)
end

-- What the GEAR tab's buttons say.
local function refreshBar(menu: BagMenu, view: PlayerView, all: { Entry })
	local free = not menu.sellPending
	local list = toSell(menu, all)
	local gems = MenuKit.withCommas(saleGems(list))
	menu.sellButton.setIcon(if #list > 0 then UiIcons.Gem else "")
	if menu.sellPending then
		setBarButton(menu.sellButton, "SELLING...", SELL_PALETTE, false)
	elseif #list == 0 then
		local chosen = if menu.selected then findEntry(view, menu.selected) else nil
		local locked = chosen ~= nil and chosen.piece ~= nil and chosen.piece.locked == true
		setBarButton(
			menu.sellButton,
			if menu.multi then "PICK GEAR" elseif locked then "LOCKED" else "SELL",
			SELL_PALETTE,
			false
		)
	elseif menu.sellArmed == saleKey(list) then
		setBarButton(menu.sellButton, if menu.multi then `SURE? ({#list})` else "SURE?", ACTION, true)
	elseif menu.multi then
		setBarButton(menu.sellButton, `SELL {#list}: +{gems}`, SELL_PALETTE, true)
	else
		setBarButton(menu.sellButton, `SELL +{gems}`, SELL_PALETTE, true)
	end
	if menu.multi then
		setBarButton(menu.multiButton, "CANCEL", CANCEL, free)
	else
		setBarButton(menu.multiButton, "MULTI SELL", SELL_PALETTE, free)
	end
	local owned = Passes.has(view, "AutoSell")
	menu.autoSellButton.setIcon(if owned then "" else UiIcons.Lock)
	setBarButton(menu.autoSellButton, "AUTO SELL", if owned then SELL_PALETTE else PASS_LOCKED, free)
	if menu.multi then
		for _, rarity in RarityTicks.ORDER do
			local keys = rarityKeys(menu, all, rarity)
			RarityTicks.show(menu.rarityTicks, rarity, #keys, allMarked(menu, keys), menu.sellPending)
		end
	end
end

local function refresh(menu: BagMenu)
	for key, btn in menu.tabs do
		btn.setPalette(if key == menu.tab then TAB_ACTIVE else TAB_IDLE)
	end
	if menu.multi and menu.tab ~= "Gear" then
		setMulti(menu, false)
	end
	layoutBar(menu)
	local view = menu.view
	if view == nil then
		return
	end

	local all = entries(view)
	local list = shown(menu, all)

	-- Tiles for new things, none for things gone.
	local present: { [string]: Entry } = {}
	for _, entry in all do
		present[entry.key] = entry
		if menu.tiles[entry.key] == nil then
			local tile = buildTile(entry, menu.list)
			local key = entry.key
			tile.button.Activated:Connect(function()
				local nowView = menu.view
				local current = if nowView then findEntry(nowView, key) else nil
				local piece = if current then current.piece else nil
				if menu.multi and piece then
					-- MULTI SELL: a tap ticks or unticks the piece (a worn or locked one can't be sold).
					if menu.sellPending then
						return
					end
					menu.selected = key
					menu.sellArmed = nil
					if not GearUpgrade.canSell(piece) then
						SoundPlayer.play("ui_error")
						refresh(menu)
						sayUnsellable(menu, piece)
						return
					end
					SoundPlayer.play("ui_click")
					menu.marked[key] = if menu.marked[key] then nil else true
					refresh(menu)
					return
				end
				if menu.selected ~= key then
					SoundPlayer.play("ui_click")
					menu.sellArmed = nil
				end
				menu.selected = key
				refresh(menu)
			end)
			menu.tiles[entry.key] = tile
		end
	end
	-- A ticked piece that was sold, used up, put on a hero or locked since isn't for sale any more.
	for key in menu.marked do
		local entry = present[key]
		local piece = if entry then entry.piece else nil
		if piece == nil or not GearUpgrade.canSell(piece) then
			menu.marked[key] = nil
		end
	end
	for key, tile in menu.tiles do
		if not present[key] then
			tile.button:Destroy()
			menu.tiles[key] = nil
		end
	end

	-- The chosen tile stays chosen while it's shown; once it's gone, the one that took its place is.
	local chosen: Entry? = nil
	for index, entry in list do
		if entry.key == menu.selected then
			chosen = entry
			menu.selectedAt = index
		end
	end
	if chosen == nil then
		menu.selectedAt = math.clamp(menu.selectedAt, 1, math.max(#list, 1))
		chosen = list[menu.selectedAt]
		menu.selected = if chosen then chosen.key else nil
		menu.sellArmed = nil
	end

	local visible: { [string]: number } = {}
	for index, entry in list do
		visible[entry.key] = index
	end
	for _, entry in all do
		local tile = menu.tiles[entry.key]
		local index = visible[entry.key]
		tile.button.Visible = index ~= nil
		tile.button.LayoutOrder = index or 0
		styleTile(
			tile,
			entry,
			view,
			entry.key == menu.selected,
			if menu.multi then menu.marked[entry.key] == true else nil
		)
	end
	menu.listEmpty.Visible = #list == 0
	menu.listEmpty.Text = if menu.search.Text ~= "" then "NOTHING MATCHES" else "NOTHING HERE YET"

	if menu.tab == "All" or menu.tab == "Gear" then
		menu.countLabel.Text = `GEAR {#view.gear} / {Passes.gearBag(view)}`
	else
		local total = 0
		for _, entry in list do
			total += entry.count
		end
		menu.countLabel.Text = `{MenuKit.withCommas(total)} IN ALL`
	end

	refreshBar(menu, view, all)
	refreshDetails(menu, chosen)
end

-- `revealLayer` is where the summon reveal plays for a crafted Mythic (over the menus).
function BagMenu.create(menuLayer: Frame, callbacks: Callbacks, revealLayer: Frame?): BagMenu
	local modal = SuperheroTheme.modal({
		name = "Bag",
		title = "BAG",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
	})
	local content = modal.content

	local tabBar = Instance.new("Frame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundTransparency = 1
	tabBar.Position = UDim2.fromScale(0, 0.004)
	tabBar.Size = UDim2.fromScale(1, 0.082)
	tabBar.ZIndex = 6
	tabBar.Parent = content
	local tabs: { [TabName]: SuperheroTheme.ArcadeButton } = {}
	local tabGap = 0.014
	local tabWidth = (1 - tabGap * (#TABS - 1)) / #TABS
	for index, def in TABS do
		tabs[def.key] = SuperheroTheme.arcadeButton({
			name = `{def.key}Tab`,
			text = def.title,
			position = UDim2.fromScale((index - 1) * (tabWidth + tabGap), 0),
			size = UDim2.fromScale(tabWidth, 1),
			parent = tabBar,
			palette = if def.key == "All" then TAB_ACTIVE else TAB_IDLE,
			zIndex = 6,
		})
	end

	-- Left: search, sort, the count and the grid.
	local left = Instance.new("Frame")
	left.Name = "Left"
	left.BackgroundTransparency = 1
	left.Position = UDim2.fromScale(0, 0.102)
	left.Size = UDim2.fromScale(0.62, 0.898)
	left.ZIndex = 5
	left.Parent = content

	local searchWrap = Instance.new("Frame")
	searchWrap.Name = "SearchWrap"
	searchWrap.BackgroundColor3 = COLORS.Track
	searchWrap.BorderSizePixel = 0
	searchWrap.Size = UDim2.fromScale(0.42, 0.075)
	searchWrap.ZIndex = 6
	searchWrap.Parent = left
	SuperheroTheme.corner(searchWrap, 3)
	SuperheroTheme.stroke(searchWrap, COLORS.Steel, 1.8)
	local search = Instance.new("TextBox")
	search.Name = "Search"
	search.BackgroundTransparency = 1
	search.Position = UDim2.fromScale(0.05, 0.12)
	search.Size = UDim2.fromScale(0.9, 0.76)
	search.Font = Enum.Font.Arcade
	search.Text = ""
	search.PlaceholderText = "SEARCH..."
	search.PlaceholderColor3 = COLORS.Muted
	search.TextColor3 = COLORS.White
	search.TextScaled = true
	search.ClearTextOnFocus = false
	search.TextXAlignment = Enum.TextXAlignment.Left
	search.ZIndex = 7
	search.Parent = searchWrap

	local sortLabel = SuperheroTheme.text(
		"Sort",
		"RAREST FIRST",
		COLORS.Muted,
		UDim2.fromScale(0.45, 0.018),
		UDim2.fromScale(0.25, 0.04),
		left,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	)
	local autoSellButton = SuperheroTheme.arcadeButton({
		name = "AutoSell",
		text = "AUTO SELL",
		position = UDim2.fromScale(0.212, 0),
		size = UDim2.fromScale(0.18, 0.075),
		parent = left,
		palette = PASS_LOCKED,
		icon = UiIcons.Lock,
		zIndex = 6,
	})
	autoSellButton.root.Visible = false
	local sellButton = SuperheroTheme.arcadeButton({
		name = "Sell",
		text = "SELL",
		position = UDim2.fromScale(0.404, 0),
		size = UDim2.fromScale(0.19, 0.075),
		parent = left,
		palette = SELL_PALETTE,
		icon = UiIcons.Gem,
		zIndex = 6,
	})
	sellButton.root.Visible = false
	local multiButton = SuperheroTheme.arcadeButton({
		name = "MultiSell",
		text = "MULTI SELL",
		position = UDim2.fromScale(0.606, 0),
		size = UDim2.fromScale(0.185, 0.075),
		parent = left,
		palette = SELL_PALETTE,
		zIndex = 6,
	})
	multiButton.root.Visible = false
	local countLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.7, 0.014),
		UDim2.fromScale(0.3, 0.048),
		left,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 6 }
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Grid"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, LIST_TOP)
	list.Size = UDim2.fromScale(1, 1 - LIST_TOP)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 6
	list.Parent = left
	SuperheroTheme.corner(list, 3)
	SuperheroTheme.stroke(list, COLORS.Ink, 1.8)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, GRID_GAP)
	padding.PaddingBottom = UDim.new(0, GRID_GAP)
	padding.PaddingLeft = UDim.new(0, GRID_GAP)
	padding.PaddingRight = UDim.new(0, GRID_GAP)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP)
	grid.Parent = list

	local listEmpty = SuperheroTheme.text(
		"Empty",
		"NOTHING HERE YET",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.4),
		UDim2.fromScale(0.8, 0.08),
		left,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	listEmpty.Visible = false

	local details = buildDetails(content)

	local menu: BagMenu
	-- A rarity's button ticks every piece of that rarity showing, or unticks them.
	local rarityTicks = RarityTicks.create(
		left,
		UDim2.fromScale(0, 0.09),
		UDim2.fromScale(1, 0.114),
		function(rarity: string)
			local view = menu.view
			if view == nil or menu.sellPending or not menu.multi then
				return
			end
			local keys = rarityKeys(menu, entries(view), rarity)
			if #keys == 0 then
				SoundPlayer.play("ui_error")
				return
			end
			local ticking = not allMarked(menu, keys)
			for _, key in keys do
				menu.marked[key] = if ticking then true else nil
			end
			menu.sellArmed = nil
			SoundPlayer.play(if ticking then "ui_toggle_on" else "ui_toggle_off")
			refresh(menu)
			-- The best pieces come first, so the ones just ticked are often further down: show them.
			local first = menu.tiles[keys[1]]
			if ticking and first then
				local y = first.button.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
				TweenService:Create(list, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
					CanvasPosition = Vector2.new(0, math.max(y - GRID_GAP, 0)),
				}):Play()
			end
		end
	)
	local function backToBag()
		showScreen(menu, "Bag")
		refresh(menu)
	end
	local function close()
		BagMenu.close(menu)
	end
	local chooser = HeroChooser.create(menuLayer, {
		onBack = backToBag,
		onClose = close,
		onPick = function(heroId: string)
			local using = menu.using
			local view = menu.view
			if using == nil or view == nil then
				return
			end
			local piece = using.piece
			if piece then
				showScreen(menu, "Compare")
				GearCompare.show(menu.compare, piece, heroId, view)
			else
				callbacks.onEmblems(heroId)
			end
		end,
		onUse = function(heroId: string)
			local using = menu.using
			local item = if using then using.item else nil
			if item and item.scroll then
				callbacks.onUseScroll(heroId, item.scroll)
			end
		end,
	})
	local compare = GearCompare.create(menuLayer, {
		onBack = function()
			local view = menu.view
			local using = menu.using
			showScreen(menu, "Choose")
			if view and using then
				HeroChooser.setData(menu.chooser, view, findEntry(view, using.key))
			end
		end,
		onClose = close,
		onEquip = function(pieceId: number, heroId: string)
			menu.equipping = true
			callbacks.onEquip(pieceId, heroId)
		end,
	})

	local crafter = MythicCrafter.create(menuLayer, {
		onBack = backToBag,
		onClose = close,
		onCraft = function(heroId: string)
			callbacks.onCraft(heroId)
		end,
	})

	-- For a sealed hero, skin or gamepass. Show the exact copy and outcome before binding. Store the grade shown here so a
	-- later data refresh cannot silently turn a confirmed unlock into a grade.
	local heroConfirm = SuperheroTheme.modal({
		name = "ConfirmHeroItem",
		title = "USE HERO ITEM?",
		parent = menuLayer,
		size = UDim2.fromScale(0.56, 0.52),
	})
	local box = heroConfirm.content
	local portrait = BagArt.buildPicture(box, UDim2.fromScale(0.16, 0.26), UDim2.fromScale(0.26, 0.5), 7)
	local function line(name: string, text: string, color: Color3, x: number, y: number, w: number, h: number)
		return SuperheroTheme.text(
			name,
			text,
			color,
			UDim2.fromScale(x, y),
			UDim2.fromScale(w, h),
			box,
			{ strokeThickness = 2, zIndex = 8 }
		)
	end
	local heroName = line("HeroName", "", COLORS.White, 0.31, 0.05, 0.66, 0.18)
	local effect = line("Effect", "", COLORS.GoldLight, 0.31, 0.29, 0.66, 0.14)
	line("Warning", "THIS COPY WILL BE CONSUMED AND CAN'T BE TRADED.", COLORS.CrimsonLight, 0.02, 0.55, 0.96, 0.12)
	local keep = SuperheroTheme.arcadeButton({
		name = "Keep",
		text = "KEEP ITEM",
		position = UDim2.fromScale(0.025, 0.74),
		size = UDim2.fromScale(0.45, 0.23),
		parent = box,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 8,
	})
	local confirm = SuperheroTheme.arcadeButton({
		name = "UseOne",
		text = "USE ONE",
		position = UDim2.fromScale(0.525, 0.74),
		size = UDim2.fromScale(0.45, 0.23),
		parent = box,
		palette = ACTION,
		zIndex = 8,
	})
	local confirmedGrade = -1
	keep.root.Activated:Connect(backToBag)
	heroConfirm.closeButton.root.Activated:Connect(backToBag)
	heroConfirm.shade.Activated:Connect(backToBag)
	confirm.root.Activated:Connect(function()
		local item = if menu.using then menu.using.item else nil
		if menu.screen ~= "ConfirmHero" or menu.heroPending or not item then
			return
		end
		if item.heroId then
			callbacks.onUseHeroItem(item.heroId, confirmedGrade)
		elseif item.skinId then
			callbacks.onUseSkinItem(item.skinId)
		elseif item.passId then
			callbacks.onUsePass(item.passId)
		else
			return
		end
		menu.heroPending = true
		backToBag()
	end)

	-- AUTO SELL: its own screen, with a back arrow to the BAG.
	local autoSellModal = SuperheroTheme.modal({
		name = "BagAutoSell",
		title = "AUTO SELL",
		parent = menuLayer,
		size = UDim2.fromScale(0.8, 0.74),
		showBack = true,
	})
	local autoSell = AutoSellGrid.create(autoSellModal.content, AutoSellGrid.GEAR, function(keys: { string })
		menu.autoSellPending += 1
		callbacks.onAutoSell(keys)
	end)

	menu = {
		callbacks = callbacks,
		modal = modal,
		tabs = tabs,
		tab = "All",
		searchWrap = searchWrap,
		search = search,
		countLabel = countLabel,
		list = list,
		grid = grid,
		listEmpty = listEmpty,
		tiles = {},
		details = details,
		chooser = chooser,
		compare = compare,
		crafter = crafter,
		heroConfirm = heroConfirm,
		heroPending = false,
		fresh = nil,
		revealLayer = revealLayer,
		sortLabel = sortLabel,
		autoSellButton = autoSellButton,
		autoSellModal = autoSellModal,
		autoSell = autoSell,
		autoSellPending = 0,
		sellButton = sellButton,
		multiButton = multiButton,
		rarityTicks = rarityTicks,
		multi = false,
		marked = {},
		sellArmed = nil,
		sellPending = false,
		view = nil,
		selected = nil,
		selectedAt = 1,
		screen = nil,
		resumeScreen = "Bag",
		using = nil,
		equipping = false,
		opening = false,
	}

	for key, btn in tabs do
		btn.root.Activated:Connect(function()
			if menu.tab ~= key then
				SoundPlayer.play("ui_tab")
			end
			menu.tab = key
			menu.selectedAt = 1
			menu.list.CanvasPosition = Vector2.zero
			refresh(menu)
		end)
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		menu.selectedAt = 1
		refresh(menu)
	end)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		sizeGrid(menu)
	end)
	details.lockButton.root.Activated:Connect(function()
		local view = menu.view
		local entry = if view and menu.selected then findEntry(view, menu.selected) else nil
		local piece = if entry then entry.piece else nil
		if piece == nil or menu.sellPending then
			return
		end
		menu.sellArmed = nil
		SoundPlayer.play(if piece.locked then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onLock(piece.id, not piece.locked)
	end)
	details.forgeButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.onGear("Reforge")
	end)
	local function requestOpen(id: string, all: boolean)
		if menu.opening then
			return
		end
		menu.opening = true
		SoundPlayer.play("ui_click")
		callbacks.onOpenBag(id, all)
	end
	details.openAll.root.Activated:Connect(function()
		local view = menu.view
		local entry = if view and menu.selected then findEntry(view, menu.selected) else nil
		local item = if entry then entry.item else nil
		if item and item.use == "LootBag" then
			requestOpen(item.id, true)
		end
	end)
	details.action.root.Activated:Connect(function()
		local view = menu.view
		local entry = if view and menu.selected then findEntry(view, menu.selected) else nil
		if view == nil or entry == nil then
			return
		end
		local item = entry.item
		if item and item.heroId then
			local hero = view.heroes[item.heroId]
			if menu.heroPending or (hero and hero.grade >= SummonConfig.MAX_GRADE) then
				SoundPlayer.play("ui_error")
				return
			end
			menu.using = entry
			confirmedGrade = if hero then hero.grade else -1
			heroConfirm.titleLabel.Text = "USE HERO ITEM?"
			BagArt.showEntry(portrait, entry)
			heroName.Text = string.upper(entry.name)
			heroName.TextColor3 = if entry.rarity == "Divine"
				then COLORS.CyanLight
				elseif entry.rarity == "Limited" then COLORS.Rarity.Limited
				else Color3.fromRGB(228, 166, 255)
			SuperheroTheme.styleHeroGrade(effect, if hero then hero.grade + 1 else 0, COLORS.GoldLight)
			effect.Text = if hero then `GRADE +{hero.grade}  >  +{hero.grade + 1}` else "UNLOCK IN HEROES"
			showScreen(menu, "ConfirmHero")
			return
		end
		if item and item.skinId then
			local skin = SkinDefinitions[item.skinId]
			if menu.heroPending or Skins.useProblem(item.skinId, view.skins, view.heroes) then
				SoundPlayer.play("ui_error")
				return
			end
			menu.using = entry
			heroConfirm.titleLabel.Text = "USE SKIN ITEM?"
			BagArt.showEntry(portrait, entry)
			heroName.Text = string.upper(entry.name)
			heroName.TextColor3 = skin.color
			SuperheroTheme.styleHeroGrade(effect, 0, COLORS.EmeraldLight)
			effect.Text = `{BagArt.heroName(skin.hero)}: +{math.round(skin.bonus * 100)}% HP AND ATTACK`
			showScreen(menu, "ConfirmHero")
			return
		end
		if item and item.passId then
			if menu.heroPending or Passes.has(view, item.passId) then
				SoundPlayer.play("ui_error")
				return
			end
			menu.using = entry
			heroConfirm.titleLabel.Text = "USE GAMEPASS?"
			BagArt.showEntry(portrait, entry)
			heroName.Text = string.upper(entry.name)
			heroName.TextColor3 = COLORS.GoldLight
			SuperheroTheme.styleHeroGrade(effect, 0, COLORS.EmeraldLight)
			effect.Text = ShopConfig.PASSES[item.passId].blurb
			showScreen(menu, "ConfirmHero")
			return
		end
		if item and item.use == "Hatch" then
			SoundPlayer.play("ui_click")
			callbacks.onHatchery()
			return
		end
		if item and item.use == "Recruit" then
			SoundPlayer.play("ui_click")
			callbacks.onRecruit()
			return
		end
		if item and item.use == "Arena" then
			if ArenaMenu.locked() then
				SoundPlayer.play("ui_error")
				BagArt.popUp(menu.details.body, "THE ARENA OPENS SOON", COLORS.CrimsonLight, 0.8)
				return
			end
			SoundPlayer.play("ui_click")
			callbacks.onArena()
			return
		end
		if item and item.use == "GuildBoss" then
			SoundPlayer.play("ui_click")
			callbacks.onGuildBoss()
			return
		end
		if item and item.use == "Gear" then
			callbacks.onGear(item.gearTab or "Reforge", item.act, item.chapter)
			return
		end
		if item and item.use == "LootBag" then
			requestOpen(item.id, false)
			return
		end
		if item and item.use == "GuildBag" then
			SoundPlayer.play("ui_click")
			callbacks.onOpenBag(item.id, false)
			return
		end
		if item and item.use == "Craft" then
			if entry.count < SummonConfig.CRAFT_TOKENS then
				SoundPlayer.play("ui_error")
				BagArt.popUp(
					menu.details.body,
					`COLLECT {SummonConfig.CRAFT_TOKENS} TO CRAFT`,
					COLORS.CrimsonLight,
					0.8
				)
				return
			end
			SoundPlayer.play("ui_click")
			menu.using = entry
			showScreen(menu, "Craft")
			MythicCrafter.show(crafter, entry, view)
			return
		end
		local mode: HeroChooser.Mode = if entry.piece
			then "Gear"
			elseif item and item.use == "Scroll" then "Scroll"
			else "Emblem"
		menu.using = entry
		showScreen(menu, "Choose")
		HeroChooser.show(chooser, mode, entry, view)
	end)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)

	-- SELL asks "SURE?" first; a second tap in time sells.
	sellButton.root.Activated:Connect(function()
		local view = menu.view
		if view == nil or menu.sellPending then
			return
		end
		local list = toSell(menu, entries(view))
		if #list == 0 then
			SoundPlayer.play("ui_error")
			local entry = if menu.selected then findEntry(view, menu.selected) else nil
			if not menu.multi and entry and entry.piece then
				sayUnsellable(menu, entry.piece)
			end
			return
		end
		local key = saleKey(list)
		if menu.sellArmed ~= key then
			menu.sellArmed = key
			SoundPlayer.play("ui_arm_sell")
			refresh(menu)
			task.delay(SELL_CONFIRM_TIME, function()
				if menu.sellArmed == key then
					menu.sellArmed = nil
					refresh(menu)
				end
			end)
			return
		end
		local ids: { number } = {}
		for _, entry in list do
			if entry.piece then
				table.insert(ids, entry.piece.id)
			end
		end
		menu.sellPending = true
		menu.sellArmed = nil
		refresh(menu)
		callbacks.onSell(ids)
	end)

	multiButton.root.Activated:Connect(function()
		if menu.view == nil or menu.sellPending then
			return
		end
		SoundPlayer.play(if menu.multi then "ui_toggle_off" else "ui_toggle_on")
		setMulti(menu, not menu.multi)
		refresh(menu)
	end)

	autoSellButton.root.Activated:Connect(function()
		local view = menu.view
		if view == nil or menu.sellPending then
			return
		end
		SoundPlayer.play("ui_click")
		if not Passes.has(view, "AutoSell") then
			callbacks.onBuyPass("AutoSell")
			return
		end
		menu.sellArmed = nil
		if menu.autoSellPending == 0 then
			AutoSellGrid.setData(autoSell, view.gearAutoSell)
		end
		showScreen(menu, "AutoSell")
	end)
	if autoSellModal.backButton then
		autoSellModal.backButton.root.Activated:Connect(backToBag)
	end
	autoSellModal.closeButton.root.Activated:Connect(close)
	autoSellModal.shade.Activated:Connect(close)

	return menu
end

-- Opens the BAG on `tab`, or at one item (`itemId`, BagItems' id) on its own tab. With neither, at the newest thing that
-- came since it was last open (the red dot), or where it was.
function BagMenu.open(menu: BagMenu, tab: ("Heroes" | "Gear" | "Misc")?, itemId: string?)
	setMulti(menu, false)
	local wanted = itemId or (if tab then nil else menu.fresh)
	if menu.fresh then
		menu.fresh = nil
		menu.callbacks.onFresh(false)
	end
	local item: BagItems.BagItem? = nil
	for _, candidate in BagItems do
		if candidate.id == wanted then
			item = candidate
		end
	end
	if tab or item then
		menu.tab = if item then item.tab else tab :: Tab
		menu.selectedAt = 1
		menu.list.CanvasPosition = Vector2.zero
		menu.search.Text = ""
	end
	if item then
		menu.selected = `item:{item.id}`
	end
	showScreen(menu, "Bag")
	refresh(menu)
	sizeGrid(menu)
	if item then
		-- Down to it, once the tiles have their places.
		task.defer(function()
			local tile = menu.tiles[`item:{item.id}`]
			if tile and tile.button.Visible then
				local below = tile.button.AbsolutePosition.Y
					+ tile.button.AbsoluteSize.Y
					- menu.list.AbsolutePosition.Y
					- menu.list.AbsoluteSize.Y
				menu.list.CanvasPosition += Vector2.new(0, math.max(0, below))
			end
		end)
	end
end

function BagMenu.close(menu: BagMenu)
	if menu.screen == nil then
		return
	end
	SoundPlayer.play("ui_modal_close")
	showScreen(menu, nil)
	menu.equipping = false
	setMulti(menu, false)
	menu.callbacks.onClose()
end

function BagMenu.isOpen(menu: BagMenu): boolean
	return menu.screen ~= nil
end

-- Hides the BAG without closing it, for EMBLEMS (an emblem token's USE); resume shows it again.
function BagMenu.hide(menu: BagMenu)
	menu.resumeScreen = menu.screen or "Bag"
	showScreen(menu, nil)
end

-- Shows the screen the BAG was hidden on, with the numbers as they are now.
function BagMenu.resume(menu: BagMenu)
	local view = menu.view
	local using = menu.using
	if menu.resumeScreen == "Choose" and view and using then
		showScreen(menu, "Choose")
		HeroChooser.setData(menu.chooser, view, findEntry(view, using.key))
	else
		BagMenu.open(menu)
	end
end

-- New numbers from the server: the screen showing follows them.
function BagMenu.setData(menu: BagMenu, view: PlayerView)
	local before = menu.view
	if before and menu.screen == nil then
		for _, item in BagItems do
			if table.find(NEWS, item.use) and item.count(view) > item.count(before) then
				menu.fresh = item.id
				menu.callbacks.onFresh(true)
			end
		end
	end
	menu.view = view
	local using = menu.using
	local entry = if using then findEntry(view, using.key) else nil
	if entry then
		menu.using = entry
	end
	if menu.screen == "Bag" then
		refresh(menu)
	elseif menu.screen == "Choose" and using then
		HeroChooser.setData(menu.chooser, view, entry)
	elseif menu.screen == "Compare" then
		GearCompare.setData(menu.compare, view, if entry then entry.piece else nil)
	elseif menu.screen == "AutoSell" and menu.autoSellPending == 0 then
		AutoSellGrid.setData(menu.autoSell, view.gearAutoSell)
	elseif menu.screen == "Craft" then
		MythicCrafter.setData(menu.crafter, view, entry)
	end
end

-- The server's answer to an AUTO SELL change ("AutoSellSet" or "Refused"): once every change is in,
-- the grid shows the save's boxes.
function BagMenu.autoSellAnswered(menu: BagMenu)
	menu.autoSellPending = math.max(menu.autoSellPending - 1, 0)
	local view = menu.view
	if menu.screen == "AutoSell" and menu.autoSellPending == 0 and view then
		AutoSellGrid.setData(menu.autoSell, view.gearAutoSell)
	end
end

-- The server's answer to a loot bag's OPEN ("Opened" with what it gave, or "OpenRefused" with why).
function BagMenu.lootBagAnswered(menu: BagMenu, kind: string, value: any)
	menu.opening = false
	if kind == "OpenRefused" and menu.screen == "Bag" then
		SoundPlayer.play("ui_error")
		BagArt.popUp(
			menu.details.body,
			if typeof(value) == "string" then value else "CAN'T OPEN",
			COLORS.CrimsonLight,
			0.8
		)
	end
end

function BagMenu.heroItemAnswered(menu: BagMenu, kind: string, result: SummonTypes.SummonResult?)
	menu.heroPending = false
	if menu.screen ~= "Bag" then
		return
	end
	if kind == "HeroItemRefused" or not result then
		BagArt.popUp(menu.modal.content, "ITEM NOT USED", COLORS.CrimsonLight, 0.8)
		return
	end
	local layer = menu.revealLayer
	if layer then
		local title = if result.outcome == "New" then "HERO UNLOCKED!" else "GRADE UP!"
		SummonReveal.play(layer, { result }, { skip = false, title = title }, function() end)
	end
end

-- The server's answer to USE ONE on a sealed skin ("SkinItemUsed" with its id, or "SkinItemRefused").
function BagMenu.skinItemAnswered(menu: BagMenu, kind: string, skinId: unknown)
	menu.heroPending = false
	if menu.screen ~= "Bag" then
		return
	end
	local skin = if typeof(skinId) == "string" then SkinDefinitions[skinId] else nil
	if kind ~= "SkinItemUsed" or typeof(skinId) ~= "string" or skin == nil then
		SoundPlayer.play("ui_error")
		BagArt.popUp(menu.modal.content, "ITEM NOT USED", COLORS.CrimsonLight, 0.8)
		return
	end
	local layer = menu.revealLayer
	if layer then
		local stepping: RBXScriptConnection? = nil
		local line = `{BagArt.heroName(skin.hero)} WEARS IT NOW`
		local scene = CrystalScene.skin(layer, skinId, "SKIN UNLOCKED!", line, function()
			if stepping then
				stepping:Disconnect()
			end
		end, true)
		stepping = RunService.RenderStepped:Connect(scene.step)
	end
end

-- The server's answer to USE ONE on a sealed gamepass: the pass that's on now, or why it isn't.
function BagMenu.passAnswered(menu: BagMenu, passId: string?, why: string?)
	menu.heroPending = false
	local item = if passId then ItemWindow.item("Pass", passId) else nil
	local layer = menu.revealLayer
	if passId == nil or item == nil then
		if menu.screen == "Bag" then
			SoundPlayer.play("ui_error")
			BagArt.popUp(menu.modal.content, why or "ITEM NOT USED", COLORS.CrimsonLight, 0.8)
		end
	elseif layer then
		SoundPlayer.play("battle_drop_special")
		ItemWindow.show(layer, {
			title = "PASS UNLOCKED!",
			item = item,
			lines = { ShopConfig.PASSES[passId].blurb },
			buttons = { { text = "GREAT!", color = "Green" } },
		})
	end
end

-- The server's answer to CRAFT MYTHIC's CRAFT: "Crafted" with the summon result (the hero gets the
-- summon reveal, then CRAFT MYTHIC shows the new numbers) or "CraftRefused".
function BagMenu.craftAnswered(menu: BagMenu, kind: string, value: any)
	MythicCrafter.answered(menu.crafter, kind)
	local layer = menu.revealLayer
	if kind ~= "Crafted" or typeof(value) ~= "table" or layer == nil then
		return
	end
	local result = value :: SummonTypes.SummonResult
	SummonReveal.play(layer, { result }, { skip = false, title = "MYTHIC CRAFTED!" }, function()
		if menu.screen == "Craft" then
			local word = if result.outcome == "New" then "NEW HERO!" else `GRADE +{result.grade}!`
			BagArt.popUp(menu.crafter.modal.content, word, COLORS.GoldLight, 0.8, result.grade)
		end
	end)
end

-- The server's answer to SELL, to LOCK ("Locked" with the piece's id and whether it's locked now, or
-- "LockRefused"), and to the compare screen's EQUIP: back to the BAG, on the piece.
function BagMenu.gearAnswered(menu: BagMenu, kind: string, value: any, extra: any)
	if kind == "Locked" or kind == "LockRefused" then
		-- A sale or an EQUIP may still be waiting for its own answer.
		if menu.screen == "Bag" then
			refresh(menu)
			if kind == "Locked" then
				BagArt.popUp(menu.details.body, if extra then "LOCKED!" else "UNLOCKED", COLORS.GoldLight, 0.8)
			else
				SoundPlayer.play("ui_error")
			end
		end
		return
	end
	if menu.sellPending and (kind == "Sold" or kind == "Refused") then
		menu.sellPending = false
		if kind == "Sold" then
			setMulti(menu, false)
		end
		if menu.screen == "Bag" then
			refresh(menu)
			if kind == "Sold" then
				SoundPlayer.play("prog_gems_clink")
				local gems = if typeof(value) == "number" then value else 0
				BagArt.popUp(menu.details.body, `+{MenuKit.withCommas(gems)} GEMS`, COLORS.CyanLight, 0.8)
			else
				SoundPlayer.play("ui_error")
				BagArt.popUp(menu.details.body, "COULDN'T SELL THAT", COLORS.CrimsonLight, 0.8)
			end
		end
		return
	end
	if not menu.equipping then
		return
	end
	menu.equipping = false
	if kind == "Equipped" then
		if menu.screen ~= nil then
			SoundPlayer.play("prog_equip")
			showScreen(menu, "Bag")
			refresh(menu)
			BagArt.popUp(menu.details.body, "EQUIPPED!", COLORS.EmeraldLight, 0.8)
		end
	else
		SoundPlayer.play("ui_error")
		GearCompare.refused(menu.compare)
	end
end

return BagMenu
