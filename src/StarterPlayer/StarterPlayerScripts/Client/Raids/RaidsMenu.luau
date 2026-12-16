--!strict
-- Solo ladder and party navigation for Raids. The server owns the run, drop roll and restart clock.
-- Visual layout:
--   Screen 1 (Hub):  4-boss vertical comic-book poster gauntlet (I..IV) with each boss's arena map,
--                    spinning signature pixel VFX halo, still sprite, chase-drop preview, and tier pips.
--   Screen 2 (Boss): Full-height Boss War Room with 3 tactile difficulty tabs, icon-driven power matchup
--                    & currency chips, 5 clickable shimmering RarityCard drops + Item Inspect popup,
--                    tabbed Boss Intel popup, BR/BL/FR/FL rarity-framed squad bar, and Solo/Party CTAs.
--   Result Screen:   Boss-themed portrait card, outcome banner, currency chips, shimmering drop card.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local F = game:GetService("ReplicatedStorage").Features

local Config = require(F.Raids.RaidsConfig)
local Defs = require(F.Raids.RaidsDefinitions)
local Rules = require(F.Raids.RaidsRules)
local Data = require(F.PlayerData.PlayerDataTypes)
local Heroes = require(F.Heroes.HeroDefinitions)
local HeroStats = require(F.Heroes.HeroStats)
local Slots = require(F.Heroes.TeamSlots)
local Emblems = require(F.Emblems.EmblemStats)
local Pets = require(F.Pets.PetStats)
local Gear = require(F.Gear.GearDefinitions)
local Stats = require(F.Gear.GearStats)
local Sheets = require(F.Sprites.SpriteSheets)
local HeroArt = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local ResultKit = require(Client.UI.ResultKit)
local Passes = require(F.Shop.Passes)
local Kit = require(Client.UI.MenuKit)
local Theme = require(Client.UI.SuperheroTheme)
local Sound = require(Client.Audio.SoundPlayer)
local UI = require(Client.WorldBoss.WorldUI)
local Panel = require(script.Parent.PartyPanel)

local C, P = Theme.COLORS, Theme.PALETTES
local scale, commas = UDim2.fromScale, Kit.withCommas
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right
local click, button = Panel.click, Panel.button
local me = Players.LocalPlayer.UserId

local Menu = {}

type Boss = Defs.Boss
type View = Data.PlayerView
type Callbacks = {
	party: (string, any?, any?) -> (),
	focus: () -> (),
	fight: (string, string, { string }) -> (),
	auto: (boolean) -> (),
	leave: () -> (),
	back: () -> (),
	bag: (() -> ())?,
}
export type Menu = {
	confirmExit: () -> (),
	open: () -> (),
	close: () -> (),
	data: (View) -> (),
	loaded: (boolean) -> (),
	event: (string, any) -> (),
}

type BossStyle = {
	roman: string,
	accent: Color3,
	light: Color3,
	deep: Color3,
	tint: Color3,
	vfxKey: string,
	spinSpeed: number,
	-- Uniform head-size bust framing inside the Hub poster's 0..0.67 PortraitStage
	-- (Deceptive God's head height excludes his tall horns so all 4 faces match 1:1!)
	bustW: number,
	bustH: number,
	bustX: number,
	bustY: number,
}

type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

local BOSS_STYLES: { [string]: BossStyle } = {
	RaidDeceptiveGod = {
		roman = "I",
		accent = Color3.fromRGB(64, 226, 134),
		light = Color3.fromRGB(168, 255, 204),
		deep = Color3.fromRGB(16, 68, 46),
		tint = Color3.fromRGB(186, 232, 206),
		vfxKey = "swirl",
		spinSpeed = 16,
		bustW = 1.93,
		bustH = 1.63,
		bustX = 0.58,
		bustY = 0.724,
	},
	RaidMadRobot = {
		roman = "II",
		accent = Color3.fromRGB(246, 72, 92),
		light = Color3.fromRGB(255, 168, 174),
		deep = Color3.fromRGB(92, 18, 28),
		tint = Color3.fromRGB(238, 182, 188),
		vfxKey = "reticle",
		spinSpeed = -20,
		bustW = 1.21,
		bustH = 1.015,
		bustX = 0.54,
		bustY = 0.785,
	},
	RaidGauntletTitan = {
		roman = "III",
		accent = Color3.fromRGB(198, 92, 255),
		light = Color3.fromRGB(255, 226, 132),
		deep = Color3.fromRGB(68, 22, 108),
		tint = Color3.fromRGB(214, 186, 244),
		vfxKey = "stoneRing",
		spinSpeed = 12,
		bustW = 2.05,
		bustH = 1.73,
		bustX = 0.46,
		bustY = 0.872,
	},
	RaidDrDemise = {
		roman = "IV",
		accent = Color3.fromRGB(54, 236, 126),
		light = Color3.fromRGB(188, 255, 182),
		deep = Color3.fromRGB(16, 64, 34),
		tint = Color3.fromRGB(180, 236, 192),
		vfxKey = "runeCircle",
		spinSpeed = -14,
		bustW = 1.97,
		bustH = 1.66,
		bustX = 0.52,
		bustY = 0.855,
	},
}

local FIGHT_PALETTE: Theme.ButtonPalette = {
	top = Color3.fromRGB(246, 86, 98),
	mid = C.Crimson,
	deep = C.CrimsonDeep,
	text = C.White,
}
local COOP_PALETTE: Theme.ButtonPalette = {
	top = C.CyanLight,
	mid = C.Cyan,
	deep = C.CyanDeep,
	text = C.White,
}
local TAB_INACTIVE: Theme.ButtonPalette = {
	top = C.SteelLight,
	mid = C.Steel,
	deep = C.SteelDeep,
	text = C.OffWhite,
}
local TIER_PALETTES: { Theme.ButtonPalette } = {
	{ top = Color3.fromRGB(86, 232, 138), mid = C.Emerald, deep = C.EmeraldDeep, text = C.White },
	{
		top = Color3.fromRGB(255, 174, 68),
		mid = Color3.fromRGB(228, 110, 32),
		deep = Color3.fromRGB(132, 52, 12),
		text = C.White,
	},
	{
		top = Color3.fromRGB(246, 86, 108),
		mid = C.Crimson,
		deep = C.CrimsonDeep,
		text = C.White,
	},
}
local TIER_PIP_COLORS = {
	{
		border = Color3.fromRGB(78, 236, 138),
		fill = Color3.fromRGB(16, 62, 38),
		text = Color3.fromRGB(152, 255, 192),
	},
	{
		border = Color3.fromRGB(255, 168, 56),
		fill = Color3.fromRGB(84, 42, 14),
		text = Color3.fromRGB(255, 212, 134),
	},
	{
		border = Color3.fromRGB(248, 72, 104),
		fill = Color3.fromRGB(86, 18, 36),
		text = Color3.fromRGB(255, 158, 178),
	},
}
local TIER_SHORT = { "N", "H", "NM" }
local RARITY_RANK: { [string]: number } = {
	Common = 1,
	Rare = 2,
	Epic = 3,
	Legendary = 4,
	Mythic = 5,
	Secret = 6,
	Divine = 7,
}

local function styleOf(bossId: string): BossStyle
	return BOSS_STYLES[bossId] or BOSS_STYLES.RaidDeceptiveGod
end

local function shortNum(n: number): string
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		local k = n / 1e3
		if k >= 100 or math.abs(k - math.round(k)) < 0.05 then
			return string.format("%dK", math.round(k))
		end
		return string.format("%.1fK", k)
	end
	return tostring(math.floor(n))
end

local function percent(chance: number): string
	return string.format("%.6g%%", chance * 100)
end

local function bossVfxImage(bossId: string, key: string): string
	local sprite = Sheets.enemies[bossId]
	if sprite and sprite.ultimateEffects then
		local entry = (sprite.ultimateEffects :: any)[key]
		if entry and entry.image then
			return entry.image
		end
	end
	return ""
end

local function applyStillBoss(img: ImageLabel, bossId: string)
	local sprite = Sheets.enemies[bossId]
	if not sprite then
		return
	end
	local idx = (sprite.idle[1] or 1) - 1
	img.Image = sprite.images[1]
	img.ImageRectSize = sprite.cellSize
	img.ImageRectOffset =
		Vector2.new(idx % sprite.columns * sprite.cellSize.X, math.floor(idx / sprite.columns) * sprite.cellSize.Y)
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
end

local function sortedDrops(boss: Boss): { Defs.Piece }
	local list = table.clone(boss.items)
	local order: { [string]: number } = {}
	for idx, item in boss.items do
		order[item.id] = idx
	end
	table.sort(list, function(a, b)
		local ra = RARITY_RANK[a.rarity] or 0
		local rb = RARITY_RANK[b.rarity] or 0
		if ra ~= rb then
			return ra < rb
		end
		return (order[a.id] or 0) < (order[b.id] or 0)
	end)
	return list
end

-- =============================================================================
-- OFFICIAL SHIMMERING RARITY CARD HELPER (exact SuperheroTheme rarity colors!)
-- =============================================================================
local function buildRarityCard(parent: GuiObject, zIndex: number, iconPad: number?, bottomReserve: number?): RarityCard
	local pad = iconPad or 0.08
	local reserve = bottomReserve or 0

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = C.White
	rim.BorderSizePixel = 0
	rim.Size = scale(1, 1)
	rim.ZIndex = zIndex
	rim.Parent = parent
	Theme.corner(rim, 4)
	Theme.stroke(rim, C.Ink, 2)
	local rimGrad = Theme.gradient(rim, C.White, C.White, 90)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = C.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = rim
	Theme.corner(plate, 3)
	local plateGrad = Theme.gradient(plate, C.PlateTop, C.Inset, 90)
	Theme.stroke(plate, C.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = scale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = scale(pad, pad)
	icon.Size = scale(1 - pad * 2, 1 - pad * 2 - reserve)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = zIndex + 2
	icon.Parent = plate

	return {
		plate = plate,
		rimGradient = rimGrad,
		plateGradient = plateGrad,
		glow = glow,
		icon = icon,
	}
end

local function showOnRarityCard(card: RarityCard, gearId: string)
	Kit.showGear(card.icon, gearId)
	local def = Gear[gearId]
	local rarity = if def then def.rarity else "Legendary"
	Theme.styleRarityRim(card.rimGradient, rarity)
	Theme.styleRarityPlate(card.plateGradient, rarity)
	Theme.styleRarityGlow(card.glow, rarity, true)
end

-- =============================================================================
-- UNIFIED ITEM INSPECT POPUP (transparent square card, equal stat slots, padded scroll)
-- =============================================================================
local function buildItemPopup(parent: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "ItemShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = scale(1, 1)
	shade.Visible = false
	shade.ZIndex = 30
	shade.Parent = parent

	local card = Instance.new("TextButton")
	card.Name = "ItemCard"
	card.Text = ""
	card.AutoButtonColor = false
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = scale(0.5, 0.5)
	card.Size = scale(0.68, 0.84)
	card.BackgroundColor3 = C.NavyBottom
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = shade
	Theme.corner(card, 5)
	Theme.gradient(card, C.NavyTop, C.NavyBottom, 90)
	local cardStroke = Theme.stroke(card, C.Gold, 2.6)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = card

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.896, 0.036),
		size = scale(0.069, 0.080),
		parent = card,
		palette = FIGHT_PALETTE,
		zIndex = 35,
	})

	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.BackgroundTransparency = 1
	iconHolder.Position = scale(0.035, 0.042)
	iconHolder.Size = scale(0.215, 0.290)
	iconHolder.BorderSizePixel = 0
	iconHolder.ZIndex = 32
	iconHolder.Parent = card
	local iconAspect = Instance.new("UIAspectRatioConstraint")
	iconAspect.AspectRatio = 1
	iconAspect.DominantAxis = Enum.DominantAxis.Height
	iconAspect.AspectType = Enum.AspectType.FitWithinMaxSize
	iconAspect.Parent = iconHolder
	local rarityCard = buildRarityCard(iconHolder, 32, 0.08)

	local badge = Theme.rarityBadge({
		name = "RarityBadge",
		position = scale(0.268, 0.042),
		size = scale(0.215, 0.072),
		parent = card,
		zIndex = 33,
	})

	local slotChip = UI.box(card, "SlotChip", 0.495, 0.042, 0.175, 0.072, C.SteelDeep, C.Track)
	slotChip.ZIndex = 33
	local slotLabel = Theme.text("Slot", "", C.OffWhite, scale(0.08, 0.14), scale(0.84, 0.72), slotChip, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local chanceChip = UI.box(card, "ChanceChip", 0.682, 0.042, 0.200, 0.072, C.GoldDeep, C.Track)
	chanceChip.ZIndex = 33
	local chanceStroke = chanceChip:FindFirstChildOfClass("UIStroke") :: UIStroke
	local chanceLabel = Theme.text("Chance", "", C.GoldLight, scale(0.06, 0.14), scale(0.88, 0.72), chanceChip, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local nameLabel = Theme.text("Name", "", C.White, scale(0.268, 0.130), scale(0.697, 0.105), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 33,
	})

	local sourcePill = UI.box(card, "SourcePill", 0.268, 0.250, 0.697, 0.082, C.GoldDeep, C.Track)
	sourcePill.ZIndex = 33
	local sourceIcon = Theme.icon("BossIcon", "", scale(0.018, 0.5), scale(0.08, 0.78), sourcePill, true)
	sourceIcon.AnchorPoint = Vector2.new(0, 0.5)
	sourceIcon.ZIndex = 34
	local sourceLabel = Theme.text("Source", "", C.GoldLight, scale(0.108, 0.12), scale(0.872, 0.76), sourcePill, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local statsBar = UI.box(card, "StatsBar", 0.035, 0.354, 0.930, 0.102, C.SteelDeep, C.Inset)
	statsBar.ZIndex = 32
	local gradePill = UI.box(statsBar, "GradePill", 0.012, 0.14, 0.138, 0.72, C.GoldDeep, C.Track)
	gradePill.ZIndex = 33
	Theme.text("GradeTag", "GRADE S", C.GoldLight, scale(0.06, 0.12), scale(0.88, 0.76), gradePill, {
		strokeThickness = 1.4,
		zIndex = 34,
	})

	local statsRow = Instance.new("Frame")
	statsRow.Name = "StatsRow"
	statsRow.BackgroundTransparency = 1
	statsRow.Position = scale(0.164, 0.14)
	statsRow.Size = scale(0.824, 0.72)
	statsRow.ZIndex = 33
	statsRow.Parent = statsBar

	local descBox = UI.box(card, "DescBox", 0.035, 0.476, 0.930, 0.440, C.SteelDeep, C.Inset)
	descBox.ZIndex = 32

	local descScroll = Instance.new("ScrollingFrame")
	descScroll.Name = "DescScroll"
	descScroll.BackgroundTransparency = 1
	descScroll.BorderSizePixel = 0
	descScroll.Position = UDim2.fromOffset(6, 6)
	descScroll.Size = UDim2.new(1, -12, 1, -12)
	descScroll.CanvasSize = UDim2.new()
	descScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	descScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	descScroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	descScroll.ScrollBarThickness = 5
	descScroll.ScrollBarImageColor3 = C.Gold
	descScroll.ZIndex = 33
	descScroll.Parent = descBox

	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingLeft = UDim.new(0, 3)
	scrollPad.PaddingRight = UDim.new(0, 4)
	scrollPad.PaddingTop = UDim.new(0, 3)
	scrollPad.PaddingBottom = UDim.new(0, 3)
	scrollPad.Parent = descScroll

	local descLayout = Instance.new("UIListLayout")
	descLayout.FillDirection = Enum.FillDirection.Vertical
	descLayout.SortOrder = Enum.SortOrder.LayoutOrder
	descLayout.Padding = UDim.new(0, 8)
	descLayout.Parent = descScroll

	local function buildEffectCard(
		name: string,
		tagText: string,
		accent: Color3,
		titleColor: Color3,
		order: number
	): (Frame, TextLabel, TextLabel, TextLabel)
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.BackgroundColor3 = C.Track
		holder.BorderSizePixel = 0
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.Size = scale(1, 0)
		holder.LayoutOrder = order
		holder.ZIndex = 34
		holder.Parent = descScroll
		Theme.corner(holder, 4)
		Theme.stroke(holder, accent, 1.5)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = holder

		local inner = Instance.new("UIListLayout")
		inner.FillDirection = Enum.FillDirection.Vertical
		inner.SortOrder = Enum.SortOrder.LayoutOrder
		inner.Padding = UDim.new(0, 5)
		inner.Parent = holder

		local headerRow = Instance.new("Frame")
		headerRow.Name = "Header"
		headerRow.BackgroundTransparency = 1
		headerRow.AutomaticSize = Enum.AutomaticSize.Y
		headerRow.Size = scale(1, 0)
		headerRow.LayoutOrder = 1
		headerRow.ZIndex = 35
		headerRow.Parent = holder

		local tLbl = Instance.new("TextLabel")
		tLbl.Name = "Title"
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Arcade
		tLbl.Text = tagText
		tLbl.TextColor3 = titleColor
		tLbl.TextSize = 16
		tLbl.TextXAlignment = left
		tLbl.AutomaticSize = Enum.AutomaticSize.Y
		tLbl.Size = scale(0.76, 0)
		tLbl.ZIndex = 35
		tLbl.Parent = headerRow
		local tStroke = Instance.new("UIStroke")
		tStroke.Color = C.Ink
		tStroke.Thickness = 1.6
		tStroke.Parent = tLbl

		local metaLbl = Instance.new("TextLabel")
		metaLbl.Name = "Meta"
		metaLbl.BackgroundTransparency = 1
		metaLbl.Font = Enum.Font.Arcade
		metaLbl.Text = tagText
		metaLbl.TextColor3 = accent:Lerp(C.White, 0.35)
		metaLbl.TextSize = 13
		metaLbl.TextXAlignment = right
		metaLbl.AnchorPoint = Vector2.new(1, 0)
		metaLbl.Position = scale(1, 0)
		metaLbl.AutomaticSize = Enum.AutomaticSize.Y
		metaLbl.Size = scale(0.24, 0)
		metaLbl.ZIndex = 35
		metaLbl.Parent = headerRow
		local mStroke = Instance.new("UIStroke")
		mStroke.Color = C.Ink
		mStroke.Thickness = 1.3
		mStroke.Parent = metaLbl

		local bLbl = Instance.new("TextLabel")
		bLbl.Name = "Body"
		bLbl.BackgroundTransparency = 1
		bLbl.Font = Enum.Font.Arcade
		bLbl.Text = ""
		bLbl.TextColor3 = C.OffWhite
		bLbl.TextSize = 15
		bLbl.TextWrapped = true
		bLbl.TextXAlignment = left
		bLbl.TextYAlignment = Enum.TextYAlignment.Top
		bLbl.AutomaticSize = Enum.AutomaticSize.Y
		bLbl.Size = scale(1, 0)
		bLbl.LayoutOrder = 2
		bLbl.ZIndex = 35
		bLbl.Parent = holder
		local bStroke = Instance.new("UIStroke")
		bStroke.Color = C.Ink
		bStroke.Thickness = 1.2
		bStroke.Parent = bLbl

		return holder, tLbl, metaLbl, bLbl
	end

	local passiveBox, passiveTitle, passiveMeta, passiveBody =
		buildEffectCard("PassiveCard", "PASSIVE", C.GoldDeep, C.GoldLight, 1)
	local abilityBox, abilityTitle, abilityMeta, abilityBody =
		buildEffectCard("AbilityCard", "ABILITY", C.CyanDeep, C.CyanLight, 2)

	Theme.text("CloseHint", "TAP OUTSIDE TO CLOSE", C.Muted, scale(0.035, 0.928), scale(0.930, 0.050), card, {
		strokeThickness = 1.3,
		zIndex = 33,
	})

	local bodyPx = 15
	local function syncPopupSizes()
		local abs = parent.AbsoluteSize
		if abs.Y <= 0 then
			return
		end
		bodyPx = math.clamp(math.floor(abs.Y * 0.030), 12, 19)
		passiveTitle.TextSize = bodyPx + 2
		passiveMeta.TextSize = math.max(11, bodyPx - 2)
		passiveBody.TextSize = bodyPx
		abilityTitle.TextSize = bodyPx + 2
		abilityMeta.TextSize = math.max(11, bodyPx - 2)
		abilityBody.TextSize = bodyPx
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPopupSizes)
	syncPopupSizes()

	local function closePopup()
		shade.Visible = false
	end

	shade.Activated:Connect(function()
		Sound.play("ui_click")
		closePopup()
	end)
	closeBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		closePopup()
	end)

	local function openPopup(boss: Boss, tier: number, gearId: string, chance: number)
		local def = Gear[gearId]
		if not def then
			return
		end
		shade.Visible = true
		syncPopupSizes()

		local rarity = def.rarity
		local rarityColor = C.Rarity[rarity] or C.Steel
		showOnRarityCard(rarityCard, gearId)
		Theme.setRarityBadge(badge, rarity)
		cardStroke.Color = rarityColor
		slotLabel.Text = string.upper(def.slot)
		nameLabel.Text = string.upper(def.name)
		nameLabel.TextColor3 = rarityColor
		chanceLabel.Text = `{percent(chance)} / WIN`
		chanceLabel.TextColor3 = rarityColor:Lerp(C.White, 0.25)
		chanceStroke.Color = rarityColor

		local sprite = Sheets.enemies[boss.id]
		sourceIcon.Image = if sprite and sprite.icon then sprite.icon.image else ""
		sourceLabel.Text = `{string.upper(boss.name)}  •  {string.upper(Config.DIFFICULTIES[tier])}`

		for _, child in statsRow:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local statLines = Stats.describe(gearId, 1)
		local count = math.max(#statLines, 1)
		local gap = 0.016
		local slotW = (1 - gap * (count - 1)) / count
		for i, statText in statLines do
			local chip = UI.box(statsRow, `Stat{i}`, (i - 1) * (slotW + gap), 0, slotW, 1, C.SteelDeep, C.Track)
			chip.ZIndex = 33
			Theme.text("Text", statText, C.EmeraldLight, scale(0.05, 0.12), scale(0.90, 0.76), chip, {
				strokeThickness = 1.4,
				zIndex = 34,
			})
		end

		local pName, pDesc = Stats.describePassive(gearId, 1)
		passiveBox.Visible = pName ~= nil
		if pName then
			passiveTitle.Text = string.upper(pName)
			passiveMeta.Text = "PASSIVE"
			passiveBody.Text = pDesc or ""
		end

		local aName, aDesc, cd = Stats.describeAbility(gearId, 1)
		abilityBox.Visible = aName ~= nil
		if aName then
			abilityTitle.Text = string.upper(aName)
			abilityMeta.Text = `CD {cd}S`
			abilityBody.Text = aDesc or ""
		end

		descScroll.CanvasPosition = Vector2.zero
		panelScale.Scale = 0.94
		TweenService:Create(panelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	return shade, openPopup, closePopup
end

-- =============================================================================
-- BOSS INTEL POPUP (clean on-demand boss kit & tips — zero text walls on main screen!)
-- =============================================================================
local function buildIntelPopup(parent: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "IntelShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = C.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = scale(1, 1)
	shade.Visible = false
	shade.ZIndex = 30
	shade.Parent = parent

	local card = Instance.new("TextButton")
	card.Name = "IntelCard"
	card.Text = ""
	card.AutoButtonColor = false
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = scale(0.5, 0.5)
	card.Size = scale(0.66, 0.82)
	card.BackgroundColor3 = C.NavyBottom
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = shade
	Theme.corner(card, 5)
	Theme.gradient(card, C.NavyTop, C.NavyBottom, 90)
	local cardStroke = Theme.stroke(card, C.Gold, 2.6)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = card

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.896, 0.036),
		size = scale(0.069, 0.082),
		parent = card,
		palette = FIGHT_PALETTE,
		zIndex = 35,
	})

	local bossIcon = Theme.icon("BossIcon", "", scale(0.035, 0.092), scale(0.11, 0.135), card, true)
	bossIcon.AnchorPoint = Vector2.new(0, 0.5)
	bossIcon.ZIndex = 33
	local titleLabel = Theme.text("Title", "", C.GoldLight, scale(0.155, 0.032), scale(0.72, 0.078), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 33,
	})
	local subLabel = Theme.text("Sub", "", C.CyanLight, scale(0.155, 0.108), scale(0.72, 0.044), card, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 33,
	})

	local scrollBox = UI.box(card, "IntelBox", 0.035, 0.180, 0.930, 0.735, C.SteelDeep, C.Inset)
	scrollBox.ZIndex = 32
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(6, 6)
	scroll.Size = UDim2.new(1, -12, 1, -12)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = C.Gold
	scroll.ZIndex = 33
	scroll.Parent = scrollBox

	local sPad = Instance.new("UIPadding")
	sPad.PaddingLeft = UDim.new(0, 3)
	sPad.PaddingRight = UDim.new(0, 4)
	sPad.PaddingTop = UDim.new(0, 3)
	sPad.PaddingBottom = UDim.new(0, 3)
	sPad.Parent = scroll

	local sLayout = Instance.new("UIListLayout")
	sLayout.FillDirection = Enum.FillDirection.Vertical
	sLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sLayout.Padding = UDim.new(0, 8)
	sLayout.Parent = scroll

	type SectionCard = { tag: TextLabel, title: TextLabel, body: TextLabel }
	local sections: { SectionCard } = {}
	local sectionSpecs = {
		{ tag = "BATTLE TIP", accent = C.Emerald, color = C.EmeraldLight },
		{ tag = "TRAIT", accent = C.GoldDeep, color = C.GoldLight },
		{ tag = "ULTIMATE", accent = C.CyanDeep, color = C.CyanLight },
		{ tag = "HALF HP", accent = C.Crimson, color = C.CrimsonLight },
	}
	for i, spec in sectionSpecs do
		local box = Instance.new("Frame")
		box.Name = `Sec{i}`
		box.BackgroundColor3 = C.Track
		box.BorderSizePixel = 0
		box.AutomaticSize = Enum.AutomaticSize.Y
		box.Size = scale(1, 0)
		box.LayoutOrder = i
		box.ZIndex = 34
		box.Parent = scroll
		Theme.corner(box, 4)
		Theme.stroke(box, spec.accent, 1.5)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = box

		local inner = Instance.new("UIListLayout")
		inner.FillDirection = Enum.FillDirection.Vertical
		inner.SortOrder = Enum.SortOrder.LayoutOrder
		inner.Padding = UDim.new(0, 4)
		inner.Parent = box

		local head = Instance.new("Frame")
		head.Name = "Head"
		head.BackgroundTransparency = 1
		head.AutomaticSize = Enum.AutomaticSize.Y
		head.Size = scale(1, 0)
		head.LayoutOrder = 1
		head.ZIndex = 35
		head.Parent = box

		local tLbl = Instance.new("TextLabel")
		tLbl.Name = "Title"
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.Arcade
		tLbl.Text = ""
		tLbl.TextColor3 = spec.color
		tLbl.TextSize = 16
		tLbl.TextXAlignment = left
		tLbl.AutomaticSize = Enum.AutomaticSize.Y
		tLbl.Size = scale(0.72, 0)
		tLbl.ZIndex = 35
		tLbl.Parent = head
		Theme.stroke(tLbl, C.Ink, 1.5)

		local tagLbl = Instance.new("TextLabel")
		tagLbl.Name = "Tag"
		tagLbl.BackgroundTransparency = 1
		tagLbl.Font = Enum.Font.Arcade
		tagLbl.Text = spec.tag
		tagLbl.TextColor3 = spec.accent:Lerp(C.White, 0.35)
		tagLbl.TextSize = 13
		tagLbl.TextXAlignment = right
		tagLbl.AnchorPoint = Vector2.new(1, 0)
		tagLbl.Position = scale(1, 0)
		tagLbl.AutomaticSize = Enum.AutomaticSize.Y
		tagLbl.Size = scale(0.28, 0)
		tagLbl.ZIndex = 35
		tagLbl.Parent = head
		Theme.stroke(tagLbl, C.Ink, 1.3)

		local bLbl = Instance.new("TextLabel")
		bLbl.Name = "Body"
		bLbl.BackgroundTransparency = 1
		bLbl.Font = Enum.Font.Arcade
		bLbl.Text = ""
		bLbl.TextColor3 = C.OffWhite
		bLbl.TextSize = 15
		bLbl.TextWrapped = true
		bLbl.TextXAlignment = left
		bLbl.TextYAlignment = Enum.TextYAlignment.Top
		bLbl.AutomaticSize = Enum.AutomaticSize.Y
		bLbl.Size = scale(1, 0)
		bLbl.LayoutOrder = 2
		bLbl.ZIndex = 35
		bLbl.Parent = box
		Theme.stroke(bLbl, C.Ink, 1.2)

		sections[i] = { tag = tagLbl, title = tLbl, body = bLbl }
	end

	Theme.text("CloseHint", "TAP OUTSIDE TO CLOSE", C.Muted, scale(0.035, 0.928), scale(0.930, 0.050), card, {
		strokeThickness = 1.3,
		zIndex = 33,
	})

	local function syncSizes()
		local abs = parent.AbsoluteSize
		if abs.Y <= 0 then
			return
		end
		local px = math.clamp(math.floor(abs.Y * 0.028), 12, 18)
		for _, sec in sections do
			sec.title.TextSize = px + 2
			sec.tag.TextSize = math.max(11, px - 2)
			sec.body.TextSize = px
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncSizes)
	syncSizes()

	local function closePopup()
		shade.Visible = false
	end

	shade.Activated:Connect(function()
		Sound.play("ui_click")
		closePopup()
	end)
	closeBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		closePopup()
	end)

	local function openPopup(boss: Boss)
		shade.Visible = true
		syncSizes()
		local st = styleOf(boss.id)
		cardStroke.Color = st.accent
		local sprite = Sheets.enemies[boss.id]
		bossIcon.Image = if sprite and sprite.icon then sprite.icon.image else ""
		titleLabel.Text = string.upper(boss.name)
		titleLabel.TextColor3 = st.light
		subLabel.Text = `{boss.title}  •  {string.upper(boss.origin)}`

		sections[1].title.Text = "STRATEGY"
		sections[1].body.Text = boss.tip
		sections[2].title.Text = string.upper(boss.traitName)
		sections[2].body.Text = boss.trait
		sections[3].title.Text = string.upper(boss.specialName)
		sections[3].body.Text = boss.special
		sections[4].title.Text = string.upper(boss.twistName)
		sections[4].body.Text = boss.twist

		scroll.CanvasPosition = Vector2.zero
		panelScale.Scale = 0.94
		TweenService:Create(panelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	return shade, openPopup, closePopup
end

-- =============================================================================
-- ROSTER & HERO PORTRAIT HELPERS
-- =============================================================================
local roles: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }
local function bonuses(view: View)
	return Emblems.heroBonuses(view.gear, view.emblems, view.heroes, Pets.equippedPassive(view.pets, view.equippedPet))
end
local function roster(view: View)
	local bonus = bonuses(view)
	local ordered: { string } = {}
	local power: { [string]: number } = {}
	for id, h in view.heroes do
		if Heroes[id] then
			power[id] = HeroStats.power(id, h.level, h.grade, bonus[id], h.ascended)
			table.insert(ordered, id)
		end
	end
	local function stronger(a: string, b: string)
		return if power[a] == power[b] then a < b else power[a] > power[b]
	end
	table.sort(ordered, stronger)
	local best = table.move(ordered, 1, math.min(Config.TEAM_SIZE, #ordered), 1, {})
	table.sort(best, function(a, b)
		local x, y = roles[Heroes[a].role], roles[Heroes[b].role]
		return if x == y then stronger(a, b) else x < y
	end)
	return ordered, power, best
end

local function portrait(icon: ImageLabel, data: View, id: string)
	local owned = data.heroes[id]
	local art = HeroArt.of(id, if owned then owned.ascended else nil)
	if art and art.icon.image ~= "" then
		icon.Image = art.icon.image
		icon.ImageRectSize = Vector2.zero
		icon.ImageRectOffset = Vector2.zero
	else
		Kit.showArt(icon, id, true, false)
	end
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
end

-- =============================================================================
-- UPGRADED RARITY-FRAMED HERO PICKER (FL/FR/BL/BR badges + Role/Origin icons)
-- =============================================================================
local function picker(
	root: Frame,
	data: View,
	slot: number,
	team: { string },
	ids: { string },
	powers: { [string]: number },
	choose: (string) -> (),
	best: () -> (),
	action: string?
)
	local header = UI.box(root, "Header", 0.01, 0.012, 0.98, 0.132, C.SteelDeep, C.Inset)
	local slotPill = UI.box(header, "SlotPill", 0.014, 0.16, 0.095, 0.68, C.Gold, C.GoldDeep)
	Theme.text("Code", Slots.SHORT[slot] or "?", C.GoldLight, scale(0.06, 0.08), scale(0.88, 0.84), slotPill, {
		strokeThickness = 1.6,
		zIndex = 8,
	})
	Theme.text(
		"Position",
		`SELECT HERO  •  {Slots.NAMES[slot]}`,
		C.White,
		scale(0.125, 0.14),
		scale(0.56, 0.72),
		header,
		{ align = left, strokeThickness = 1.8, zIndex = 8 }
	)
	button(header, "Best", action or "BEST TEAM", 0.715, 0.12, 0.270, 0.76, P.AutoOn, best)

	local gridBox = UI.box(root, "GridBox", 0.01, 0.162, 0.98, 0.822, C.SteelDeep, C.Inset)
	local grid = UI.list(gridBox, "Roster", 0.01, 0.02, 0.98, 0.96)
	grid.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	grid.ScrollBarImageColor3 = C.Gold

	local gPad = Instance.new("UIPadding")
	gPad.PaddingLeft = UDim.new(0, 4)
	gPad.PaddingRight = UDim.new(0, 6)
	gPad.PaddingTop = UDim.new(0, 4)
	gPad.PaddingBottom = UDim.new(0, 4)
	gPad.Parent = grid

	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.Parent = grid
	local function resize()
		local usableW = math.max(grid.AbsoluteSize.X - 38, 200)
		layout.CellSize =
			UDim2.fromOffset(math.floor(usableW / 4), math.max(82, math.floor(grid.AbsoluteSize.Y * 0.30)))
		grid.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 10)
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
	resize()

	for i, id in ids do
		local hero = Heroes[id]
		local owned = data.heroes[id]
		local position = table.find(team, id)
		local rarityColor = C.Rarity[hero.rarity] or C.Steel
		local card = UI.box(
			grid,
			id,
			0,
			0,
			1,
			1,
			if position then C.GoldLight else rarityColor,
			if position then Color3.fromRGB(22, 46, 78) else C.Track
		)
		card.LayoutOrder = i
		Theme.gradient(
			card,
			if position then Color3.fromRGB(28, 62, 102) else rarityColor:Lerp(C.Track, 0.82),
			C.Track,
			90
		)

		local pFrame = UI.box(card, "Art", 0.035, 0.08, 0.31, 0.84, rarityColor, C.Inset)
		local icon = UI.image(pFrame, "Hero", "", 0.04, 0.04, 0.92, 0.92)
		portrait(icon, data, id)

		if position then
			local posPill = UI.box(card, "PosPill", 0.025, 0.05, 0.16, 0.28, C.GoldLight, C.GoldDeep)
			posPill.ZIndex = 9
			Theme.text("Code", Slots.SHORT[position], C.GoldLight, scale(0.05, 0.06), scale(0.90, 0.88), posPill, {
				strokeThickness = 1.4,
				zIndex = 10,
			})
		end

		Theme.text(
			"HeroName",
			string.upper(HeroStats.displayName(id, if owned then owned.ascended else nil)),
			rarityColor:Lerp(C.White, 0.25),
			scale(0.375, 0.08),
			scale(0.60, 0.34),
			card,
			{ align = left, strokeThickness = 1.5, zIndex = 7 }
		)

		local pwrIc = Theme.icon("PwrIc", Icons.Power, scale(0.375, 0.56), scale(0.095, 0.26), card, true)
		pwrIc.AnchorPoint = Vector2.new(0, 0.5)
		pwrIc.ZIndex = 7
		Theme.text("Power", shortNum(powers[id]), C.GoldLight, scale(0.475, 0.43), scale(0.32, 0.26), card, {
			align = left,
			strokeThickness = 1.3,
			zIndex = 7,
		})
		Theme.text(
			"Level",
			`LV {if owned then owned.level else 1}`,
			C.OffWhite,
			scale(0.375, 0.70),
			scale(0.32, 0.22),
			card,
			{ align = left, strokeThickness = 1.2, zIndex = 7 }
		)

		local roleIc =
			Theme.icon("RoleIc", Icons.Roles[hero.role] or "", scale(0.84, 0.80), scale(0.11, 0.28), card, true)
		roleIc.AnchorPoint = Vector2.new(0.5, 0.5)
		roleIc.ZIndex = 7
		local origIc =
			Theme.icon("OriginIc", Icons.Origins[hero.origin] or "", scale(0.93, 0.80), scale(0.11, 0.28), card, true)
		origIc.AnchorPoint = Vector2.new(0.5, 0.5)
		origIc.ZIndex = 7

		click(card, "Choose", 0, 0, 1, 1, function()
			choose(id)
		end)
	end
end

-- =============================================================================
-- RAID RESULT VIEW (Boss-themed portrait + Outcome + Currency Chips + Shimmering Drop)
-- =============================================================================
local function summary(root: Frame, boss: Boss, result: any, onSpinTarget: (ImageLabel, number) -> ())
	local st = styleOf(boss.id)
	local won = result.won == true

	-- Left Boss Stage Portrait
	local bossRim = Instance.new("Frame")
	bossRim.Name = "BossRim"
	bossRim.BackgroundColor3 = C.White
	bossRim.BorderSizePixel = 0
	bossRim.Position = scale(0.010, 0.020)
	bossRim.Size = scale(0.335, 0.775)
	bossRim.ZIndex = 5
	bossRim.Parent = root
	Theme.corner(bossRim, 5)
	Theme.stroke(bossRim, C.Ink, 2.2)
	Theme.gradient(bossRim, st.light, st.deep, 90)

	local bossBody = Instance.new("Frame")
	bossBody.Name = "Body"
	bossBody.BackgroundColor3 = C.Track
	bossBody.BorderSizePixel = 0
	bossBody.Position = UDim2.fromOffset(4, 4)
	bossBody.Size = UDim2.new(1, -8, 1, -8)
	bossBody.ClipsDescendants = true
	bossBody.ZIndex = 6
	bossBody.Parent = bossRim
	Theme.corner(bossBody, 4)

	local bg = UI.image(bossBody, "Map", Sheets.backgrounds[boss.background].image, 0, 0, 1, 1)
	bg.ScaleType = Enum.ScaleType.Crop
	bg.ImageColor3 = st.tint
	bg.ZIndex = 6

	local fade = Instance.new("Frame")
	fade.Name = "Fade"
	fade.BackgroundColor3 = C.Track
	fade.BorderSizePixel = 0
	fade.Position = scale(0, 0.45)
	fade.Size = scale(1, 0.55)
	fade.ZIndex = 6
	fade.Parent = bossBody
	local fg = Instance.new("UIGradient")
	fg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 0.25),
		NumberSequenceKeypoint.new(0.85, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	fg.Rotation = 90
	fg.Parent = fade

	local vfx = Instance.new("ImageLabel")
	vfx.Name = "Vfx"
	vfx.BackgroundTransparency = 1
	vfx.AnchorPoint = Vector2.new(0.5, 0.5)
	vfx.Position = scale(0.5, 0.46)
	vfx.Size = scale(0.78, 0.60)
	vfx.Image = bossVfxImage(boss.id, st.vfxKey)
	vfx.ImageColor3 = st.light
	vfx.ImageTransparency = 0.55
	vfx.ScaleType = Enum.ScaleType.Fit
	vfx.ResampleMode = Enum.ResamplerMode.Pixelated
	vfx.ZIndex = 6
	vfx.Parent = bossBody
	onSpinTarget(vfx, st.spinSpeed)

	local art = UI.image(bossBody, "Boss", "", 0.04, 0.14, 0.92, 0.64)
	applyStillBoss(art, boss.id)
	art.ZIndex = 7

	Theme.text("BossName", string.upper(boss.name), st.light, scale(0.04, 0.025), scale(0.92, 0.12), bossBody, {
		strokeThickness = 2.2,
		zIndex = 8,
	})
	local diffPill = UI.box(bossBody, "DiffPill", 0.18, 0.84, 0.64, 0.12, st.accent, C.Track)
	diffPill.ZIndex = 8
	Theme.text("Diff", string.upper(result.difficulty), C.GoldLight, scale(0.06, 0.10), scale(0.88, 0.80), diffPill, {
		strokeThickness = 1.6,
		zIndex = 9,
	})

	-- Right Top: Outcome Banner + Telemetry Pills
	local banner = UI.box(root, "OutcomeBanner", 0.365, 0.020, 0.625, 0.160, if won then C.Gold else C.Crimson, C.Inset)
	Theme.gradient(banner, if won then Color3.fromRGB(64, 48, 18) else Color3.fromRGB(64, 18, 26), C.Inset, 90)
	Theme.text(
		"Ending",
		if won then "RAID VICTORY!" else "YOUR TEAM FELL",
		if won then C.GoldLight else C.CrimsonLight,
		scale(0.04, 0.10),
		scale(0.92, 0.80),
		banner,
		{ strokeThickness = 2.4, zIndex = 8 }
	)

	-- Compact Telemetry Strip (Time | Falls | Total Wins)
	local statChips = {
		{ label = `{math.round(result.seconds)}S`, sub = "TIME", color = C.CyanLight },
		{
			label = tostring(result.falls),
			sub = "FALLS",
			color = if result.falls == 0 then C.EmeraldLight else C.AmberLight,
		},
		if not won and result.bossLeft
			then { label = `{result.bossLeft}%`, sub = "BOSS HP", color = C.AmberLight }
			else { label = commas(result.raidsWon), sub = "WINS", color = C.GoldLight },
	}
	for i, chip in statChips do
		local cBox = UI.box(root, `Stat{i}`, 0.365 + (i - 1) * 0.213, 0.198, 0.198, 0.112, C.SteelDeep, C.Track)
		Theme.text("Sub", chip.sub, C.Muted, scale(0.06, 0.10), scale(0.42, 0.80), cBox, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 7,
		})
		Theme.text("Val", chip.label, chip.color, scale(0.46, 0.10), scale(0.48, 0.80), cBox, {
			align = right,
			strokeThickness = 1.6,
			zIndex = 7,
		})
	end

	if won then
		-- 4 Currency Reward Chips
		local curSpecs = {
			{ icon = Icons.Gem, amt = result.gems, color = C.CyanLight },
			{ icon = Icons.Scrolls[result.scroll] or Icons.Scrolls.medium, amt = result.scrolls, color = C.GoldLight },
			{ icon = Icons.Ore, amt = result.ore, color = C.OffWhite },
			{ icon = Icons.Emblem, amt = result.tokens, color = C.PurpleLight },
		}
		for i, cur in curSpecs do
			local cBox = UI.box(root, `Cur{i}`, 0.365 + (i - 1) * 0.160, 0.330, 0.146, 0.132, C.SteelDeep, C.Inset)
			local ic = Theme.icon("Icon", cur.icon, scale(0.08, 0.5), scale(0.36, 0.74), cBox, true)
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.ZIndex = 7
			Theme.text("Amt", `+{commas(cur.amt)}`, cur.color, scale(0.46, 0.12), scale(0.50, 0.76), cBox, {
				align = left,
				strokeThickness = 1.5,
				zIndex = 7,
			})
		end

		-- Shimmering Gear Drop Showcase
		local roll = result.drop or result.pending
		local loot = UI.box(
			root,
			"Loot",
			0.365,
			0.478,
			0.625,
			0.173,
			if roll and Gear[roll.gearId] then (C.Rarity[Gear[roll.gearId].rarity] or C.Gold) else C.SteelDeep,
			C.Inset
		)
		if roll and Gear[roll.gearId] then
			local item = Gear[roll.gearId]
			local rColor = C.Rarity[item.rarity] or C.Steel
			local cardHolder = Instance.new("Frame")
			cardHolder.Name = "CardHolder"
			cardHolder.BackgroundTransparency = 1
			cardHolder.Position = scale(0.022, 0.10)
			cardHolder.Size = scale(0.16, 0.80)
			cardHolder.ZIndex = 7
			cardHolder.Parent = loot
			local asp = Instance.new("UIAspectRatioConstraint")
			asp.AspectRatio = 1
			asp.DominantAxis = Enum.DominantAxis.Height
			asp.Parent = cardHolder
			local rCard = buildRarityCard(cardHolder, 7, 0.08)
			showOnRarityCard(rCard, roll.gearId)

			local grade = Stats.grade(roll.quality)
			Theme.text(
				"Name",
				string.upper(item.name),
				rColor:Lerp(C.White, 0.2),
				scale(0.20, 0.12),
				scale(0.62, 0.42),
				loot,
				{ align = left, strokeThickness = 1.8, zIndex = 8 }
			)
			local gPill = UI.box(loot, "Grade", 0.84, 0.14, 0.14, 0.36, Kit.GRADE_COLORS[grade] or C.Gold, C.Track)
			Theme.text(
				"Val",
				grade,
				Kit.GRADE_COLORS[grade] or C.GoldLight,
				scale(0.06, 0.06),
				scale(0.88, 0.88),
				gPill,
				{
					strokeThickness = 1.6,
					zIndex = 9,
				}
			)
			local status = if result.pending
				then "HELD • FREE A SLOT TO RECEIVE IT"
				elseif
					result.soldGems > 0
				then `{if result.autoSold then "AUTO-SOLD" else "BAG FULL • SOLD"}  +{result.soldGems} GEMS`
				else "ADDED TO BAG"
			Theme.text("Delivery", status, C.OffWhite, scale(0.20, 0.58), scale(0.76, 0.30), loot, {
				align = left,
				strokeThickness = 1.3,
				zIndex = 8,
			})
		else
			Theme.text(
				"NoDrop",
				if roll then "GEAR HELD FOR DELIVERY" else "NO GEAR DROP THIS RUN",
				C.Muted,
				scale(0.05, 0.25),
				scale(0.90, 0.50),
				loot,
				{
					strokeThickness = 1.4,
					zIndex = 8,
				}
			)
		end
	else
		local tipBox = UI.box(root, "TipBox", 0.365, 0.335, 0.625, 0.315, C.GoldDeep, C.Inset)
		Theme.text("TipHead", "BATTLE TIP", C.GoldLight, scale(0.04, 0.08), scale(0.92, 0.20), tipBox, {
			align = left,
			strokeThickness = 1.6,
			zIndex = 8,
		})
		local tip = Instance.new("TextLabel")
		tip.Name = "Tip"
		tip.BackgroundTransparency = 1
		tip.Position = scale(0.04, 0.30)
		tip.Size = scale(0.92, 0.64)
		tip.Font = Enum.Font.Arcade
		local instructions: { [string]: string } = {
			RaidDeceptiveGod = "Hit both fakes with one area ultimate.",
			RaidMadRobot = "Protect his target. Burst when he overheats.",
			RaidGauntletTitan = "Shield the squad as the ring forms.",
			RaidDrDemise = "Stagger ultimates so the pillars never stack.",
		}
		tip.Text = instructions[boss.id] or boss.tip
		tip.TextColor3 = C.OffWhite
		tip.TextWrapped = true
		tip.TextXAlignment = left
		tip.TextYAlignment = Enum.TextYAlignment.Top
		tip.TextScaled = true
		tip.ZIndex = 8
		tip.Parent = tipBox
		Theme.stroke(tip, C.Ink, 1.3)
	end
end

-- =============================================================================
-- MAIN RAIDS MODAL
-- =============================================================================
function Menu.create(layer: Frame, callbacks: Callbacks): Menu
	local modal =
		Theme.modal({ name = "Raids", title = "RAIDS", parent = layer, size = scale(0.926, 0.87), showBack = true })
	local root = UI.box(modal.content, "Page", 0, 0, 1, 1)
	root.BackgroundTransparency = 1

	local itemShade, openItemPopup, closeItemPopup = buildItemPopup(modal.content)
	local intelShade, openIntelPopup, closeIntelPopup = buildIntelPopup(modal.content)

	local view: View? = nil
	local team: { string } = {}
	local boss = Defs.BOSSES[1]
	local tier = 1
	local page = "Hub"
	local party: Panel.Party? = nil
	local parties: { Panel.Party }? = nil
	local invitation: Frame? = nil
	local function dismiss()
		if invitation then
			invitation:Destroy()
			invitation = nil
		end
	end
	local slot = 1
	local result: any = nil
	local pending = false
	local auto = false
	local bagAfterLeave = false
	local notice = ""
	local countdown: TextLabel? = nil
	local confirmLeave: (() -> ())? = nil
	local deadline = 0
	local render: () -> ()
	local updatePower: ((View) -> ())? = nil
	local spinners: { { img: ImageLabel, speed: number } } = {}

	local function registerSpinner(img: ImageLabel, speed: number)
		table.insert(spinners, { img = img, speed = speed })
	end

	local spinConn: RBXScriptConnection? = nil
	spinConn = RunService.RenderStepped:Connect(function(dt: number)
		if root.Parent == nil then
			if spinConn then
				spinConn:Disconnect()
				spinConn = nil
			end
			return
		end
		if not modal.shade.Visible then
			return
		end
		for _, sp in spinners do
			if sp.img.Parent then
				sp.img.Rotation = (sp.img.Rotation + sp.speed * dt) % 360
			end
		end
	end)

	local function hide()
		if confirmLeave then
			confirmLeave()
			confirmLeave = nil
		end
		modal.shade.Visible = false
		closeItemPopup()
		closeIntelPopup()
		updatePower = nil
		table.clear(spinners)
		root:ClearAllChildren()
		countdown = nil
		deadline = 0
		pending = false
		result = nil
	end

	local function send(verb: string, a: any?, b: any?)
		notice = ""
		if verb == "Configure" then
			page = "Party"
		end
		callbacks.party(verb, a, b)
	end

	local function navigate(nextPage: string, index: number?)
		if nextPage == "Auto" and party then
			callbacks.auto(not party.autoRaid)
			return
		end
		if nextPage == "Resume" then
			hide()
			return
		end
		if index then
			slot = index
		end
		page = nextPage
		notice = ""
		render()
	end

	local function requestLeave(manage: boolean?)
		if not party or confirmLeave then
			return
		end
		local function stay()
			confirmLeave = nil
		end
		local closeDialog, dialog = ResultKit.dialog(
			layer,
			"LEAVE PARTY?",
			"Your awarded loot stays yours. Leaving stops the group's repeat.",
			{},
			{
				{ label = "STAY", palette = P.SpeedNormal, go = stay },
				{
					label = "LEAVE PARTY",
					palette = P.Leave,
					go = function()
						bagAfterLeave = manage == true
						stay()
						send("Leave")
					end,
				},
			},
			stay
		)
		confirmLeave = closeDialog
		if deadline > 0 then
			task.spawn(function()
				while confirmLeave == closeDialog and deadline > 0 do
					dialog.titleLabel.Text = "LEAVE PARTY?  •  "
						.. math.max(0, math.ceil(deadline - os.clock()))
						.. "S"
					task.wait(0.1)
				end
			end)
		end
	end
	local function leave()
		if not modal.shade.Visible then
			return
		end
		if pending then
			return
		end
		if party then
			if party.phase == "Fighting" and not result then
				hide()
			else
				requestLeave()
			end
			return
		end
		local finished = result ~= nil
		hide()
		if finished then
			callbacks.leave()
		end
	end

	local function showHubPage()
		page = "Hub"
		notice = ""
		render()
	end

	local function showBossPage()
		page = "Boss"
		notice = ""
		render()
	end

	local function back()
		if pending then
			return
		end
		if itemShade.Visible then
			Sound.play("ui_click")
			closeItemPopup()
			return
		end
		if intelShade.Visible then
			Sound.play("ui_click")
			closeIntelPopup()
			return
		end
		if party then
			if result then
				if party.leader == me then
					send("Lobby")
				else
					requestLeave()
				end
			elseif page ~= "Party" then
				navigate("Party")
			else
				leave()
			end
		elseif result then
			callbacks.leave()
			result = nil
			deadline = 0
			showBossPage()
		elseif page == "Picker" then
			showBossPage()
		elseif page == "Browse" or page == "Boss" then
			showHubPage()
		else
			hide()
			callbacks.back()
		end
	end

	local function fight()
		if pending or not view or deadline > 0 then
			return
		end
		local ok, why = Rules.open(view.raids, boss.id, tier)
		local ids, reason = Rules.squad(view.heroes, team)
		if not ok or not ids then
			notice = if ok then reason else why
			render()
			return
		end
		pending = true
		notice = "STARTING..."
		render()
		callbacks.fight(boss.id, Config.DIFFICULTIES[tier], ids)
	end

	local function toggle()
		if pending then
			return
		end
		callbacks.auto(not auto)
	end

	local function autoButton(x: number, y: number, w: number, h: number)
		button(
			root,
			"AutoRaid",
			if auto then "AUTO: ON" else "AUTO: OFF",
			x,
			y,
			w,
			h,
			if auto then P.AutoOn else P.AutoOff,
			toggle
		)
	end

	-- =========================================================================
	-- SCREEN 1: 4-BOSS COMIC POSTER GAUNTLET HUB
	-- =========================================================================
	local function renderHub(data: View)
		local cardW = 0.236
		local gap = 0.014
		local startX = (1 - (cardW * 4 + gap * 3)) * 0.5

		for i, b in Defs.BOSSES do
			local st = styleOf(b.id)
			local unlocked = Rules.open(data.raids, b.id, 1)
			local highest = data.raids.highest[b.id] or 0
			local x = startX + (i - 1) * (cardW + gap)

			local poster = Instance.new("TextButton")
			poster.Name = b.id
			poster.Text = ""
			poster.AutoButtonColor = false
			poster.AnchorPoint = Vector2.new(0.5, 0.5)
			poster.Position = scale(x + cardW * 0.5, 0.432)
			poster.Size = scale(cardW, 0.836)
			poster.BackgroundColor3 = C.Track
			poster.BorderSizePixel = 0
			poster.ClipsDescendants = true
			poster.ZIndex = 5
			poster.Parent = root
			Theme.corner(poster, 5)
			local stroke = Theme.stroke(poster, if unlocked then st.accent else C.SteelDeep, 2.2)

			local hoverScale = Instance.new("UIScale")
			hoverScale.Scale = 1
			hoverScale.Parent = poster
			poster.MouseEnter:Connect(function()
				TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.028 }):Play()
				stroke.Color = C.GoldLight
				Sound.play("ui_hover")
			end)
			poster.MouseLeave:Connect(function()
				TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
				stroke.Color = if unlocked then st.accent else C.SteelDeep
			end)

			-- Full-bleed custom Raid Arena Map
			local bg = UI.image(poster, "Map", Sheets.backgrounds[b.background].image, 0, 0, 1, 1)
			bg.ScaleType = Enum.ScaleType.Crop
			bg.ImageColor3 = if unlocked then st.tint else Color3.fromRGB(92, 96, 118)
			bg.ZIndex = 5

			-- Spinning signature pixel VFX halo behind the boss bust
			local vfx = Instance.new("ImageLabel")
			vfx.Name = "Vfx"
			vfx.BackgroundTransparency = 1
			vfx.AnchorPoint = Vector2.new(0.5, 0.5)
			vfx.Position = scale(0.5, 0.37)
			vfx.Size = scale(0.88, 0.48)
			vfx.Image = bossVfxImage(b.id, st.vfxKey)
			vfx.ImageColor3 = st.light
			vfx.ImageTransparency = if unlocked then 0.52 else 0.80
			vfx.ScaleType = Enum.ScaleType.Fit
			vfx.ResampleMode = Enum.ResamplerMode.Pixelated
			vfx.ZIndex = 6
			vfx.Parent = poster
			if unlocked then
				registerSpinner(vfx, st.spinSpeed)
			end

			-- Clipped upper portrait stage so all 4 bosses render as uniform head-size profile busts
			-- with zero flat chest cutoff (lower torso dissolves smoothly into the bottom vignette!)
			local portraitStage = Instance.new("Frame")
			portraitStage.Name = "PortraitStage"
			portraitStage.BackgroundTransparency = 1
			portraitStage.Size = scale(1, 0.67)
			portraitStage.ClipsDescendants = true
			portraitStage.ZIndex = 7
			portraitStage.Parent = poster

			local profile = Instance.new("ImageLabel")
			profile.Name = "Boss"
			profile.BackgroundTransparency = 1
			profile.AnchorPoint = Vector2.new(0.5, 0.5)
			profile.Position = scale(st.bustX, st.bustY)
			profile.Size = scale(st.bustW, st.bustH)
			applyStillBoss(profile, b.id)
			profile.ImageColor3 = if unlocked then C.White else Color3.fromRGB(110, 114, 134)
			profile.ZIndex = 7
			profile.Parent = portraitStage

			-- Smooth bottom vignette OVER the lower torso edge blending seamlessly into the title plate
			local fade = Instance.new("Frame")
			fade.Name = "Fade"
			fade.BackgroundColor3 = C.Track
			fade.BorderSizePixel = 0
			fade.Position = scale(0, 0.48)
			fade.Size = scale(1, 0.52)
			fade.ZIndex = 8
			fade.Parent = poster
			local fg = Instance.new("UIGradient")
			fg.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.24, 0.45),
				NumberSequenceKeypoint.new(0.38, 0),
				NumberSequenceKeypoint.new(1, 0),
			})
			fg.Rotation = 90
			fg.Parent = fade

			-- Top-left Roman Numeral Raid Badge (I, II, III, IV)
			local numPill = UI.box(poster, "Rung", 0.045, 0.026, 0.38, 0.072, st.accent, C.Ink)
			numPill.BackgroundTransparency = 0.16
			numPill.ZIndex = 9
			Theme.text("Text", `RAID {st.roman}`, st.light, scale(0.06, 0.10), scale(0.88, 0.80), numPill, {
				strokeThickness = 1.4,
				zIndex = 10,
			})

			-- Bottom Identity Block: Boss Name + Epithet + Power Tag + 3 Fitting-Color Difficulty Pips
			Theme.text("Name", string.upper(b.name), st.light, scale(0.04, 0.680), scale(0.92, 0.085), poster, {
				strokeThickness = 2.0,
				zIndex = 9,
			})
			Theme.text("Title", b.title, C.OffWhite, scale(0.04, 0.764), scale(0.92, 0.045), poster, {
				strokeThickness = 1.2,
				zIndex = 9,
			})

			-- Recommended Power Pill
			local recPwr = Config.POWERS[b.id][1]
			local pwrRow = Instance.new("Frame")
			pwrRow.Name = "RecPower"
			pwrRow.BackgroundTransparency = 1
			pwrRow.Position = scale(0.08, 0.818)
			pwrRow.Size = scale(0.84, 0.056)
			pwrRow.ZIndex = 9
			pwrRow.Parent = poster
			local pIc = Theme.icon("Ic", Icons.Power, scale(0.18, 0.5), scale(0.14, 0.86), pwrRow, true)
			pIc.AnchorPoint = Vector2.new(0, 0.5)
			pIc.ZIndex = 9
			Theme.text("Val", `{shortNum(recPwr)}+`, C.GoldLight, scale(0.35, 0.06), scale(0.55, 0.88), pwrRow, {
				align = left,
				strokeThickness = 1.3,
				zIndex = 9,
			})

			-- 3 Difficulty Mastery Pips (N = Emerald, H = Amber-Orange, NM = Crimson)
			local pipW = 0.275
			local pipGap = 0.032
			local pipStart = (1 - (pipW * 3 + pipGap * 2)) * 0.5
			for t = 1, 3 do
				local tOpen = Rules.open(data.raids, b.id, t)
				local cleared = highest >= t
				local tc = TIER_PIP_COLORS[t]
				local pipBorder = if cleared
					then tc.border
					elseif tOpen then tc.border:Lerp(C.Ink, 0.25)
					else C.SteelDeep
				local pipFill = if cleared then tc.fill elseif tOpen then tc.fill:Lerp(C.Inset, 0.45) else C.Inset
				local pipText = if cleared then tc.text elseif tOpen then C.White else C.Muted
				local pip = UI.box(
					poster,
					`Tier{t}`,
					pipStart + (t - 1) * (pipW + pipGap),
					0.892,
					pipW,
					0.076,
					pipBorder,
					pipFill
				)
				pip.ZIndex = 9
				Theme.text("Lbl", TIER_SHORT[t], pipText, scale(0.06, 0.08), scale(0.88, 0.84), pip, {
					strokeThickness = 1.3,
					zIndex = 10,
				})
			end

			-- Moody Lock Overlay for bosses not yet reached
			if not unlocked then
				local lockShade = Instance.new("Frame")
				lockShade.Name = "LockShade"
				lockShade.BackgroundColor3 = C.Ink
				lockShade.BackgroundTransparency = 0.45
				lockShade.BorderSizePixel = 0
				lockShade.Size = scale(1, 0.67)
				lockShade.ZIndex = 9
				lockShade.Parent = poster

				local lockIc = Theme.icon("Lock", Icons.Lock, scale(0.5, 0.42), scale(0.28, 0.24), lockShade, true)
				lockIc.AnchorPoint = Vector2.new(0.5, 0.5)
				lockIc.ZIndex = 10

				local prevBoss = Defs.BOSSES[i - 1]
				local reqPill = UI.box(lockShade, "Req", 0.08, 0.58, 0.84, 0.14, C.Steel, C.Ink)
				reqPill.ZIndex = 10
				Theme.text(
					"Text",
					if prevBoss then `CLEAR RAID {styleOf(prevBoss.id).roman}` else "LOCKED",
					C.GoldLight,
					scale(0.06, 0.10),
					scale(0.88, 0.80),
					reqPill,
					{ strokeThickness = 1.3, zIndex = 11 }
				)
			end

			poster.Activated:Connect(function()
				if pending then
					return
				end
				Sound.play("ui_click")
				boss = b
				-- Select highest unlocked difficulty by default for convenience
				local bestTier = 1
				for t = #Config.DIFFICULTIES, 1, -1 do
					if Rules.open(data.raids, b.id, t) then
						bestTier = t
						break
					end
				end
				tier = bestTier
				showBossPage()
			end)
		end

		-- Sleek Bottom Utility Bar: RAIDS WON | YOUR POWER | FIND PARTY
		local bar = UI.box(root, "HubBar", 0.008, 0.872, 0.984, 0.114, C.SteelDeep, C.Inset)

		local trophy =
			Theme.icon("Trophy", Icons.MoreMenu.Leaderboard, scale(0.016, 0.5), scale(0.045, 0.68), bar, true)
		trophy.AnchorPoint = Vector2.new(0, 0.5)
		trophy.ZIndex = 7
		Theme.text(
			"Wins",
			`RAIDS WON: {commas(data.raids.won)}`,
			C.GoldLight,
			scale(0.064, 0.16),
			scale(0.26, 0.68),
			bar,
			{
				align = left,
				strokeThickness = 1.6,
				zIndex = 7,
			}
		)

		local pwrIc = Theme.icon("PwrIc", Icons.Power, scale(0.35, 0.5), scale(0.042, 0.64), bar, true)
		pwrIc.AnchorPoint = Vector2.new(0, 0.5)
		pwrIc.ZIndex = 7
		local hubPower = Theme.text("HubPower", "", C.CyanLight, scale(0.396, 0.16), scale(0.28, 0.68), bar, {
			align = left,
			strokeThickness = 1.6,
			zIndex = 7,
		})
		local function syncHubPower(current: View)
			local pwr = HeroStats.teamPower(team, current.heroes, bonuses(current))
			hubPower.Text = `SQUAD: {shortNum(pwr)}`
		end
		syncHubPower(data)
		updatePower = syncHubPower

		button(bar, "FindParty", "FIND PARTY", 0.745, 0.12, 0.242, 0.76, COOP_PALETTE, function()
			if pending then
				return
			end
			parties = nil
			navigate("Browse")
			send("List")
		end)
	end

	-- =========================================================================
	-- SCREEN 2: BOSS WAR ROOM (Full Showcase + 5 Shimmering Drops + BR/BL/FR/FL Squad)
	-- =========================================================================
	local function renderBossRoom(data: View)
		local st = styleOf(boss.id)
		local rungIdx = Defs.rung[boss.id] or 1

		-- LEFT STAGE (0.008 .. 0.444): Full-height Boss Arena Showcase
		local arena = UI.box(root, "Arena", 0.008, 0.015, 0.436, 0.970, st.accent, C.Track)
		arena.ClipsDescendants = true
		local arenaStroke = arena:FindFirstChildOfClass("UIStroke") :: UIStroke
		arenaStroke.Thickness = 2.4

		local bg = UI.image(arena, "Map", Sheets.backgrounds[boss.background].image, 0, 0, 1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = st.tint
		bg.ZIndex = 5

		local fade = Instance.new("Frame")
		fade.Name = "Fade"
		fade.BackgroundColor3 = C.Track
		fade.BorderSizePixel = 0
		fade.Position = scale(0, 0.52)
		fade.Size = scale(1, 0.48)
		fade.ZIndex = 6
		fade.Parent = arena
		local fg = Instance.new("UIGradient")
		fg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, 0.22),
			NumberSequenceKeypoint.new(0.84, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
		fg.Rotation = 90
		fg.Parent = fade

		local vfx = Instance.new("ImageLabel")
		vfx.Name = "Vfx"
		vfx.BackgroundTransparency = 1
		vfx.AnchorPoint = Vector2.new(0.5, 0.5)
		vfx.Position = scale(0.5, 0.48)
		vfx.Size = scale(0.76, 0.54)
		vfx.Image = bossVfxImage(boss.id, st.vfxKey)
		vfx.ImageColor3 = st.light
		vfx.ImageTransparency = 0.50
		vfx.ScaleType = Enum.ScaleType.Fit
		vfx.ResampleMode = Enum.ResamplerMode.Pixelated
		vfx.ZIndex = 6
		vfx.Parent = arena
		registerSpinner(vfx, st.spinSpeed)

		local pose = UI.image(arena, "Boss", "", 0.5, 0.50, 0.78, 0.58)
		pose.AnchorPoint = Vector2.new(0.5, 0.5)
		applyStillBoss(pose, boss.id)
		pose.ZIndex = 7

		-- Top Centered Boss Identity
		Theme.text("Name", string.upper(boss.name), st.light, scale(0.03, 0.020), scale(0.94, 0.095), arena, {
			strokeThickness = 2.4,
			zIndex = 9,
		})
		Theme.text("Title", boss.title, C.OffWhite, scale(0.03, 0.112), scale(0.94, 0.044), arena, {
			strokeThickness = 1.4,
			zIndex = 9,
		})

		-- Subtle Top-Left Level + Origin Badge below subtitle
		local lvPill = UI.box(arena, "LevelPill", 0.03, 0.168, 0.30, 0.064, st.accent, C.Ink)
		lvPill.BackgroundTransparency = 0.20
		lvPill.ZIndex = 9
		local origIc =
			Theme.icon("Origin", Icons.Origins[boss.origin] or "", scale(0.08, 0.5), scale(0.24, 0.78), lvPill, true)
		origIc.AnchorPoint = Vector2.new(0, 0.5)
		origIc.ZIndex = 10
		Theme.text(
			"Lv",
			`LV {Config.LEVELS[boss.id][tier]}`,
			C.GoldLight,
			scale(0.36, 0.10),
			scale(0.58, 0.80),
			lvPill,
			{
				align = left,
				strokeThickness = 1.4,
				zIndex = 10,
			}
		)

		-- Bottom Dock inside Arena: [? INTEL] on left | [< RAID I >] boss cycle on right
		button(arena, "IntelBtn", "?  INTEL", 0.03, 0.878, 0.34, 0.096, P.SpeedNormal, function()
			openIntelPopup(boss)
		end)

		local function stepBoss(delta: number)
			if pending then
				return
			end
			local nextIdx = (rungIdx - 1 + delta) % #Defs.BOSSES + 1
			boss = Defs.BOSSES[nextIdx]
			local bestT = 1
			for t = #Config.DIFFICULTIES, 1, -1 do
				if Rules.open(data.raids, boss.id, t) then
					bestT = t
					break
				end
			end
			tier = bestT
			showBossPage()
		end
		button(arena, "PrevBoss", "<", 0.46, 0.878, 0.115, 0.096, P.AutoOff, function()
			stepBoss(-1)
		end)
		local rungBox = UI.box(arena, "RungPill", 0.588, 0.878, 0.254, 0.096, st.accent, C.Ink)
		rungBox.BackgroundTransparency = 0.16
		rungBox.ZIndex = 9
		Theme.text("Text", `RAID {st.roman}`, st.light, scale(0.06, 0.12), scale(0.88, 0.76), rungBox, {
			strokeThickness = 1.4,
			zIndex = 10,
		})
		button(arena, "NextBoss", ">", 0.855, 0.878, 0.115, 0.096, P.AutoOff, function()
			stepBoss(1)
		end)

		-- =====================================================================
		-- RIGHT COMMAND CONSOLE (0.458 .. 0.992)
		-- =====================================================================
		local rx, rw = 0.458, 0.534

		-- Row 1: 3 Tactile Difficulty Tabs (NORMAL | HARD | NIGHTMARE)
		local tabGap = 0.014
		local tabW = (rw - tabGap * 2) / 3
		for t, diffName in Config.DIFFICULTIES do
			local tOpen = Rules.open(data.raids, boss.id, t)
			local isSel = tier == t
			local pal = if isSel then TIER_PALETTES[t] elseif tOpen then TAB_INACTIVE else P.AutoOff
			local tabBtn = button(
				root,
				`TierTab{t}`,
				string.upper(diffName),
				rx + (t - 1) * (tabW + tabGap),
				0.015,
				tabW,
				0.104,
				pal,
				function()
					if pending then
						return
					end
					tier = t
					showBossPage()
				end
			)
			if not tOpen then
				local lock = Theme.icon("Lock", Icons.Lock, scale(0.08, 0.5), scale(0.18, 0.56), tabBtn.root, true)
				lock.AnchorPoint = Vector2.new(0, 0.5)
				lock.ZIndex = 12
			end
		end

		-- Row 2: Icon-Driven Power Matchup + 4 Clear Currency Reward Chips
		local telemetry = UI.box(root, "Telemetry", rx, 0.134, rw, 0.118, C.SteelDeep, C.Inset)

		local target = Config.POWERS[boss.id][tier]
		local pwrBox = UI.box(telemetry, "PowerMatch", 0.014, 0.14, 0.345, 0.72, C.SteelDeep, C.Track)
		local pwrStroke = pwrBox:FindFirstChildOfClass("UIStroke") :: UIStroke
		local pwrIcon = Theme.icon("Ic", Icons.Power, scale(0.05, 0.5), scale(0.18, 0.72), pwrBox, true)
		pwrIcon.AnchorPoint = Vector2.new(0, 0.5)
		pwrIcon.ZIndex = 8
		local pwrText = Theme.text("Val", "", C.White, scale(0.24, 0.10), scale(0.72, 0.80), pwrBox, {
			align = left,
			strokeThickness = 1.4,
			zIndex = 8,
		})

		local function refreshPower(current: View)
			local myPwr = HeroStats.teamPower(team, current.heroes, bonuses(current))
			local ready = myPwr >= target
			pwrText.Text = `{shortNum(myPwr)} / {shortNum(target)}`
			pwrText.TextColor3 = if ready then C.EmeraldLight else C.GoldLight
			pwrStroke.Color = if ready then C.Emerald else C.GoldDeep
		end
		refreshPower(data)
		updatePower = refreshPower

		-- The gems with VIP and 2x GEMS counted, as a win pays them (RaidsProgress).
		local pay = Rules.pay(boss, tier)
		local curSpecs = {
			{ icon = Icons.Gem, val = shortNum(Passes.gems(data, pay.gems)), color = C.CyanLight },
			{
				icon = Icons.Scrolls[pay.scroll] or Icons.Scrolls.medium,
				val = tostring(pay.scrolls),
				color = C.GoldLight,
			},
			{ icon = Icons.Ore, val = tostring(pay.ore), color = C.OffWhite },
			{ icon = Icons.Emblem, val = tostring(pay.tokens), color = C.PurpleLight },
		}
		local curAreaX = 0.372
		local curGap = 0.012
		local curW = (0.614 - curGap * 3) / 4
		for i, cur in curSpecs do
			local chip = UI.box(
				telemetry,
				`Cur{i}`,
				curAreaX + (i - 1) * (curW + curGap),
				0.14,
				curW,
				0.72,
				C.SteelDeep,
				C.Track
			)
			local ic = Theme.icon("Ic", cur.icon, scale(0.07, 0.5), scale(0.38, 0.72), chip, true)
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.ZIndex = 8
			Theme.text("Val", cur.val, cur.color, scale(0.46, 0.10), scale(0.50, 0.80), chip, {
				align = left,
				strokeThickness = 1.3,
				zIndex = 8,
			})
		end

		-- Row 3: 5 Clickable Shimmering Boss Gear Drops
		local dropsBox = UI.box(root, "DropsBox", rx, 0.268, rw, 0.278, C.SteelDeep, C.Inset)
		Theme.gradient(dropsBox, C.PlateBottom, C.Inset, 90)
		Theme.text("DropHead", "BOSS DROPS", C.GoldLight, scale(0.022, 0.05), scale(0.42, 0.16), dropsBox, {
			align = left,
			strokeThickness = 1.5,
			zIndex = 7,
		})
		Theme.text("DropHint", "TAP GEAR FOR INFO", C.Muted, scale(0.48, 0.06), scale(0.498, 0.14), dropsBox, {
			align = right,
			strokeThickness = 1.1,
			zIndex = 7,
		})

		local chances = Rules.dropChances(boss, tier)
		local orderedDrops = sortedDrops(boss)
		local itemCount = #orderedDrops
		local dGap = 0.018
		local dW = (0.956 - dGap * (itemCount - 1)) / itemCount
		for i, item in orderedDrops do
			local id = item.id
			local def = Gear[id]
			local rColor = if def then (C.Rarity[def.rarity] or C.OffWhite) else C.OffWhite
			local odds = Passes.dropChance(data, chances[id] or 0)
			local cx = 0.022 + (i - 1) * (dW + dGap) + dW * 0.5

			local btn = Instance.new("TextButton")
			btn.Name = `Drop{i}`
			btn.Text = ""
			btn.AutoButtonColor = false
			btn.AnchorPoint = Vector2.new(0.5, 0.5)
			btn.Position = scale(cx, 0.59)
			btn.Size = scale(dW, 0.72)
			btn.BorderSizePixel = 0
			btn.ZIndex = 7
			btn.Parent = dropsBox
			Theme.corner(btn, 4)

			local rCard = buildRarityCard(btn, 7, 0.08, 0.24)
			showOnRarityCard(rCard, id)

			local strip = Instance.new("Frame")
			strip.Name = "OddsStrip"
			strip.BackgroundColor3 = C.Ink
			strip.BackgroundTransparency = 0.20
			strip.BorderSizePixel = 0
			strip.Position = scale(0, 0.76)
			strip.Size = scale(1, 0.24)
			strip.ZIndex = 10
			strip.Parent = rCard.plate
			Theme.text("Odds", percent(odds), rColor:Lerp(C.White, 0.30), scale(0.04, 0.06), scale(0.92, 0.88), strip, {
				strokeThickness = 1.3,
				zIndex = 11,
			})

			local hScale = Instance.new("UIScale")
			hScale.Scale = 1
			hScale.Parent = btn
			btn.MouseEnter:Connect(function()
				TweenService:Create(hScale, TweenInfo.new(0.10, Enum.EasingStyle.Quad), { Scale = 1.07 }):Play()
				Sound.play("ui_hover")
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(hScale, TweenInfo.new(0.10, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
			end)
			btn.Activated:Connect(function()
				Sound.play("ui_click")
				openItemPopup(boss, tier, id, odds)
			end)
		end

		-- Row 4: Expanded Rarity-Framed Squad Formation Bar (FL | FR | BL | BR — fills down to action dock!)
		local squadBox = UI.box(root, "SquadBox", rx, 0.562, rw, 0.278, C.SteelDeep, C.Inset)
		Theme.text("SquadHead", "RAID SQUAD", C.CyanLight, scale(0.022, 0.05), scale(0.55, 0.16), squadBox, {
			align = left,
			strokeThickness = 1.5,
			zIndex = 7,
		})
		Theme.text("SquadHint", "TAP TO SWAP", C.Muted, scale(0.58, 0.06), scale(0.398, 0.14), squadBox, {
			align = right,
			strokeThickness = 1.1,
			zIndex = 7,
		})

		local sGap = 0.018
		local sW = (0.956 - sGap * (Config.TEAM_SIZE - 1)) / Config.TEAM_SIZE
		for i = 1, Config.TEAM_SIZE do
			local id = team[i]
			local hero = if id then Heroes[id] else nil
			local owned = if id then data.heroes[id] else nil
			local rColor = if hero then (C.Rarity[hero.rarity] or C.Steel) else C.SteelDeep
			local card = UI.box(squadBox, `Slot{i}`, 0.022 + (i - 1) * (sW + sGap), 0.24, sW, 0.70, rColor, C.Track)
			Theme.gradient(card, rColor:Lerp(C.Track, 0.78), C.Track, 90)

			-- FL / FR / BL / BR position badge (top-left)
			local posPill = UI.box(card, "Pos", 0.04, 0.05, 0.30, 0.22, C.GoldDeep, C.Ink)
			posPill.BackgroundTransparency = 0.15
			posPill.ZIndex = 9
			Theme.text("Code", Slots.SHORT[i], C.GoldLight, scale(0.05, 0.06), scale(0.90, 0.88), posPill, {
				strokeThickness = 1.2,
				zIndex = 10,
			})

			if id and hero then
				local pImg = UI.image(card, "Portrait", "", 0.06, 0.06, 0.88, 0.72)
				portrait(pImg, data, id)
				pImg.ZIndex = 7
				local origIcon = Theme.icon(
					"Origin",
					Icons.Origins[hero.origin] or "",
					scale(0.94, 0.16),
					scale(0.24, 0.22),
					card,
					true
				)
				origIcon.AnchorPoint = Vector2.new(1, 0.5)
				origIcon.ZIndex = 9
				Theme.text(
					"Lv",
					`LV {if owned then owned.level else 1}`,
					C.White,
					scale(0.06, 0.78),
					scale(0.88, 0.19),
					card,
					{ strokeThickness = 1.3, zIndex = 9 }
				)
			else
				Theme.text("Empty", "+", C.GoldLight, scale(0.1, 0.22), scale(0.8, 0.62), card, {
					strokeThickness = 1.8,
					zIndex = 8,
				})
			end

			click(card, "Pick", 0, 0, 1, 1, function()
				if pending or #team < Config.TEAM_SIZE then
					return
				end
				slot = i
				page = "Picker"
				render()
			end)
		end

		-- Row 5: Action Dock (show floating toast only when notice is active)
		local open, reason = Rules.open(data.raids, boss.id, tier)
		if notice ~= "" then
			local toast = Theme.text("NoticeToast", notice, C.GoldLight, scale(0.14, 0.44), scale(0.72, 0.12), root, {
				strokeThickness = 2,
				zIndex = 28,
			})
			toast.BackgroundColor3 = C.Ink
			toast.BackgroundTransparency = 0.08
			Theme.corner(toast, 4)
			Theme.stroke(toast, C.Crimson, 2)
		end

		local btnY, btnH = 0.854, 0.130
		local bGap = 0.011
		local wCreate = 0.122
		local wFind = 0.100
		local wAuto = 0.144
		local wSolo = rw - (wCreate + wFind + wAuto + bGap * 3)

		button(
			root,
			"CreateParty",
			"PARTY",
			rx,
			btnY,
			wCreate,
			btnH,
			if open then COOP_PALETTE else P.AutoOff,
			function()
				if pending then
					return
				end
				if not open then
					notice = reason
					render()
					return
				end
				send("Create", boss.id, Config.DIFFICULTIES[tier])
			end
		)
		button(root, "FindParty", "FIND", rx + wCreate + bGap, btnY, wFind, btnH, P.SpeedNormal, function()
			if pending then
				return
			end
			parties = nil
			navigate("Browse")
			send("List")
		end)
		autoButton(rx + wCreate + wFind + bGap * 2, btnY, wAuto, btnH)
		button(
			root,
			"PlaySolo",
			if not open then "LOCKED" elseif pending then "STARTING..." else "PLAY SOLO",
			rx + wCreate + wFind + wAuto + bGap * 3,
			btnY,
			wSolo,
			btnH,
			if open and #team == Config.TEAM_SIZE then FIGHT_PALETTE else P.AutoOff,
			fight
		)
	end

	local function partyPage(p: Panel.Party, data: View)
		if page == "Invite" and p.leader == me then
			modal.titleLabel.Text = "INVITE PLAYERS"
			Panel.inviteList(root, p, send, notice)
		elseif page == "Configure" and p.leader == me then
			modal.titleLabel.Text = "CHOOSE RAID"
			Panel.configure(root, p, data, send)
		elseif page == "PartyPicker" then
			modal.titleLabel.Text = "PLACE YOUR HERO"
			local used = { "", "", "", "" }
			local spot = Panel.spot(p, slot)
			for _, s in p.slots do
				if s.ownerId == me then
					used[s.slot] = s.heroId
				end
			end
			local ids, powers = roster(data)
			local available = {}
			for _, id in ids do
				if not table.find(used, id) then
					table.insert(available, id)
				end
			end
			picker(root, data, slot, used, available, powers, function(id)
				page = "Party"
				send("Place", slot, id)
			end, function()
				if spot then
					page = "Party"
					send("Remove", slot)
				else
					navigate("Party")
				end
			end, if spot then "REMOVE" else "CANCEL")
		elseif page == "Confirm" then
			modal.titleLabel.Text = "LEAVE PARTY?"
			local warnBox = UI.box(root, "WarnBox", 0.08, 0.14, 0.84, 0.42, C.Crimson, C.Inset)
			Theme.text(
				"Warning",
				"YOU WILL LOSE THIS RAID'S REWARDS",
				C.GoldLight,
				scale(0.04, 0.18),
				scale(0.92, 0.34),
				warnBox,
				{
					strokeThickness = 2.0,
					zIndex = 8,
				}
			)
			Theme.text(
				"Tip",
				"YOUR HEROES WILL KEEP FIGHTING ON AUTO",
				C.OffWhite,
				scale(0.04, 0.58),
				scale(0.92, 0.24),
				warnBox,
				{
					strokeThickness = 1.4,
					zIndex = 8,
				}
			)
			button(root, "Stay", "KEEP FIGHTING", 0.105, 0.651, 0.378, 0.186, P.AutoOn, hide)
			button(root, "Forfeit", "LEAVE PARTY", 0.522, 0.651, 0.369, 0.186, P.Leave, function()
				send("Leave")
			end)
		else
			modal.titleLabel.Text = if p.phase == "Fighting"
				then "RAID IN PROGRESS"
				elseif p.rematch then "REMATCH REQUEST"
				else "RAID PARTY"
			Panel.lobby(root, p, notice, function(verb, a, b)
				if verb == "Leave" then
					requestLeave()
				else
					send(verb, a, b)
				end
			end, navigate)
		end
	end

	local function showCountdown()
		local label = countdown
		if label and deadline > 0 then
			task.spawn(function()
				while label.Parent and deadline > 0 do
					local n = math.ceil(deadline - os.clock())
					label.Text = if n <= 0
						then "STARTING..."
						elseif party and party.leader ~= me then `{string.upper(boss.name)} • {string.upper(
							result.difficulty
						)} IN {n}S`
						else `STOP REPEAT ({n})`
					task.wait(0.1)
				end
			end)
		end
	end

	local function setup(id: string, index: number, edit: boolean)
		if party or pending or not result then
			return
		end
		callbacks.leave()
		result = nil
		deadline = 0
		notice = ""
		boss = Defs.byId[id]
		tier = index
		if edit then
			slot = 1
			navigate("Picker")
		else
			showBossPage()
		end
	end

	local function resultActions(r: any, data: View?)
		local p = party
		local repeating = deadline > 0
		local full = data and #data.gear + #data.raids.pending >= Passes.gearBag(data)
		local held = r.pending or full
		local message = notice
		if message == "" and not repeating then
			local enabled = if p then p.autoRaid else auto
			message = if held
				then "BAG FULL • FREE SPACE BEFORE REPEATING"
				elseif not r.won then (if enabled then "REPEAT STOPPED • LOST RAID" else "FREE RETRY")
				elseif enabled then "REPEAT AFTER NEXT WIN"
				else ""
		end
		if not r.won then
			button(root, "Intel", "BOSS INTEL", 0.365, 0.668, 0.25, 0.123, P.SpeedNormal, function()
				openIntelPopup(boss)
			end)
		elseif #r.opened > 0 then
			local count = #r.opened
			local w = (0.625 - 0.012 * (count - 1)) / count
			for i, key in r.opened do
				local parts = string.split(key, "/")
				local target = Defs.byId[parts[1]]
				local title = if parts[1] == boss.id then parts[2] else target.name
				local x = 0.365 + (i - 1) * (w + 0.012)
				if p then
					UI.text(
						root,
						"Unlocked",
						"UNLOCKED • " .. string.upper(title),
						x,
						0.665,
						w,
						0.074,
						C.EmeraldLight
					)
				else
					button(
						root,
						"Unlock" .. i,
						"VIEW " .. string.upper(title) .. " >",
						x,
						0.662,
						w,
						0.088,
						P.SpeedNormal,
						function()
							setup(parts[1], Rules.difficultyIndex(parts[2]) or 1, false)
						end
					)
				end
			end
		end
		if held and callbacks.bag then
			local bossFrame = root:FindFirstChild("BossRim")
			if bossFrame and bossFrame:IsA("Frame") then
				bossFrame.Size = scale(0.335, 0.595)
			end
			button(root, "Manage", "MANAGE BAG", 0.026, 0.65, 0.303, 0.126, P.SpeedNormal, function()
				if p then
					requestLeave(true)
					return
				end
				hide()
				callbacks.bag()
			end)
		end
		if message ~= "" then
			local x = if r.won then 0.365 else 0.63
			Theme.text(
				"Notice",
				message,
				C.GoldLight,
				scale(x, if r.won then 0.758 else 0.685),
				scale(0.99 - x, if r.won then 0.05 else 0.085),
				root,
				{ strokeThickness = 1.3, zIndex = 8 }
			)
		end
		if p then
			button(root, "Leave", "LEAVE PARTY", 0.01, 0.822, 0.199, 0.156, P.Leave, leave)
			if p.leader == me then
				button(root, "Lobby", "LOBBY", 0.224, 0.822, 0.176, 0.156, P.SpeedNormal, function()
					send("Lobby")
				end)
				if not repeating then
					button(root, "Rematch", "REQUEST REMATCH", 0.635, 0.822, 0.355, 0.156, P.AutoOn, function()
						send("Rematch")
					end)
				end
				local b = button(
					root,
					"PartyAuto",
					if p.autoRaid then "AUTO ON" else "AUTO OFF",
					0.414,
					0.822,
					if repeating then 0.576 else 0.206,
					0.156,
					if repeating then P.SpeedFast elseif p.autoRaid then P.AutoOn else P.AutoOff,
					function()
						callbacks.auto(not p.autoRaid)
					end
				)
				if repeating then
					countdown = b.label
				end
			else
				countdown = Theme.text(
					"Waiting",
					"WAITING FOR THE LEADER",
					C.CyanLight,
					scale(0.24, 0.84),
					scale(0.72, 0.108),
					root,
					{ zIndex = 8 }
				)
			end
		else
			button(root, "Leave", "LEAVE", 0.010, 0.822, 0.172, 0.156, P.Leave, leave)
			button(
				root,
				"Change",
				if r.won then "SETUP" else "EDIT SQUAD",
				0.196,
				0.822,
				0.215,
				0.156,
				P.SpeedNormal,
				function()
					setup(boss.id, tier, not r.won)
				end
			)
			autoButton(0.426, 0.822, 0.218, 0.156)
			local b = button(
				root,
				"Again",
				if r.won then "PLAY AGAIN" else "RETRY",
				0.66,
				0.822,
				0.33,
				0.156,
				if repeating then P.SpeedFast else P.AutoOn,
				if repeating
					then function()
						callbacks.auto(false)
					end
					else fight
			)
			if repeating then
				countdown = b.label
			end
		end
		showCountdown()
	end

	render = function()
		if not modal.shade.Visible then
			return
		end
		closeItemPopup()
		closeIntelPopup()
		table.clear(spinners)
		root:ClearAllChildren()
		updatePower = nil
		countdown = nil
		local data = view
		if result then
			modal.titleLabel.Text = if result.won then "RAID VICTORY" else "RAID DEFEAT"
			summary(root, boss, result, registerSpinner)
			resultActions(result, data)
		elseif not data then
			Theme.text("Wait", "LOADING RAID DATA...", C.White, scale(0.1, 0.4), scale(0.8, 0.2), root, {
				strokeThickness = 1.8,
				zIndex = 8,
			})
		elseif party then
			partyPage(party, data)
		elseif page == "Browse" then
			modal.titleLabel.Text = "FIND PARTY"
			Panel.browser(root, parties, send, notice)
		elseif page == "Picker" then
			local ids, powers, best = roster(data)
			modal.titleLabel.Text = "RAID SQUAD"
			picker(root, data, slot, team, ids, powers, function(id)
				local old = table.find(team, id)
				if old then
					team[old] = team[slot]
				end
				team[slot] = id
				showBossPage()
			end, function()
				team = best
				showBossPage()
			end)
		elseif page == "Boss" then
			modal.titleLabel.Text = string.upper(boss.name)
			renderBossRoom(data)
		else
			modal.titleLabel.Text = "RAIDS"
			renderHub(data)
		end
	end

	local function defaultTeam(data: View): { string }
		local saved = Rules.squad(data.heroes, data.raids.squad) or Rules.squad(data.heroes, Slots.members(data.team))
		if saved then
			return saved
		end
		local _, _, best = roster(data)
		return best
	end

	local function open()
		if party then
			UI.show(modal)
			navigate("Party")
			return
		end
		if view then
			team = defaultTeam(view)
		end
		UI.show(modal)
		showHubPage()
	end

	local function data(nextView: View)
		local previous = view
		view = nextView
		auto = nextView.raids.auto
		local valid = Rules.squad(nextView.heroes, team)
		if not valid then
			team = defaultTeam(nextView)
		end
		if not modal.shade.Visible or (page ~= "Hub" and page ~= "Boss") or result or pending then
			return
		end
		if
			previous
			and valid
			and updatePower
			and previous.raids.won == nextView.raids.won
			and previous.raids.auto == auto
			and #previous.gear == #nextView.gear
			and #previous.raids.pending == #nextView.raids.pending
		then
			local same = true
			for _, b in Defs.BOSSES do
				if previous.raids.highest[b.id] ~= nextView.raids.highest[b.id] then
					same = false
					break
				end
			end
			if same then
				updatePower(nextView)
				return
			end
		end
		render()
	end

	local function loaded(isRaid: boolean)
		if isRaid then
			dismiss()
		end
		if isRaid or result or pending then
			hide()
		end
	end

	local function event(kind: string, value: any)
		if kind == "RaidParty" then
			local before = party
			party = if value then value else nil
			local current = party
			local chosen = if current then Panel.spot(current, slot) else nil
			if current then
				dismiss()
				if current.phase == "Lobby" then
					if not before or before.phase ~= "Lobby" then
						callbacks.focus()
						hide()
						UI.show(modal)
						navigate("Party")
					elseif page == "PartyPicker" and (not chosen or chosen.ownerId == me) then
						return
					else
						if page == "PartyPicker" then
							page = "Party"
						end
						render()
					end
				elseif current.phase == "Fighting" then
					if not before or before.phase ~= "Fighting" then
						callbacks.focus()
						hide()
					else
						render()
					end
				elseif result then
					render()
				end
			elseif before then
				hide()
				page = "Hub"
				if bagAfterLeave and callbacks.bag then
					bagAfterLeave = false
					callbacks.bag()
				end
			end
		elseif kind == "RaidParties" then
			parties = value
			if page == "Browse" then
				render()
			end
		elseif kind == "RaidInvite" and not party then
			dismiss()
			invitation = Panel.invite(layer, value, function()
				callbacks.focus()
				UI.show(modal)
				navigate("Browse")
				send("Join", value.id)
			end)
		elseif kind == "RaidInviteSent" and page == "Invite" then
			notice = "INVITED  " .. value
			render()
		elseif kind == "RaidPartyRefused" then
			bagAfterLeave = false
			pending = false
			notice = value
			if party and page ~= "Invite" then
				page = "Party"
			end
			render()
		elseif kind == "RaidResult" then
			if party then
				callbacks.focus()
			end
			result = value
			boss = Defs.byId[value.boss]
			tier = Rules.difficultyIndex(value.difficulty) or 1
			pending = false
			deadline = 0
			notice = ""
			UI.show(modal)
			render()
		elseif kind == "RaidAgain" and result and result.won then
			deadline = os.clock() + value
			render()
		elseif kind == "AutoRaid" then
			auto = value
			if not auto then
				deadline = 0
			end
			notice = ""
			render()
		elseif kind == "RaidRefused" or kind == "AutoRaidStopped" then
			pending = false
			deadline = 0
			notice = value
			render()
		end
	end

	local backButton = modal.backButton
	if backButton then
		backButton.root.Activated:Connect(back)
	end
	modal.closeButton.root.Activated:Connect(leave)
	modal.shade.Activated:Connect(leave)

	return {
		open = open,
		confirmExit = function()
			if party and party.phase == "Fighting" then
				UI.show(modal)
				navigate("Confirm")
			else
				requestLeave()
			end
		end,
		close = leave,
		data = data,
		loaded = loaded,
		event = event,
	}
end

return Menu
