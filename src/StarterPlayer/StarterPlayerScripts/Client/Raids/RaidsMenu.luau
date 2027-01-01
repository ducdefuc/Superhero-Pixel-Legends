--!strict
-- Solo ladder and party navigation for Raids. The server owns the run, drop roll and restart clock.
-- Visual layout:
--   Screen 1 (Hub):  4-boss vertical comic-book poster gauntlet (I..IV) with each boss's arena map,
--                    spinning signature pixel VFX halo, still sprite, chase-drop preview, and tier pips.
--   Screen 2 (Boss): Full-height Boss War Room with 3 tactile difficulty tabs, icon-driven power matchup
--                    & currency chips, expanded 3+2 shimmering Boss Drops vault + Item Inspect popup,
--                    tabbed Boss Intel popup, and Solo/Party CTAs (solo follows the player's active team).
--   Result Screen:   Boss-themed portrait card, outcome banner, currency chips, shimmering drop card.
-- A limited event's boss (docs/EMPEROR_GOD.md) has Screen 2 to himself, opened from the battle screen's LIMITED
-- EVENT button and going back there: his hero tops the drops, ENDS IN counts down, and INTEL has the ladder
-- arrows' place too. SUPER LUCK is his fourth tab, in the event's rainbow: the fights left today and their
-- refill stand beside INTEL, and with none left the refill takes PLAY SOLO's place. It's solo only: no PARTY or
-- FIND.
-- With AUTO RAID on, a result that comes while the player has a menu open waits off the screen (`waiting`).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local F = game:GetService("ReplicatedStorage").Features

local Config = require(F.Raids.RaidsConfig)
local Defs = require(F.Raids.RaidsDefinitions)
local DoomTokens = require(F.Events.DoomTokens)
local EventClock = require(F.Events.EventClock)
local EventOffers = require(F.Shop.EventOffers)
local Rules = require(F.Raids.RaidsRules)
local Data = require(F.PlayerData.PlayerDataTypes)
local Heroes = require(F.Heroes.HeroDefinitions)
local HeroStats = require(F.Heroes.HeroStats)
local Slots = require(F.Heroes.TeamSlots)
local Emblems = require(F.Emblems.EmblemStats)
local Pets = require(F.Pets.PetStats)
local Gear = require(F.Gear.GearDefinitions)
local Stats = require(F.Gear.GearStats)
local StatusEffects = require(F.Battle.StatusEffects)
local Sheets = require(F.Sprites.SpriteSheets)
local HeroArt = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local AssetLoader = require(Client.UI.AssetLoader)
local BattleArt = require(Client.Battle.BattleArt)
local ResultKit = require(Client.UI.ResultKit)
local Passes = require(F.Shop.Passes)
local Kit = require(Client.UI.MenuKit)
local Theme = require(Client.UI.SuperheroTheme)
local StatusTip = require(Client.UI.StatusTip)
local Sound = require(Client.Audio.SoundPlayer)
local UI = require(Client.WorldBoss.WorldUI)
local HeroPreview = require(Client.Summon.HeroPreviewModal)
local Rainbow = require(Client.UI.Rainbow)
local RainbowEdge = require(Client.UI.RainbowEdge)
local Chrome = require(script.Parent.RaidChrome)
local DoomPages = require(script.Parent.DoomPages)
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
	fight: (string, string) -> (),
	auto: (boolean) -> (),
	leave: () -> (),
	back: () -> (),
	bag: (() -> ())?,
	-- The Doom Token packs (DoomTokens.PACKS) and their Robux prices, and the skin's own in the shop.
	buyTokens: (packId: string) -> (),
	tokenPrice: (pack: DoomTokens.Pack) -> number,
	skinPrice: () -> number?,
	-- SUPER LUCK's refill: buying it, its price in Robux, and whether it can't be sold to this player (paid
	-- random items restricted, which closes the Doom Crystals too).
	refill: () -> (),
	refillPrice: () -> number,
	refillBlocked: () -> boolean,
	-- Whether a menu covers the battle, the raids' own window too.
	covered: () -> boolean,
}
export type Menu = {
	confirmExit: () -> (),
	-- The raids, or straight to an event boss's own screen.
	open: (eventBoss: string?) -> (),
	close: () -> (),
	data: (View) -> (),
	loaded: (boolean) -> (),
	event: (string, any) -> (),
	-- Whether AUTO RAID's last result waits off the screen, and showing it once no menu is open any more (it stays
	-- away while the next raid is about to start).
	waits: () -> boolean,
	release: () -> (),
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
	tile: Chrome.RarityTile,
	plate: Frame,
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
	-- Never a hub poster, so his roman and bust go unused.
	EmperorGodBoss = {
		roman = "",
		accent = Color3.fromRGB(255, 196, 64),
		light = Color3.fromRGB(255, 236, 168),
		deep = Color3.fromRGB(104, 62, 10),
		tint = Color3.fromRGB(226, 208, 176),
		vfxKey = "sealGrand",
		spinSpeed = 8,
		bustW = 1.97,
		bustH = 1.66,
		bustX = 0.52,
		bustY = 0.855,
	},
}

local FIGHT_PALETTE = Theme.BUTTONS.Red
local SHOP_PALETTE = Theme.BUTTONS.Green
local COOP_PALETTE = Theme.BUTTONS.Cyan
local LUCK = Config.LUCK.INDEX
-- The event's rainbows a second.
local RAINBOW_SPEED = 0.22
-- A waiting result shows after all if AUTO RAID's next raid is this many seconds late.
local LATE = 5
local TIER_PIP_SLICES = {
	Icons.Slices.Buttons.Emerald,
	Icons.Slices.Buttons.Ember,
	Icons.Slices.Buttons.Crimson,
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
-- OFFICIAL SHIMMERING RARITY CARD HELPER (chunky pixel-beveled Comic-Tech rims!)
-- =============================================================================
local function buildRarityCard(parent: GuiObject, zIndex: number, iconPad: number?, bottomReserve: number?): RarityCard
	local pad = iconPad or 0.08
	local reserve = bottomReserve or 0

	local tile = Chrome.rarityTile(parent, "RarityTile", 0, 0, 1, 1, zIndex, "Legendary", false)

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = scale(pad, pad)
	icon.Size = scale(1 - pad * 2, 1 - pad * 2 - reserve)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = zIndex + 3
	icon.Parent = tile.plate

	return {
		tile = tile,
		plate = tile.plate,
		icon = icon,
	}
end

local function showOnRarityCard(card: RarityCard, gearId: string)
	Kit.showGear(card.icon, gearId)
	local def = Gear[gearId]
	local rarity = if def then def.rarity else "Legendary"
	card.tile.setRarity(rarity, false)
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

	local popup = Chrome.popupPanel(shade, "ItemCard", scale(0.68, 0.84), 31)
	local card = popup.body
	local panelScale = popup.scale

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.896, 0.036),
		size = scale(0.069, 0.080),
		parent = card,
		palette = FIGHT_PALETTE,
		zIndex = 36,
	})

	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.BackgroundTransparency = 1
	iconHolder.Position = scale(0.035, 0.042)
	iconHolder.Size = scale(0.215, 0.290)
	iconHolder.BorderSizePixel = 0
	iconHolder.ZIndex = 34
	iconHolder.Parent = card
	local iconAspect = Instance.new("UIAspectRatioConstraint")
	iconAspect.AspectRatio = 1
	iconAspect.DominantAxis = Enum.DominantAxis.Height
	iconAspect.AspectType = Enum.AspectType.FitWithinMaxSize
	iconAspect.Parent = iconHolder
	local rarityCard = buildRarityCard(iconHolder, 34, 0.08)

	local badge = Theme.rarityBadge({
		name = "RarityBadge",
		position = scale(0.268, 0.042),
		size = scale(0.215, 0.072),
		parent = card,
		cornerPixels = 0,
		strokeThickness = 2.0,
		zIndex = 35,
	})

	local slotChip = Chrome.tray(card, "SlotChip", 0.495, 0.042, 0.175, 0.072, 35)
	local slotLabel = Theme.text("Slot", "", C.OffWhite, scale(0.08, 0.14), scale(0.84, 0.72), slotChip, {
		strokeThickness = 1.4,
		zIndex = 36,
	})

	local chanceChip, chanceBar = Chrome.tray(card, "ChanceChip", 0.682, 0.042, 0.200, 0.072, 35, C.Gold)
	local chanceLabel = Theme.text("Chance", "", C.GoldLight, scale(0.11, 0.14), scale(0.84, 0.72), chanceChip, {
		strokeThickness = 1.4,
		zIndex = 36,
	})

	local nameLabel = Theme.text("Name", "", C.White, scale(0.268, 0.130), scale(0.697, 0.105), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 35,
	})

	local sourcePill, sourceBar = Chrome.tray(card, "SourcePill", 0.268, 0.250, 0.697, 0.082, 35, C.Gold)
	local sourceIcon = Theme.icon("BossIcon", "", scale(0.032, 0.5), scale(0.08, 0.78), sourcePill, true)
	sourceIcon.AnchorPoint = Vector2.new(0, 0.5)
	sourceIcon.ZIndex = 36
	local sourceLabel = Theme.text("Source", "", C.GoldLight, scale(0.122, 0.12), scale(0.858, 0.76), sourcePill, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 36,
	})

	local statsBar = Chrome.plate(card, "StatsBar", 0.035, 0.354, 0.930, 0.106, 34, {
		sliceScale = 0.54,
		insetX = 7,
		insetY = 5,
	})
	local gradePill = Chrome.slicePill(statsBar, "GradePill", 0.008, 0.08, 0.142, 0.84, 35, Icons.Slices.Buttons.Gold)
	Theme.text("GradeTag", "GRADE S", C.White, scale(0.06, 0.08), scale(0.88, 0.68), gradePill, {
		strokeThickness = 1.7,
		zIndex = 36,
	})

	local statsRow = Instance.new("Frame")
	statsRow.Name = "StatsRow"
	statsRow.BackgroundTransparency = 1
	statsRow.Position = scale(0.164, 0.08)
	statsRow.Size = scale(0.828, 0.84)
	statsRow.ZIndex = 35
	statsRow.Parent = statsBar

	local descBox = Chrome.plate(card, "DescBox", 0.035, 0.476, 0.930, 0.440, 34, {
		sliceScale = 0.64,
		insetX = 8,
		insetY = 7,
	})

	local descScroll = Instance.new("ScrollingFrame")
	descScroll.Name = "DescScroll"
	descScroll.BackgroundTransparency = 1
	descScroll.BorderSizePixel = 0
	descScroll.Position = UDim2.fromOffset(3, 3)
	descScroll.Size = UDim2.new(1, -6, 1, -6)
	descScroll.CanvasSize = UDim2.new()
	descScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	descScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	descScroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	descScroll.ScrollBarThickness = 5
	descScroll.ScrollBarImageColor3 = C.Gold
	descScroll.ZIndex = 35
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
		local holder, content = Chrome.autoTray(descScroll, name, order, 36, accent)

		local inner = Instance.new("UIListLayout")
		inner.FillDirection = Enum.FillDirection.Vertical
		inner.SortOrder = Enum.SortOrder.LayoutOrder
		inner.Padding = UDim.new(0, 5)
		inner.Parent = content

		local headerRow = Instance.new("Frame")
		headerRow.Name = "Header"
		headerRow.BackgroundTransparency = 1
		headerRow.AutomaticSize = Enum.AutomaticSize.Y
		headerRow.Size = scale(1, 0)
		headerRow.LayoutOrder = 1
		headerRow.ZIndex = 37
		headerRow.Parent = content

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
		tLbl.ZIndex = 37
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
		metaLbl.ZIndex = 37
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
		bLbl.ZIndex = 37
		bLbl.Parent = content
		local bStroke = Instance.new("UIStroke")
		bStroke.Color = C.Ink
		bStroke.Thickness = 1.2
		bStroke.Parent = bLbl

		return holder, tLbl, metaLbl, bLbl
	end

	local passiveBox, passiveTitle, passiveMeta, passiveBody =
		buildEffectCard("PassiveCard", "PASSIVE", C.Gold, C.GoldLight, 1)
	local abilityBox, abilityTitle, abilityMeta, abilityBody =
		buildEffectCard("AbilityCard", "ABILITY", C.Cyan, C.CyanLight, 2)

	Theme.text("CloseHint", "TAP OUTSIDE TO CLOSE", C.Muted, scale(0.035, 0.928), scale(0.930, 0.050), card, {
		strokeThickness = 1.3,
		zIndex = 35,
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
		popup.setRarity(rarity)
		slotLabel.Text = string.upper(def.slot)
		nameLabel.Text = string.upper(def.name)
		nameLabel.TextColor3 = rarityColor
		chanceLabel.Text = `{percent(chance)} / WIN`
		chanceLabel.TextColor3 = rarityColor:Lerp(C.White, 0.25)
		if chanceBar then
			chanceBar.BackgroundColor3 = rarityColor
		end
		if sourceBar then
			sourceBar.BackgroundColor3 = styleOf(boss.id).accent
		end

		local sprite = Sheets.enemies[boss.id]
		sourceIcon.Image = if sprite and sprite.icon then sprite.icon.image else ""
		sourceLabel.Text = `{string.upper(boss.name)}  •  {string.upper(Rules.tierName(tier))}`

		for _, child in statsRow:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local statLines = Stats.preview(gearId)
		local count = math.max(#statLines, 1)
		local gap = 0.016
		local slotW = (1 - gap * (count - 1)) / count
		for i, statText in statLines do
			local chip = Chrome.tray(statsRow, `Stat{i}`, (i - 1) * (slotW + gap), 0, slotW, 1, 35)
			Theme.text("Text", statText, C.EmeraldLight, scale(0.05, 0.12), scale(0.90, 0.76), chip, {
				strokeThickness = 1.4,
				zIndex = 36,
			})
		end

		local pName, pDesc = Stats.describePassive(gearId, 1)
		passiveBox.Visible = pName ~= nil
		if pName then
			passiveTitle.Text = string.upper(pName)
			passiveMeta.Text = "PASSIVE"
			passiveBody.RichText = true
			StatusTip.attach(passiveBody)
			passiveBody.Text = StatusEffects.richText(pDesc or "")
		end

		local aName, aDesc, cd = Stats.describeAbility(gearId, 1)
		abilityBox.Visible = aName ~= nil
		if aName then
			abilityTitle.Text = string.upper(aName)
			abilityMeta.Text = `CD {cd}S`
			abilityBody.RichText = true
			StatusTip.attach(abilityBody)
			abilityBody.Text = StatusEffects.richText(aDesc or "")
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

	local popup = Chrome.popupPanel(shade, "IntelCard", scale(0.66, 0.82), 31)
	local card = popup.body
	local panelScale = popup.scale

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.896, 0.036),
		size = scale(0.069, 0.082),
		parent = card,
		palette = FIGHT_PALETTE,
		zIndex = 36,
	})

	local bossIcon = Theme.icon("BossIcon", "", scale(0.035, 0.092), scale(0.11, 0.135), card, true)
	bossIcon.AnchorPoint = Vector2.new(0, 0.5)
	bossIcon.ZIndex = 35
	local titleLabel = Theme.text("Title", "", C.GoldLight, scale(0.155, 0.032), scale(0.72, 0.078), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 35,
	})
	local subLabel = Theme.text("Sub", "", C.CyanLight, scale(0.155, 0.108), scale(0.72, 0.044), card, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 35,
	})

	local scrollBox = Chrome.plate(card, "IntelBox", 0.035, 0.180, 0.930, 0.735, 34, {
		sliceScale = 0.66,
		insetX = 8,
		insetY = 7,
	})
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(3, 3)
	scroll.Size = UDim2.new(1, -6, 1, -6)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = C.Gold
	scroll.ZIndex = 35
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

	type SectionCard = { root: Frame, tag: TextLabel, title: TextLabel, body: TextLabel }
	local sections: { SectionCard } = {}
	local sectionSpecs = {
		{ tag = "BATTLE TIP", accent = C.Emerald, color = C.EmeraldLight },
		{ tag = "TRAIT", accent = C.Gold, color = C.GoldLight },
		{ tag = "ULTIMATE", accent = C.Cyan, color = C.CyanLight },
		{ tag = "HALF HP", accent = C.Crimson, color = C.CrimsonLight },
		-- Only for a boss with a third part.
		{ tag = "QUARTER HP", accent = C.Purple, color = C.PurpleLight },
	}
	for i, spec in sectionSpecs do
		local section, content = Chrome.autoTray(scroll, `Sec{i}`, i, 36, spec.accent)

		local inner = Instance.new("UIListLayout")
		inner.FillDirection = Enum.FillDirection.Vertical
		inner.SortOrder = Enum.SortOrder.LayoutOrder
		inner.Padding = UDim.new(0, 4)
		inner.Parent = content

		local head = Instance.new("Frame")
		head.Name = "Head"
		head.BackgroundTransparency = 1
		head.AutomaticSize = Enum.AutomaticSize.Y
		head.Size = scale(1, 0)
		head.LayoutOrder = 1
		head.ZIndex = 37
		head.Parent = content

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
		tLbl.ZIndex = 37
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
		tagLbl.ZIndex = 37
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
		bLbl.ZIndex = 37
		bLbl.Parent = content
		Theme.stroke(bLbl, C.Ink, 1.2)

		sections[i] = { root = section, tag = tagLbl, title = tLbl, body = bLbl }
	end

	Theme.text("CloseHint", "TAP OUTSIDE TO CLOSE", C.Muted, scale(0.035, 0.928), scale(0.930, 0.050), card, {
		strokeThickness = 1.3,
		zIndex = 35,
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
		popup.setTriRim(st.light, st.accent, st.deep)
		local sprite = Sheets.enemies[boss.id]
		bossIcon.Image = if sprite and sprite.icon then sprite.icon.image else ""
		titleLabel.Text = string.upper(boss.name)
		titleLabel.TextColor3 = st.light
		subLabel.Text = `{boss.title}  •  {string.upper(boss.origin)}`

		sections[1].title.Text = "STRATEGY"
		for _, section in sections do
			section.body.RichText = true
			StatusTip.attach(section.body)
		end
		sections[1].body.Text = StatusEffects.richText(boss.tip)
		sections[2].title.Text = string.upper(boss.traitName)
		sections[2].body.Text = StatusEffects.richText(boss.trait)
		sections[3].title.Text = string.upper(boss.specialName)
		sections[3].body.Text = StatusEffects.richText(boss.special)
		sections[4].title.Text = string.upper(boss.twistName)
		sections[4].body.Text = StatusEffects.richText(boss.twist)
		local last = boss.last
		sections[5].root.Visible = last ~= nil
		if last then
			sections[5].title.Text = string.upper(last.name)
			sections[5].body.Text = StatusEffects.richText(last.text)
		end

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
	local art = HeroArt.of(id, if owned then owned.ascended else nil, if owned then owned.skin else nil)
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
	local header = Chrome.plate(root, "Header", 0.01, 0.012, 0.98, 0.132, 5, {
		sliceScale = 0.64,
		insetX = 8,
		insetY = 6,
	})
	local slotPill = Chrome.slicePill(header, "SlotPill", 0.008, 0.10, 0.095, 0.80, 7, Icons.Slices.Buttons.Gold)
	Theme.text("Code", Slots.SHORT[slot] or "?", C.White, scale(0.06, 0.06), scale(0.88, 0.72), slotPill, {
		strokeThickness = 1.8,
		zIndex = 8,
	})
	Theme.text(
		"Position",
		`SELECT HERO  •  {Slots.NAMES[slot]}`,
		C.White,
		scale(0.118, 0.14),
		scale(0.57, 0.72),
		header,
		{ align = left, strokeThickness = 1.8, zIndex = 8 }
	)
	-- `action` is the party's REMOVE or CANCEL.
	button(header, "Best", action or "BEST TEAM", 0.715, 0.10, 0.276, 0.80, if action then P.Leave else P.AutoOn, best)

	local gridBox = Chrome.plate(root, "GridBox", 0.01, 0.162, 0.98, 0.822, 5)
	local grid = UI.list(gridBox, "Roster", 0.005, 0.01, 0.99, 0.98)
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
		local rarityColor = C.Rarity[hero.look] or C.Steel
		local tile = Chrome.rarityTile(grid, id, 0, 0, 1, 1, 6, hero.look, position ~= nil)
		tile.root.LayoutOrder = i
		local card = tile.plate

		local pFrame = Chrome.tray(card, "Art", 0.035, 0.08, 0.31, 0.84, 8)
		local icon = UI.image(pFrame, "Hero", "", 0.06, 0.06, 0.88, 0.88)
		icon.ZIndex = 9
		portrait(icon, data, id)

		if position then
			local posPill = Chrome.slicePill(card, "PosPill", 0.025, 0.04, 0.18, 0.30, 10, Icons.Slices.Buttons.Gold)
			Theme.text("Code", Slots.SHORT[position], C.White, scale(0.05, 0.04), scale(0.90, 0.72), posPill, {
				strokeThickness = 1.6,
				zIndex = 11,
			})
		end

		Theme.text(
			"HeroName",
			string.upper(HeroStats.displayName(id, if owned then owned.ascended else nil)),
			rarityColor:Lerp(C.White, 0.25),
			scale(0.375, 0.08),
			scale(0.60, 0.34),
			card,
			{ align = left, strokeThickness = 1.5, zIndex = 9 }
		)

		local pwrIc = Theme.icon("PwrIc", Icons.Power, scale(0.375, 0.56), scale(0.095, 0.26), card, true)
		pwrIc.AnchorPoint = Vector2.new(0, 0.5)
		pwrIc.ZIndex = 9
		Theme.text("Power", shortNum(powers[id]), C.GoldLight, scale(0.475, 0.43), scale(0.32, 0.26), card, {
			align = left,
			strokeThickness = 1.3,
			zIndex = 9,
		})
		Theme.text(
			"Level",
			`LV {if owned then owned.level else 1}`,
			C.OffWhite,
			scale(0.375, 0.70),
			scale(0.32, 0.22),
			card,
			{ align = left, strokeThickness = 1.2, zIndex = 9 }
		)

		local roleIc =
			Theme.icon("RoleIc", Icons.Roles[hero.role] or "", scale(0.84, 0.80), scale(0.11, 0.28), card, true)
		roleIc.AnchorPoint = Vector2.new(0.5, 0.5)
		roleIc.ZIndex = 9
		local origIc =
			Theme.icon("OriginIc", Icons.Origins[hero.origin] or "", scale(0.93, 0.80), scale(0.11, 0.28), card, true)
		origIc.AnchorPoint = Vector2.new(0.5, 0.5)
		origIc.ZIndex = 9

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

	-- Left Boss Stage Portrait (hand-pixelled 9-slice Boss Armor Frame)
	local bossFrame = Chrome.armorFrame({
		parent = root,
		name = "BossRim",
		position = scale(0.010, 0.020),
		size = scale(0.335, 0.775),
		sliceId = Chrome.bossFrameId(boss.id),
		sliceScale = 0.85,
		insetPixels = 9,
		zIndex = 5,
		overlayZ = 12,
	})
	local bossBody = bossFrame.stage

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

	Theme.text("BossName", string.upper(boss.name), st.light, scale(0.05, 0.032), scale(0.90, 0.12), bossBody, {
		strokeThickness = 2.2,
		zIndex = 8,
	})
	local diffPill = Chrome.plaque(bossBody, "DiffPill", 0.16, 0.83, 0.68, 0.125, 8, st.accent)
	Theme.text("Diff", string.upper(result.difficulty), C.GoldLight, scale(0.10, 0.12), scale(0.84, 0.76), diffPill, {
		strokeThickness = 1.6,
		zIndex = 9,
	})

	-- Right Top: Outcome Banner + Telemetry Pills
	local banner = Chrome.alertPlate(
		root,
		"OutcomeBanner",
		0.365,
		0.020,
		0.625,
		0.160,
		if won then Icons.Slices.Panels.Gold else Icons.Slices.Panels.Crimson,
		5
	)
	Theme.text(
		"Ending",
		if won then (if boss.event then "VICTORY!" else "RAID VICTORY!") else "YOUR TEAM FELL",
		if won then C.GoldLight else C.CrimsonLight,
		scale(0.04, 0.08),
		scale(0.92, 0.84),
		banner,
		{ strokeThickness = 2.4, zIndex = 8 }
	)

	-- The boss's hero dropped (an event boss's rarest drop): it takes the telemetry strip's place, over
	-- slimmer rewards.
	local hero: string? = if won then result.hero else nil
	if hero and Heroes[hero] then
		local plate =
			Chrome.rarityTile(root, "HeroDrop", 0.365, 0.196, 0.625, 0.212, 6, Heroes[hero].rarity, true).plate
		local face = Theme.icon("Face", "", scale(0.02, 0.5), scale(0.18, 0.9), plate, true)
		face.AnchorPoint = Vector2.new(0, 0.5)
		face.ZIndex = 10
		Kit.showArt(face, hero, true, false)
		Theme.text(
			"HeroName",
			`{string.upper(HeroStats.displayName(hero))} DROPPED!`,
			C.GoldLight,
			scale(0.20, 0.10),
			scale(0.77, 0.46),
			plate,
			{ align = left, strokeThickness = 2.4, zIndex = 10 }
		)
		Theme.text(
			"HeroWhere",
			`{string.upper(Heroes[hero].rarity)} HERO • OPEN IT IN BAG > HEROES`,
			C.White,
			scale(0.20, 0.60),
			scale(0.77, 0.26),
			plate,
			{ align = left, strokeThickness = 1.5, zIndex = 10 }
		)
	end
	local curY, curH = 0.330, 0.132
	local lootY, lootH = 0.478, 0.173
	if hero then
		curY, curH = 0.422, 0.108
		lootY, lootH = 0.542, 0.112
	end

	-- Compact Telemetry Strip (Time | Falls | Total Wins)
	local statChips = if hero
		then {}
		else {
			{ label = `{math.round(result.seconds)}S`, sub = "TIME", color = C.CyanLight },
			{
				label = tostring(result.falls),
				sub = "FALLS",
				color = if result.falls == 0 then C.EmeraldLight else C.AmberLight,
			},
			if not won and result.bossLeft
				then { label = `{result.bossLeft}%`, sub = "BOSS HP", color = C.AmberLight }
				else { label = commas(result.bossWins or result.raidsWon), sub = "WINS", color = C.GoldLight },
		}
	for i, chip in statChips do
		local cBox = Chrome.tray(root, `Stat{i}`, 0.365 + (i - 1) * 0.213, 0.198, 0.198, 0.112, 6, chip.color)
		Theme.text("Sub", chip.sub, C.Muted, scale(0.10, 0.10), scale(0.40, 0.80), cBox, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 8,
		})
		Theme.text("Val", chip.label, chip.color, scale(0.48, 0.10), scale(0.46, 0.80), cBox, {
			align = right,
			strokeThickness = 1.6,
			zIndex = 8,
		})
	end

	if won then
		-- Currency Reward Chips: four, and an event win's Doom Tokens before them
		local curSpecs = {
			{ icon = Icons.Gem, amt = result.gems, color = C.CyanLight },
			{ icon = Icons.Scrolls[result.scroll] or Icons.Scrolls.medium, amt = result.scrolls, color = C.GoldLight },
			{ icon = Icons.Ore, amt = result.ore, color = C.OffWhite },
			{ icon = Icons.Emblem, amt = result.tokens, color = C.PurpleLight },
		}
		if (result.doomTokens or 0) > 0 then
			table.insert(curSpecs, 1, { icon = Icons.Doom.Token, amt = result.doomTokens, color = C.EmeraldLight })
		end
		local chipW = (0.626 - 0.014 * (#curSpecs - 1)) / #curSpecs
		for i, cur in curSpecs do
			local cBox = Chrome.tray(root, `Cur{i}`, 0.365 + (i - 1) * (chipW + 0.014), curY, chipW, curH, 6)
			local ic = Theme.icon("Icon", cur.icon, scale(0.08, 0.5), scale(0.36, 0.74), cBox, true)
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.ZIndex = 8
			Theme.text("Amt", `+{commas(cur.amt)}`, cur.color, scale(0.46, 0.12), scale(0.50, 0.76), cBox, {
				align = left,
				strokeThickness = 1.5,
				zIndex = 8,
			})
		end

		-- Shimmering Gear Drop Showcase
		local roll = result.drop or result.pending
		local loot = Chrome.plate(root, "Loot", 0.365, lootY, 0.625, lootH, 5, {
			sliceScale = 0.64,
			insetX = 8,
			insetY = 6,
		})
		if roll and Gear[roll.gearId] then
			local item = Gear[roll.gearId]
			local rColor = C.Rarity[item.rarity] or C.Steel
			local cardHolder = Instance.new("Frame")
			cardHolder.Name = "CardHolder"
			cardHolder.BackgroundTransparency = 1
			cardHolder.Position = scale(0.016, 0.06)
			cardHolder.Size = scale(0.16, 0.88)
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
				scale(0.195, 0.10),
				scale(0.62, 0.44),
				loot,
				{ align = left, strokeThickness = 1.8, zIndex = 8 }
			)
			local gPill = Chrome.plaque(loot, "Grade", 0.835, 0.10, 0.15, 0.42, 8, Kit.GRADE_COLORS[grade] or C.Gold)
			Theme.text(
				"Val",
				grade,
				Kit.GRADE_COLORS[grade] or C.GoldLight,
				scale(0.12, 0.08),
				scale(0.82, 0.84),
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
			Theme.text("Delivery", status, C.OffWhite, scale(0.195, 0.58), scale(0.78, 0.32), loot, {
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
		local tipBox = Chrome.plate(root, "TipBox", 0.365, 0.335, 0.625, 0.315, 5, {
			sliceScale = 0.68,
			insetX = 10,
			insetY = 8,
		})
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
			EmperorGodBoss = "Break his seals with ultimates, then save them: each one puts out a lit diamond.",
		}
		tip.RichText = true
		StatusTip.attach(tip)
		tip.Text = StatusEffects.richText(instructions[boss.id] or boss.tip)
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
	-- The event's tabs and its pages beyond the fight (its remote stays theirs).
	local doom: DoomPages.Pages

	local view: View? = nil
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
	-- AUTO RAID's result while the player has another menu open, when its next raid starts (nil if it won't) and
	-- why AUTO stopped.
	local waiting: { result: any, again: number?, notice: string }? = nil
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
	-- The FIGHT tab's count of the day's Doom Tokens.
	local tokensToday: TextLabel
	-- SUPER LUCK's flowing rainbows on the page.
	local rainbows: { UIGradient } = {}
	local rainbowPhase = 0
	-- The hero an event boss drops, looked at from his screen (built the first time).
	local heroPreview: HeroPreview.HeroPreviewModal? = nil

	local function registerSpinner(img: ImageLabel, speed: number)
		table.insert(spinners, { img = img, speed = speed })
	end
	-- A label's text in the event's rainbow.
	local function rainbowText(label: TextLabel)
		label.TextColor3 = C.White
		table.insert(rainbows, Rainbow.paint(label))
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
		doom.step(dt)
		for _, sp in spinners do
			if sp.img.Parent then
				sp.img.Rotation = (sp.img.Rotation + sp.speed * dt) % 360
			end
		end
		if #rainbows > 0 then
			rainbowPhase = (rainbowPhase + dt * RAINBOW_SPEED) % 1
			local flow = Rainbow.flow(rainbowPhase)
			for _, gradient in rainbows do
				gradient.Color = flow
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
		if heroPreview then
			HeroPreview.close(heroPreview)
		end
		doom.hide()
		updatePower = nil
		table.clear(spinners)
		table.clear(rainbows)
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
		local closeDialog, dialog = ResultKit.dialog(layer, "LEAVE PARTY?", function(body)
			ResultKit.tile(
				body,
				"Loot",
				scale(0.03, 0.085),
				scale(0.455, 0.59),
				Icons.Bag,
				"EARNED LOOT",
				"KEPT",
				C.EmeraldLight
			)
			ResultKit.tile(
				body,
				"Repeat",
				scale(0.515, 0.085),
				scale(0.455, 0.59),
				Icons.Players,
				"PARTY REPEAT",
				"STOPS",
				C.CrimsonLight
			)
		end, {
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
		}, stay, scale(0.59, 0.46))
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
		AssetLoader.want(BattleArt.boss(boss), AssetLoader.NEXT_FIGHT)
		page = "Boss"
		notice = ""
		render()
	end

	-- The boss with his hardest open difficulty picked, or SUPER LUCK while there are fights left on it.
	local function pick(target: Boss)
		boss = target
		tier = 1
		if view and Rules.open(view.raids, target.id, LUCK) then
			tier = LUCK
		elseif view then
			for t = #Config.DIFFICULTIES, 1, -1 do
				if Rules.open(view.raids, target.id, t) then
					tier = t
					break
				end
			end
		end
	end

	local function back()
		if pending then
			return
		end
		if doom.closeScene() then
			Sound.play("ui_click")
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
		elseif boss.event and (page == "Browse" or DoomPages.PAGES[page]) then
			showBossPage()
		elseif page == "Browse" or (page == "Boss" and boss.event == nil) then
			showHubPage()
		else
			-- An event's screen opened over the battle, the raids from PLAY.
			local fromPlay = boss.event == nil or page == "Hub"
			hide()
			if fromPlay then
				callbacks.back()
			end
		end
	end

	local function activeTeam(data: View): { string }
		return Slots.members(data.team)
	end

	local function fight()
		if pending or not view or deadline > 0 then
			return
		end
		local ok, why = Rules.open(view.raids, boss.id, tier)
		local hasTeam = #activeTeam(view) > 0
		if not ok or not hasTeam then
			notice = if ok then "RECRUIT YOUR TEAM FIRST" else why
			render()
			return
		end
		pending = true
		notice = "STARTING..."
		render()
		callbacks.fight(boss.id, Rules.tierName(tier))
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

			local defaultFrame = if unlocked then Chrome.bossFrameId(b.id) else Icons.Slices.Raid.Steel
			local frame = Chrome.armorFrame({
				parent = root,
				name = b.id,
				position = scale(x + cardW * 0.5, 0.432),
				size = scale(cardW, 0.836),
				anchor = Vector2.new(0.5, 0.5),
				sliceId = defaultFrame,
				clickable = true,
				sliceScale = 0.85,
				insetPixels = 9,
				zIndex = 5,
				overlayZ = 12,
			})
			local posterBtn = frame.root :: TextButton
			local stage = frame.stage

			local hoverScale = Instance.new("UIScale")
			hoverScale.Scale = 1
			hoverScale.Parent = posterBtn
			posterBtn.MouseEnter:Connect(function()
				TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1.028 }):Play()
				frame.setFrame(Icons.Slices.Raid.Gold)
				Sound.play("ui_hover")
			end)
			posterBtn.MouseLeave:Connect(function()
				TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
				frame.setFrame(defaultFrame)
			end)

			-- Full-bleed custom Raid Arena Map
			local bg = UI.image(stage, "Map", Sheets.backgrounds[b.background].image, 0, 0, 1, 1)
			bg.ScaleType = Enum.ScaleType.Crop
			bg.ImageColor3 = if unlocked then st.tint else Color3.fromRGB(92, 96, 118)
			bg.ZIndex = 6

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
			vfx.ZIndex = 7
			vfx.Parent = stage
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
			portraitStage.Parent = stage

			local profile = Instance.new("ImageLabel")
			profile.Name = "Boss"
			profile.BackgroundTransparency = 1
			profile.AnchorPoint = Vector2.new(0.5, 0.5)
			profile.Position = scale(st.bustX, st.bustY)
			profile.Size = scale(st.bustW, st.bustH)
			applyStillBoss(profile, b.id)
			profile.ImageColor3 = if unlocked then C.White else Color3.fromRGB(110, 114, 134)
			profile.ZIndex = 8
			profile.Parent = portraitStage

			-- Smooth bottom vignette OVER the lower torso edge blending seamlessly into the title plate
			local fade = Instance.new("Frame")
			fade.Name = "Fade"
			fade.BackgroundColor3 = C.Track
			fade.BorderSizePixel = 0
			fade.Position = scale(0, 0.48)
			fade.Size = scale(1, 0.52)
			fade.ZIndex = 8
			fade.Parent = stage
			local fg = Instance.new("UIGradient")
			fg.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.24, 0.45),
				NumberSequenceKeypoint.new(0.38, 0),
				NumberSequenceKeypoint.new(1, 0),
			})
			fg.Rotation = 90
			fg.Parent = fade

			-- Top-left Embossed Metallic Raid Plaque (RAID I, II, III, IV)
			local numPill = Chrome.plaque(stage, "Rung", 0.085, 0.044, 0.44, 0.076, 9, st.accent)
			Theme.text("Text", `RAID {st.roman}`, st.light, scale(0.16, 0.12), scale(0.78, 0.76), numPill, {
				strokeThickness = 1.5,
				zIndex = 10,
			})

			-- Bottom Identity Block: Boss Name + Epithet + Power Tag + 3 Chunky 9-Slice Difficulty Pips
			Theme.text("Name", string.upper(b.name), st.light, scale(0.04, 0.678), scale(0.92, 0.085), stage, {
				strokeThickness = 2.0,
				zIndex = 9,
			})
			Theme.text("Title", b.title, C.OffWhite, scale(0.04, 0.762), scale(0.92, 0.045), stage, {
				strokeThickness = 1.2,
				zIndex = 9,
			})

			-- Recommended Power Row
			local recPwr = Config.POWERS[b.id][1]
			local pwrRow = Instance.new("Frame")
			pwrRow.Name = "RecPower"
			pwrRow.BackgroundTransparency = 1
			pwrRow.Position = scale(0.08, 0.814)
			pwrRow.Size = scale(0.84, 0.056)
			pwrRow.ZIndex = 9
			pwrRow.Parent = stage
			local pIc = Theme.icon("Ic", Icons.Power, scale(0.18, 0.5), scale(0.14, 0.86), pwrRow, true)
			pIc.AnchorPoint = Vector2.new(0, 0.5)
			pIc.ZIndex = 9
			Theme.text("Val", `{shortNum(recPwr)}+`, C.GoldLight, scale(0.35, 0.06), scale(0.55, 0.88), pwrRow, {
				align = left,
				strokeThickness = 1.3,
				zIndex = 9,
			})

			-- 3 Hand-Pixelled 9-Slice Difficulty Mastery Pips (N = Emerald, H = Ember, NM = Crimson)
			local pipW = 0.258
			local pipGap = 0.024
			local pipStart = (1 - (pipW * 3 + pipGap * 2)) * 0.5
			for t = 1, 3 do
				local tOpen = Rules.open(data.raids, b.id, t)
				local cleared = highest >= t
				local sliceId = if cleared or tOpen then TIER_PIP_SLICES[t] else Icons.Slices.Buttons.Slate
				local tint = if cleared
					then C.White
					elseif tOpen then Color3.fromRGB(178, 188, 208)
					else Color3.fromRGB(136, 142, 162)
				local pipText = if cleared then C.White elseif tOpen then C.OffWhite else C.Muted
				local pip = Chrome.slicePill(
					stage,
					`Tier{t}`,
					pipStart + (t - 1) * (pipW + pipGap),
					0.876,
					pipW,
					0.084,
					9,
					sliceId,
					tint
				)
				Theme.text("Lbl", TIER_SHORT[t], pipText, scale(0.06, 0.06), scale(0.88, 0.72), pip, {
					strokeThickness = 1.5,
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
				lockShade.Parent = stage

				local lockIc = Theme.icon("Lock", Icons.Lock, scale(0.5, 0.42), scale(0.28, 0.24), lockShade, true)
				lockIc.AnchorPoint = Vector2.new(0.5, 0.5)
				lockIc.ZIndex = 10

				local prevBoss = Defs.BOSSES[i - 1]
				local reqPill = Chrome.plaque(lockShade, "Req", 0.08, 0.58, 0.84, 0.145, 10, C.Gold)
				Theme.text(
					"Text",
					if prevBoss then `CLEAR RAID {styleOf(prevBoss.id).roman}` else "LOCKED",
					C.GoldLight,
					scale(0.10, 0.12),
					scale(0.84, 0.76),
					reqPill,
					{ strokeThickness = 1.4, zIndex = 11 }
				)
			end

			posterBtn.Activated:Connect(function()
				if pending then
					return
				end
				Sound.play("ui_click")
				pick(b)
				showBossPage()
			end)
		end

		-- Riveted Tactical Steel Bottom Utility Bar: RAIDS WON | YOUR POWER | FIND PARTY
		local bar = Chrome.plate(root, "HubBar", 0.008, 0.872, 0.984, 0.114, 5, {
			sliceScale = 0.64,
			insetX = 10,
			insetY = 6,
		})

		local trophy =
			Theme.icon("Trophy", Icons.MoreMenu.Leaderboard, scale(0.012, 0.5), scale(0.045, 0.72), bar, true)
		trophy.AnchorPoint = Vector2.new(0, 0.5)
		trophy.ZIndex = 7
		Theme.text(
			"Wins",
			`RAIDS WON: {commas(data.raids.won)}`,
			C.GoldLight,
			scale(0.060, 0.14),
			scale(0.26, 0.72),
			bar,
			{
				align = left,
				strokeThickness = 1.6,
				zIndex = 7,
			}
		)

		local pwrIc = Theme.icon("PwrIc", Icons.Power, scale(0.35, 0.5), scale(0.042, 0.68), bar, true)
		pwrIc.AnchorPoint = Vector2.new(0, 0.5)
		pwrIc.ZIndex = 7
		local hubPower = Theme.text("HubPower", "", C.CyanLight, scale(0.396, 0.14), scale(0.28, 0.72), bar, {
			align = left,
			strokeThickness = 1.6,
			zIndex = 7,
		})
		local function syncHubPower(current: View)
			local pwr = HeroStats.teamPower(activeTeam(current), current.heroes, bonuses(current))
			hubPower.Text = `TEAM: {shortNum(pwr)}`
		end
		syncHubPower(data)
		updatePower = syncHubPower

		button(bar, "FindParty", "FIND PARTY", 0.748, 0.08, 0.244, 0.84, COOP_PALETTE, function()
			if pending then
				return
			end
			parties = nil
			navigate("Browse")
			send("List")
		end)
	end

	-- An event boss's countdown: a plaque in his arena, ticking. The room is drawn again as the event ends, so
	-- its buttons close with it.
	local function endsIn(arena: Frame, event: string, accent: Color3)
		local pill = Chrome.plaque(arena, "EndsIn", 0.400, 0.170, 0.552, 0.072, 9, accent)
		local label = Theme.text("Text", "", C.White, scale(0.07, 0.12), scale(0.88, 0.76), pill, {
			strokeThickness = 1.4,
			zIndex = 10,
		})
		local function show(): boolean
			local seconds = EventClock.left(event)
			label.Text = if seconds > 0 then `ENDS IN {EventClock.text(seconds)}` else "THE EVENT IS OVER"
			return seconds > 0
		end
		if show() then
			task.spawn(function()
				repeat
					task.wait(0.5)
				until not label.Parent or not show()
				if label.Parent and not pending then
					render()
				end
			end)
		end
	end

	-- The refill's button text, and what it does. Where it can't be sold it isn't shown.
	local function refillText(): string
		return `+{EventOffers.REFILL.fights} FIGHTS  R$ {commas(callbacks.refillPrice())}`
	end
	local function refill()
		if not pending then
			callbacks.refill()
		end
	end

	-- SUPER LUCK's fights left, over the arena's dock, with the refill beside them; with none left, when the next
	-- ones come (the refill is the big button then). The page is drawn again when the day brings them.
	local function luckStrip(arena: Frame, data: View, accent: Color3)
		local fights = Rules.luckLeft(data.raids)
		local sold = fights > 0 and not callbacks.refillBlocked()
		local wide = if sold then 0.374 else 0.674
		local plaque = Chrome.plaque(arena, "LuckLeft", 0.274, 0.866, wide, 0.096, 9, accent)
		local label = Theme.text("Text", "", C.White, scale(0.08, 0.14), scale(0.87, 0.72), plaque, {
			strokeThickness = 1.4,
			zIndex = 10,
		})
		if fights > 0 then
			label.Text = `{fights} FIGHT{if fights == 1 then "" else "S"} LEFT`
			rainbowText(label)
		end
		if sold then
			-- Roblox's own prompt shows how many and the price (owner, 2026-12-25).
			button(arena, "RefillBtn", "GET MORE", 0.660, 0.866, 0.288, 0.096, SHOP_PALETTE, refill)
		end
		task.spawn(function()
			while label.Parent do
				if fights == 0 then
					label.Text = `NEXT IN {EventClock.text(Rules.luckResets())}`
				end
				task.wait(0.5)
				if label.Parent and Rules.luckLeft(data.raids) ~= fights and not pending then
					render()
				end
			end
		end)
	end

	-- What a win pays in Doom Tokens and how much of the day's most it has paid, over the dock.
	local function tokenStrip(arena: Frame, now: Data.DoomView)
		local plaque = Chrome.plaque(arena, "TokensToday", 0.052, 0.762, 0.896, 0.086, 9, C.Emerald)
		local token = Theme.icon("Token", Icons.Doom.Token, scale(0.06, 0.5), scale(0.12, 0.86), plaque, true)
		token.AnchorPoint = Vector2.new(0, 0.5)
		token.ZIndex = 10
		Theme.text(
			"Win",
			`+{DoomTokens.WIN[tier]} A WIN`,
			C.EmeraldLight,
			scale(0.17, 0.14),
			scale(0.32, 0.72),
			plaque,
			{
				align = left,
				strokeThickness = 1.4,
				zIndex = 10,
			}
		)
		tokensToday = Theme.text("Today", "", C.OffWhite, scale(0.5, 0.17), scale(0.45, 0.66), plaque, {
			align = right,
			strokeThickness = 1.3,
			zIndex = 10,
		})
		tokensToday.Text = `TODAY {DoomPages.winsToday(now)}`
	end

	-- The hero an event boss drops, across the top of his drops. A tap shows the hero.
	local function heroDrop(dropsBox: Frame, heroId: string)
		local rarity = Heroes[heroId].rarity
		local odds = `1 IN {commas(math.round(1 / Rules.heroChance(boss, tier)))}`
		local btn = Instance.new("TextButton")
		btn.Name = "HeroDrop"
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BackgroundTransparency = 1
		btn.BorderSizePixel = 0
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = scale(0.5, 0.285)
		btn.Size = scale(0.976, 0.345)
		btn.ZIndex = 7
		btn.Parent = dropsBox
		local plate = Chrome.rarityTile(btn, "RarityTile", 0, 0, 1, 1, 7, rarity, true).plate

		-- His arena's gold behind him, and his picture standing on the plate's edge.
		local rays = Instance.new("ImageLabel")
		rays.Name = "Rays"
		rays.BackgroundTransparency = 1
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Position = scale(0.15, 0.5)
		rays.Size = scale(0.42, 2.1)
		rays.Image = bossVfxImage(boss.id, "starburst")
		rays.ImageTransparency = 0.45
		rays.ScaleType = Enum.ScaleType.Fit
		rays.ResampleMode = Enum.ResamplerMode.Pixelated
		rays.ZIndex = 10
		rays.Parent = plate
		registerSpinner(rays, 10)
		local art = Theme.icon("Hero", "", scale(0.15, 1.10), scale(0.27, 1.16), plate, false)
		art.AnchorPoint = Vector2.new(0.5, 1)
		art.ZIndex = 11
		Kit.showArt(art, heroId, true, true)

		local badge = Theme.rarityBadge({
			name = "RarityBadge",
			position = scale(0.305, 0.12),
			size = scale(0.20, 0.24),
			parent = plate,
			cornerPixels = 0,
			strokeThickness = 1.6,
			textStrokeThickness = 1.5,
			zIndex = 11,
		})
		Theme.setRarityBadge(badge, rarity)
		Theme.text(
			"HeroName",
			string.upper(HeroStats.displayName(heroId)),
			C.GoldLight,
			scale(0.305, 0.40),
			scale(0.36, 0.30),
			plate,
			{ align = left, strokeThickness = 2.2, zIndex = 11 }
		)
		local lucky = tier == LUCK
		local kind = Theme.text(
			"HeroKind",
			if lucky then `{Config.LUCK.TIMES}X LUCK` else "THE HERO HIMSELF",
			C.OffWhite,
			scale(0.305, if lucky then 0.70 else 0.73),
			scale(0.36, if lucky then 0.24 else 0.17),
			plate,
			{ align = left, strokeThickness = if lucky then 1.8 else 1.2, zIndex = 11 }
		)
		local oddsLabel = Theme.text("HeroOdds", odds, C.White, scale(0.685, 0.24), scale(0.295, 0.34), plate, {
			align = right,
			strokeThickness = 2,
			zIndex = 11,
		})
		if lucky then
			rainbowText(kind)
			rainbowText(oddsLabel)
		end
		Theme.text("HeroPer", "A WIN", C.OffWhite, scale(0.685, 0.60), scale(0.295, 0.17), plate, {
			align = right,
			strokeThickness = 1.2,
			zIndex = 11,
		})

		btn.MouseEnter:Connect(function()
			Sound.play("ui_hover")
		end)
		btn.Activated:Connect(function()
			Sound.play("ui_click")
			local preview = heroPreview or HeroPreview.create(layer)
			heroPreview = preview
			HeroPreview.open(preview, heroId, odds)
		end)
	end

	-- =========================================================================
	-- SCREEN 2: BOSS WAR ROOM (Full Showcase + 5 Shimmering Drops + BR/BL/FR/FL Squad)
	-- =========================================================================
	local function renderBossRoom(data: View)
		local st = styleOf(boss.id)
		local rungIdx = Defs.rung[boss.id] or 1

		-- LEFT STAGE (0.008 .. 0.444): Full-height Boss Arena Showcase in Hand-Pixelled Boss Armor Frame
		local arenaFrame = Chrome.armorFrame({
			parent = root,
			name = "Arena",
			position = scale(0.008, 0.015),
			size = scale(0.436, 0.970),
			sliceId = Chrome.bossFrameId(boss.id),
			sliceScale = 0.92,
			insetPixels = 10,
			zIndex = 5,
			overlayZ = 14,
		})
		local arena = arenaFrame.stage

		local bg = UI.image(arena, "Map", Sheets.backgrounds[boss.background].image, 0, 0, 1, 1)
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageColor3 = st.tint
		bg.ZIndex = 6

		local fade = Instance.new("Frame")
		fade.Name = "Fade"
		fade.BackgroundColor3 = C.Track
		fade.BorderSizePixel = 0
		fade.Position = scale(0, 0.52)
		fade.Size = scale(1, 0.48)
		fade.ZIndex = 7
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
		vfx.ZIndex = 7
		vfx.Parent = arena
		registerSpinner(vfx, st.spinSpeed)

		local pose = UI.image(arena, "Boss", "", 0.5, 0.50, 0.78, 0.58)
		pose.AnchorPoint = Vector2.new(0.5, 0.5)
		applyStillBoss(pose, boss.id)
		pose.ZIndex = 8

		-- Top Centered Boss Identity
		Theme.text("Name", string.upper(boss.name), st.light, scale(0.04, 0.022), scale(0.92, 0.095), arena, {
			strokeThickness = 2.4,
			zIndex = 9,
		})
		Theme.text("Title", boss.title, C.OffWhite, scale(0.04, 0.114), scale(0.92, 0.044), arena, {
			strokeThickness = 1.4,
			zIndex = 9,
		})

		-- Embossed Metallic Level + Origin Plaque below subtitle
		local lvPill = Chrome.plaque(arena, "LevelPill", 0.048, 0.170, 0.335, 0.072, 9, st.accent)
		local origIc =
			Theme.icon("Origin", Icons.Origins[boss.origin] or "", scale(0.13, 0.5), scale(0.24, 0.72), lvPill, true)
		origIc.AnchorPoint = Vector2.new(0, 0.5)
		origIc.ZIndex = 10
		Theme.text(
			"Lv",
			`LV {Config.LEVELS[boss.id][tier]}`,
			C.GoldLight,
			scale(0.40, 0.12),
			scale(0.54, 0.76),
			lvPill,
			{
				align = left,
				strokeThickness = 1.4,
				zIndex = 10,
			}
		)

		-- Bottom Dock inside Arena: [INTEL] on left | [< RAID I >] boss cycle on right. An event's boss has INTEL
		-- alone, or on SUPER LUCK beside the fights left and [GET MORE].
		local intelW = if boss.event == nil then 0.326 elseif tier == LUCK then 0.210 else 0.896
		button(arena, "IntelBtn", "INTEL", 0.052, 0.866, intelW, 0.096, P.SpeedNormal, function()
			openIntelPopup(boss)
		end)
		if boss.event then
			endsIn(arena, boss.event, st.accent)
			if tier == LUCK then
				luckStrip(arena, data, st.accent)
			end
			if data.doom and boss.id == DoomTokens.BOSS then
				tokenStrip(arena, data.doom)
			end
		else
			local function stepBoss(delta: number)
				if pending then
					return
				end
				pick(Defs.BOSSES[(rungIdx - 1 + delta) % #Defs.BOSSES + 1])
				showBossPage()
			end
			button(arena, "PrevBoss", "<", 0.448, 0.866, 0.112, 0.096, Theme.BUTTONS.Cobalt, function()
				stepBoss(-1)
			end)
			local rungBox = Chrome.plaque(arena, "RungPill", 0.570, 0.866, 0.256, 0.096, 9, st.accent)
			Theme.text("Text", `RAID {st.roman}`, st.light, scale(0.14, 0.12), scale(0.80, 0.76), rungBox, {
				strokeThickness = 1.5,
				zIndex = 10,
			})
			button(arena, "NextBoss", ">", 0.836, 0.866, 0.112, 0.096, Theme.BUTTONS.Cobalt, function()
				stepBoss(1)
			end)
		end

		-- =====================================================================
		-- RIGHT COMMAND CONSOLE (0.458 .. 0.992)
		-- =====================================================================
		local rx, rw = 0.458, 0.534

		-- Row 1: 3 Tactile Difficulty Tabs (NORMAL | HARD | NIGHTMARE), and an event boss's SUPER LUCK
		local tiers = Rules.tiers(boss)
		local tabGap = if #tiers > 3 then 0.008 else 0.014
		local tabW = (rw - tabGap * (#tiers - 1)) / #tiers
		for t, diffName in tiers do
			-- SUPER LUCK is never locked: with no fights left it's where the next ones are.
			local tOpen = t == LUCK or Rules.open(data.raids, boss.id, t)
			local isSel = tier == t
			-- SUPER LUCK is always near-black (owner, 2026-12-25); the rainbow outline says it's chosen.
			local pal = if t == LUCK then Theme.BUTTONS.Black else Theme.difficultyButton(t, isSel, tOpen)
			local tabBtn = button(
				root,
				`TierTab{t}`,
				string.upper(diffName),
				rx + (t - 1) * (tabW + tabGap),
				0.015,
				tabW,
				0.110,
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
				local lock = Theme.icon("Lock", Icons.Lock, scale(0.06, 0.46), scale(0.16, 0.50), tabBtn.root, true)
				lock.AnchorPoint = Vector2.new(0, 0.5)
				lock.ZIndex = 12
				tabBtn.label.Position = scale(0.24, 0.12)
				tabBtn.label.Size = scale(0.70, 0.64)
			end
			if t == LUCK then
				rainbowText(tabBtn.label)
				local edge = RainbowEdge.create(tabBtn.face)
				edge.rim.Enabled = isSel
				for _, gradient in edge.gradients do
					table.insert(rainbows, gradient)
				end
			end
		end

		-- Row 2: Riveted Steel Telemetry Slab with Active Team Power Matchup & 4 Currency Wells
		local telemetry = Chrome.plate(root, "Telemetry", rx, 0.140, rw, 0.126, 5, {
			sliceScale = 0.58,
			insetX = 8,
			insetY = 6,
		})

		local target = Config.POWERS[boss.id][tier]
		local pwrBox, pwrBar = Chrome.tray(telemetry, "PowerMatch", 0.006, 0.08, 0.354, 0.84, 7, C.Gold)
		local pwrIcon = Theme.icon("Ic", Icons.Power, scale(0.085, 0.5), scale(0.17, 0.72), pwrBox, true)
		pwrIcon.AnchorPoint = Vector2.new(0, 0.5)
		pwrIcon.ZIndex = 8
		local pwrText = Theme.text("Val", "", C.White, scale(0.265, 0.10), scale(0.70, 0.80), pwrBox, {
			align = left,
			strokeThickness = 1.4,
			zIndex = 8,
		})

		local function refreshPower(current: View)
			local myPwr = HeroStats.teamPower(activeTeam(current), current.heroes, bonuses(current))
			local ready = myPwr >= target
			pwrText.Text = `{shortNum(myPwr)} / {shortNum(target)}`
			pwrText.TextColor3 = if ready then C.EmeraldLight else C.GoldLight
			if pwrBar then
				pwrBar.BackgroundColor3 = if ready then C.Emerald else C.Gold
			end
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
			{ icon = Icons.Ore, val = tostring(Passes.ore(data, pay.ore)), color = C.OffWhite },
			{ icon = Icons.Emblem, val = tostring(pay.tokens), color = C.PurpleLight },
		}
		local curAreaX = 0.370
		local curGap = 0.011
		local curW = (0.624 - curGap * 3) / 4
		for i, cur in curSpecs do
			local chip = Chrome.tray(telemetry, `Cur{i}`, curAreaX + (i - 1) * (curW + curGap), 0.08, curW, 0.84, 7)
			local ic = Theme.icon("Ic", cur.icon, scale(0.07, 0.5), scale(0.38, 0.72), chip, true)
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.ZIndex = 8
			Theme.text("Val", cur.val, cur.color, scale(0.46, 0.10), scale(0.50, 0.80), chip, {
				align = left,
				strokeThickness = 1.3,
				zIndex = 8,
			})
		end

		-- Row 3: Expanded 3+2 Boss Drops Vault (Top 3 standard drops + Bottom 2 featured Chase drops!)
		local dropsBox = Chrome.plate(root, "DropsBox", rx, 0.282, rw, 0.546, 5, {
			sliceScale = 0.68,
			insetX = 10,
			insetY = 8,
		})
		Theme.text("DropHead", "BOSS DROPS", C.GoldLight, scale(0.012, 0.008), scale(0.42, 0.095), dropsBox, {
			align = left,
			strokeThickness = 1.6,
			zIndex = 7,
		})
		Theme.text(
			"DropHint",
			if boss.dropHero then "TAP A DROP FOR INFO" else "TAP GEAR FOR INFO",
			C.Muted,
			scale(0.48, 0.014),
			scale(0.508, 0.082),
			dropsBox,
			{
				align = right,
				strokeThickness = 1.2,
				zIndex = 7,
			}
		)

		local chances = Rules.dropChances(boss, tier)
		local orderedDrops = sortedDrops(boss)
		local itemCount = #orderedDrops
		-- With a hero over them, all the gear goes in one row under it.
		local dropHero = boss.dropHero
		if dropHero then
			heroDrop(dropsBox, dropHero)
		end
		local topCount = if dropHero then itemCount else math.min(3, itemCount)
		local botCount = math.max(0, itemCount - topCount)

		local function wireDropCard(btn: TextButton, id: string, odds: number, hoverAmt: number)
			local hScale = Instance.new("UIScale")
			hScale.Scale = 1
			hScale.Parent = btn
			btn.MouseEnter:Connect(function()
				TweenService:Create(hScale, TweenInfo.new(0.10, Enum.EasingStyle.Quad), { Scale = hoverAmt }):Play()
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

		-- Top Row: Items 1..topCount (3 tall showcase cards with big pixel art, name & drop odds)
		local topGap = 0.020
		local topW = (0.976 - topGap * math.max(0, topCount - 1)) / math.max(1, topCount)
		local topRowH = if dropHero then 0.505 elseif botCount > 0 then 0.415 else 0.840
		local topRowCy = if dropHero then 0.732 elseif botCount > 0 then 0.332 else 0.545
		for i = 1, topCount do
			local item = orderedDrops[i]
			local id = item.id
			local def = Gear[id]
			local rarity = if def then def.rarity else "Legendary"
			local rColor = C.Rarity[rarity] or C.OffWhite
			local odds = Passes.dropChance(data, chances[id] or 0)
			local cx = 0.012 + (i - 1) * (topW + topGap) + topW * 0.5

			local btn = Instance.new("TextButton")
			btn.Name = `Drop{i}`
			btn.Text = ""
			btn.AutoButtonColor = false
			btn.BackgroundTransparency = 1
			btn.AnchorPoint = Vector2.new(0.5, 0.5)
			btn.Position = scale(cx, topRowCy)
			btn.Size = scale(topW, topRowH)
			btn.BorderSizePixel = 0
			btn.ZIndex = 7
			btn.Parent = dropsBox

			local tile = Chrome.rarityTile(btn, "RarityTile", 0, 0, 1, 1, 7, rarity, false)
			local icon = Instance.new("ImageLabel")
			icon.Name = "Icon"
			icon.BackgroundTransparency = 1
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = scale(0.5, if dropHero then 0.28 else 0.33)
			icon.Size = scale(0.76, if dropHero then 0.48 else 0.54)
			icon.ScaleType = Enum.ScaleType.Fit
			icon.ResampleMode = Enum.ResamplerMode.Pixelated
			icon.ZIndex = 10
			icon.Parent = tile.plate
			local asp = Instance.new("UIAspectRatioConstraint")
			asp.AspectRatio = 1
			asp.Parent = icon
			Kit.showGear(icon, id)

			local itemName = Theme.text(
				"ItemName",
				if def then string.upper(def.name) else string.upper(id),
				rColor:Lerp(C.White, 0.32),
				scale(0.05, if dropHero then 0.53 else 0.60),
				scale(0.90, if dropHero then 0.22 else 0.145),
				tile.plate,
				{ strokeThickness = 1.4, zIndex = 11 }
			)
			itemName.TextWrapped = dropHero ~= nil

			local strip = Instance.new("Frame")
			strip.Name = "OddsStrip"
			strip.BackgroundColor3 = C.Ink
			strip.BackgroundTransparency = 0.18
			strip.BorderSizePixel = 0
			strip.Position = scale(0, 0.77)
			strip.Size = scale(1, 0.23)
			strip.ZIndex = 11
			strip.Parent = tile.plate
			Theme.text("Odds", percent(odds), rColor:Lerp(C.White, 0.30), scale(0.04, 0.06), scale(0.92, 0.88), strip, {
				strokeThickness = 1.4,
				zIndex = 12,
			})

			wireDropCard(btn, id, odds, 1.045)
		end

		-- Bottom Row: Chase Drops (Items 4..5 — wide horizontal holographic feature cards!)
		if botCount > 0 then
			local botGap = 0.022
			local botW = (0.976 - botGap * math.max(0, botCount - 1)) / botCount
			for j = 1, botCount do
				local i = topCount + j
				local item = orderedDrops[i]
				local id = item.id
				local def = Gear[id]
				local rarity = if def then def.rarity else "Secret"
				local rColor = C.Rarity[rarity] or C.OffWhite
				local odds = Passes.dropChance(data, chances[id] or 0)
				local cx = 0.012 + (j - 1) * (botW + botGap) + botW * 0.5

				local btn = Instance.new("TextButton")
				btn.Name = `Drop{i}`
				btn.Text = ""
				btn.AutoButtonColor = false
				btn.BackgroundTransparency = 1
				btn.AnchorPoint = Vector2.new(0.5, 0.5)
				btn.Position = scale(cx, 0.772)
				btn.Size = scale(botW, 0.422)
				btn.BorderSizePixel = 0
				btn.ZIndex = 7
				btn.Parent = dropsBox

				local tile = Chrome.rarityTile(btn, "RarityTile", 0, 0, 1, 1, 7, rarity, false)
				local icon = Instance.new("ImageLabel")
				icon.Name = "Icon"
				icon.BackgroundTransparency = 1
				icon.AnchorPoint = Vector2.new(0, 0.5)
				icon.Position = scale(0.04, 0.50)
				icon.Size = scale(0.36, 0.80)
				icon.ScaleType = Enum.ScaleType.Fit
				icon.ResampleMode = Enum.ResamplerMode.Pixelated
				icon.ZIndex = 10
				icon.Parent = tile.plate
				local asp = Instance.new("UIAspectRatioConstraint")
				asp.AspectRatio = 1
				asp.Parent = icon
				Kit.showGear(icon, id)

				local rBadge = Theme.rarityBadge({
					name = "RarityBadge",
					position = scale(0.42, 0.09),
					size = scale(0.53, 0.23),
					parent = tile.plate,
					cornerPixels = 0,
					strokeThickness = 1.6,
					textStrokeThickness = 1.5,
					zIndex = 11,
				})
				Theme.setRarityBadge(rBadge, rarity)

				Theme.text(
					"ItemName",
					if def then string.upper(def.name) else string.upper(id),
					rColor:Lerp(C.White, 0.35),
					scale(0.42, 0.36),
					scale(0.53, 0.26),
					tile.plate,
					{ strokeThickness = 1.6, zIndex = 11 }
				)

				local strip = Instance.new("Frame")
				strip.Name = "OddsStrip"
				strip.BackgroundColor3 = C.Ink
				strip.BackgroundTransparency = 0.22
				strip.BorderSizePixel = 0
				strip.Position = scale(0.42, 0.68)
				strip.Size = scale(0.53, 0.23)
				strip.ZIndex = 11
				strip.Parent = tile.plate
				Theme.stroke(strip, C.Ink, 1.4)
				Theme.text(
					"Odds",
					percent(odds),
					rColor:Lerp(C.White, 0.32),
					scale(0.06, 0.08),
					scale(0.88, 0.84),
					strip,
					{ strokeThickness = 1.4, zIndex = 12 }
				)

				wireDropCard(btn, id, odds, 1.035)
			end
		end

		-- Row 4: Action Dock (show floating toast only when notice is active)
		local open, reason = Rules.open(data.raids, boss.id, tier)
		if notice ~= "" then
			local toastBox =
				Chrome.alertPlate(root, "NoticeToast", 0.14, 0.44, 0.72, 0.12, Icons.Slices.Panels.Crimson, 28)
			Theme.text("Msg", notice, C.GoldLight, scale(0.03, 0.08), scale(0.94, 0.84), toastBox, {
				strokeThickness = 2,
				zIndex = 30,
			})
		end

		-- SUPER LUCK is solo only, so AUTO and PLAY SOLO share its row.
		local btnY, btnH = 0.846, 0.138
		local bGap = 0.011
		local wCreate = 0.122
		local wFind = 0.100
		local wAuto = if tier == LUCK then 0.200 else 0.144
		local autoX = if tier == LUCK then rx else rx + wCreate + wFind + bGap * 2
		local soloX = autoX + wAuto + bGap
		local wSolo = rx + rw - soloX

		if tier ~= LUCK then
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
					send("Create", boss.id, Rules.tierName(tier))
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
		end
		autoButton(autoX, btnY, wAuto, btnH)
		-- With no SUPER LUCK fights left the refill stands here, unless the event is over or it can't be sold.
		local eventOver = boss.event ~= nil and not EventClock.on(boss.event)
		local spent = tier == LUCK and not open and not eventOver
		if spent and not callbacks.refillBlocked() then
			button(root, "Refill", refillText(), soloX, btnY, wSolo, btnH, SHOP_PALETTE, refill)
			return
		end
		button(
			root,
			"PlaySolo",
			if not open
				then (if eventOver then "EVENT OVER" elseif spent then "NO FIGHTS LEFT" else "LOCKED")
				elseif pending then "STARTING..."
				else "PLAY SOLO",
			soloX,
			btnY,
			wSolo,
			btnH,
			if open and #activeTeam(data) > 0 then FIGHT_PALETTE else P.AutoOff,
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
			local warnBox = Chrome.alertPlate(root, "WarnBox", 0.08, 0.115, 0.84, 0.465, Icons.Slices.Panels.Crimson, 6)
			local size = scale(0.455, 0.72)
			ResultKit.tile(
				warnBox,
				"ForfeitLoot",
				scale(0.03, 0.14),
				size,
				Icons.Bag,
				"THIS RAID'S LOOT",
				"LOST",
				C.CrimsonLight
			)
			ResultKit.tile(
				warnBox,
				"FightOn",
				scale(0.515, 0.14),
				size,
				Icons.Play,
				"YOUR HEROES",
				"FIGHT ON AUTO",
				C.GoldLight
			)
			button(root, "Stay", "KEEP FIGHTING", 0.105, 0.651, 0.378, 0.186, P.SpeedNormal, hide)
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

	local function setup(id: string, index: number)
		if party or pending or not result then
			return
		end
		callbacks.leave()
		result = nil
		deadline = 0
		notice = ""
		boss = Defs.byId[id]
		tier = index
		showBossPage()
	end

	-- SUPER LUCK fights bought on a result, or back with a new day: its buttons follow, and AUTO's NO FIGHTS LEFT
	-- goes.
	local function refreshLuck()
		if result and result.luckLeft and view and modal.shade.Visible and not pending then
			local fights = Rules.luckLeft(view.raids)
			if fights ~= result.luckLeft then
				result.luckLeft = fights
				notice = ""
				render()
			end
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
		-- SUPER LUCK: how many are left after this one, unless something needs saying first.
		local fights: number? = r.luckLeft
		if fights and r.won and not held and notice == "" then
			message = if fights > 0
				then `{fights} SUPER LUCK FIGHT{if fights == 1 then "" else "S"} LEFT`
				else `NEXT SUPER LUCK FIGHTS IN {EventClock.text(Rules.luckResets())}`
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
							setup(parts[1], Rules.difficultyIndex(parts[2]) or 1)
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
					if repeating then P.Leave elseif p.autoRaid then P.AutoOn else P.AutoOff,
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
			button(root, "Change", "VIEW BOSS", 0.196, 0.822, 0.215, 0.156, P.SpeedNormal, function()
				setup(boss.id, tier)
			end)
			autoButton(0.426, 0.822, 0.218, 0.156)
			local buy = fights == 0 and not callbacks.refillBlocked()
			local b = button(
				root,
				"Again",
				if buy then refillText() elseif r.won then "PLAY AGAIN" else "RETRY",
				0.66,
				0.822,
				0.33,
				0.156,
				if repeating then P.Leave elseif buy then SHOP_PALETTE else P.AutoOn,
				if repeating
					then function()
						callbacks.auto(false)
					end
					elseif buy then refill
					else fight
			)
			if repeating then
				countdown = b.label
			end
			if fights == 0 then
				task.spawn(function()
					while b.root.Parent do
						task.wait(0.5)
						if b.root.Parent then
							refreshLuck()
						end
					end
				end)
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
		table.clear(rainbows)
		root:ClearAllChildren()
		updatePower = nil
		countdown = nil
		local data = view
		-- The event's tabs, over its boss and its own pages; everything else has the whole window.
		if DoomPages.PAGES[page] and (not data or not data.doom) then
			page = "Boss"
		end
		local tabbed = data ~= nil
			and data.doom ~= nil
			and boss.event == DoomTokens.EVENT
			and not result
			and not party
			and (page == "Boss" or DoomPages.PAGES[page] ~= nil)
		root.Position = scale(0, if tabbed then DoomPages.ROW else 0)
		root.Size = scale(1, if tabbed then 1 - DoomPages.ROW else 1)
		if tabbed and data then
			doom.show(page, data)
			if page ~= "Boss" then
				modal.titleLabel.Text = DoomPages.PAGES[page]
				return
			end
		else
			doom.hide()
		end
		if result then
			local mode = if boss.event then "EVENT" else "RAID"
			modal.titleLabel.Text = if result.won then `{mode} VICTORY` else `{mode} DEFEAT`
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
		elseif page == "Boss" then
			modal.titleLabel.Text = string.upper(boss.name)
			renderBossRoom(data)
		else
			modal.titleLabel.Text = "RAIDS"
			renderHub(data)
		end
	end

	-- The window with a raid's result, and when the next one starts (0 if none does).
	local function showResult(value: any, again: number, said: string)
		waiting = nil
		result = value
		boss = Defs.byId[value.boss]
		tier = Rules.difficultyIndex(value.difficulty) or 1
		pending = false
		deadline = again
		notice = said
		UI.show(modal)
		render()
	end

	local function release()
		local held = waiting
		if held and (not held.again or os.clock() > held.again + LATE) then
			showResult(held.result, 0, held.notice)
		end
	end

	local function open(eventBoss: string?)
		local held = waiting
		if held and party then
			showResult(held.result, held.again or 0, held.notice)
			return
		end
		UI.show(modal)
		if party then
			navigate("Party")
			return
		end
		local target = if eventBoss then Defs.byId[eventBoss] else nil
		if target then
			pick(target)
			showBossPage()
		else
			boss = Defs.BOSSES[1]
			showHubPage()
		end
	end

	local function data(nextView: View)
		local previous = view
		view = nextView
		auto = nextView.raids.auto
		refreshLuck()
		doom.update(nextView)
		if DoomPages.PAGES[page] and not nextView.doom and modal.shade.Visible then
			-- The event ended under the player.
			render()
			return
		end
		if not modal.shade.Visible or (page ~= "Hub" and page ~= "Boss") or result or pending then
			return
		end
		if
			previous
			and updatePower
			and previous.raids.won == nextView.raids.won
			and previous.raids.auto == auto
			and Rules.luckLeft(previous.raids) == Rules.luckLeft(nextView.raids)
			and #previous.gear == #nextView.gear
			and #previous.raids.pending == #nextView.raids.pending
			and (#activeTeam(previous) > 0) == (#activeTeam(nextView) > 0)
			and (previous.doom ~= nil) == (nextView.doom ~= nil)
		then
			local same = true
			for _, b in Defs.byId do
				if previous.raids.highest[b.id] ~= nextView.raids.highest[b.id] then
					same = false
					break
				end
			end
			if same then
				updatePower(nextView)
				if nextView.doom and tokensToday and tokensToday.Parent then
					tokensToday.Text = `TODAY {DoomPages.winsToday(nextView.doom)}`
				end
				return
			end
		end
		render()
	end

	local function loaded(isRaid: boolean)
		-- AUTO RAID's next raid started behind the player's menu, which can be this window's own pages.
		local behind = waiting ~= nil
		waiting = nil
		if isRaid then
			dismiss()
		end
		if (isRaid and not behind) or result or pending then
			hide()
		end
	end

	local function event(kind: string, value: any)
		if kind == "RaidParty" then
			local before = party
			party = if value then value else nil
			local current = party
			local chosen = if current then Panel.spot(current, slot) else nil
			if waiting and (not current or current.phase == "Lobby") then
				waiting = nil
			end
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
					if before and before.phase == "Result" and not modal.shade.Visible then
						-- The party's AUTO goes on: a menu the player has open stays.
						hide()
					elseif not before or before.phase ~= "Fighting" then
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
			-- A hero he dropped always shows. In a party this window is the party's, so it doesn't count as a menu.
			local repeats = if party then party.autoRaid and not modal.shade.Visible else auto and not pending
			if repeats and not value.hero and callbacks.covered() then
				waiting = { result = value, again = nil, notice = "" }
				return
			end
			if party then
				callbacks.focus()
			end
			showResult(value, 0, "")
			if value.hero then
				Sound.play("summon_burst_divine", { force = true })
			end
		elseif kind == "RaidAgain" and waiting then
			waiting.again = os.clock() + value
		elseif kind == "RaidAgain" and result and result.won then
			deadline = os.clock() + value
			render()
		elseif kind == "AutoRaid" then
			auto = value
			if not auto then
				deadline = 0
				if waiting then
					waiting.again = nil
				end
			end
			notice = ""
			render()
		elseif kind == "AutoRaidStopped" and waiting then
			waiting.again = nil
			waiting.notice = value
		elseif kind == "ShopRefused" and DoomPages.PAGES[page] then
			if modal.shade.Visible then
				doom.toast(value, false)
			end
		elseif kind == "ShopRefused" then
			-- Why the refill isn't sold, for a moment.
			if modal.shade.Visible and not pending and not party then
				notice = value
				render()
				task.delay(3, function()
					if notice == value then
						notice = ""
						if not pending then
							render()
						end
					end
				end)
			end
		elseif kind == "RaidRefused" or kind == "AutoRaidStopped" then
			pending = false
			deadline = 0
			notice = value
			render()
		end
	end

	doom = DoomPages.create(modal.content, {
		go = function(nextPage: string)
			if pending then
				-- The tab row lit it already.
				render()
			else
				navigate(nextPage)
			end
		end,
		buyPack = callbacks.buyTokens,
		packPrice = callbacks.tokenPrice,
		skinPrice = callbacks.skinPrice,
		restricted = callbacks.refillBlocked,
	})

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
		waits = function()
			return waiting ~= nil
		end,
		release = release,
	}
end

return Menu
