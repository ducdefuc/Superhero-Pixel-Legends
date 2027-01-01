--!strict
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Features = game:GetService("ReplicatedStorage").Features

local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local BattleArt = require(script.Parent.Parent.Battle.BattleArt)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local GearPreview = require(script.Parent.Parent.UI.GearPreview)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Icons = require(Features.UI.UiIcons)
local Bosses = require(Features.WorldBoss.WorldBossDefinitions)
local Sheets = require(Features.Sprites.SpriteSheets)
local Config = require(Features.WorldBoss.WorldBossConfig)
local Rules = require(Features.WorldBoss.WorldBossRules)
local UI = require(script.Parent.WorldUI)

local C, P = Theme.COLORS, Theme.PALETTES
local scale = UDim2.fromScale
local commas = Kit.withCommas
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right

type State = {
	window: number,
	boss: string,
	hp: number,
	damage: number,
	open: boolean,
	fell: boolean,
	now: number,
	escapesAt: number?,
	endsAt: number,
	you: { damage: number, rank: number?, paid: number? },
	top: { { name: string, userId: number, damage: number } },
}
type Result = { window: number, boss: string, damage: number, total: number, ending: string }
type Callbacks = {
	watch: (boolean, number?) -> (),
	fight: (number) -> (),
	back: () -> (),
	leave: () -> (),
	bags: (() -> ())?,
}
export type Menu = {
	open: () -> (),
	close: () -> (),
	loaded: () -> (),
	state: (State) -> (),
	-- A fight's result. With `hold` (AUTO FIGHT goes on and the player has a menu open) it stays off the screen,
	-- and release shows it once no menu is open any more, if AUTO has stopped. `waits`: whether one is held.
	result: (Result, hold: boolean?) -> (),
	release: () -> (),
	waits: () -> boolean,
	refused: (string) -> (),
	paid: (any) -> (),
	-- The player's 2x DROPS (Passes.dropTimes) and the part of a bag left from their last pay: the bags the menu
	-- promises them are worked out with both, as the server pays them (WorldBossRules.boostedBags).
	dropTimes: (number, number) -> (),
	-- The ore each bag gives this player (Passes.ore: their VIP level counts), for the bag's chips.
	bagOre: (number) -> (),
	-- AUTO FIGHT, for the battle screen's AUTO (BattleView): whether it's on, and turning it on or
	-- off (on, the next fight starts by itself once this one's result is in).
	autoOn: () -> boolean,
	setAuto: (boolean) -> (),
}

type BossPalette = {
	accent: Color3,
	light: Color3,
	deep: Color3,
	sky: Color3,
	vfxKey: string,
	spinSpeed: number,
}

type RarityCard = GearPreview.RarityCard

local BOSS_THEME: { [string]: BossPalette } = {
	Galaxus = {
		accent = Color3.fromRGB(208, 68, 255),
		light = Color3.fromRGB(246, 152, 255),
		deep = Color3.fromRGB(78, 18, 128),
		sky = Color3.fromRGB(168, 96, 232),
		vfxKey = "swirl",
		spinSpeed = 20,
	},
	Infinity = {
		accent = Color3.fromRGB(56, 196, 255),
		light = Color3.fromRGB(152, 240, 255),
		deep = Color3.fromRGB(18, 68, 146),
		sky = Color3.fromRGB(92, 174, 245),
		vfxKey = "portal",
		spinSpeed = -18,
	},
	TheAboveAll = {
		accent = Color3.fromRGB(255, 206, 54),
		light = Color3.fromRGB(255, 244, 168),
		deep = Color3.fromRGB(154, 92, 12),
		sky = Color3.fromRGB(248, 206, 114),
		vfxKey = "sunBurst",
		spinSpeed = 14,
	},
}

local FIGHT_PALETTE = Theme.BUTTONS.Red
local AUTO_PALETTE = Theme.BUTTONS.Cyan
local AUTO_REQUEUE_DELAY = 2.0
-- A held result shows after all if AUTO FIGHT's next fight hasn't started this many seconds after it.
local LATE = 8

local MEDAL_COLORS = {
	C.GoldLight,
	Color3.fromRGB(214, 226, 244),
	Color3.fromRGB(238, 162, 92),
}

local WorldBossMenu = {}

local function clock(seconds: number): string
	local n = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", n // 3600, n // 60 % 60, n % 60)
end

local function short(damage: number): string
	if damage >= 1e9 then
		return string.format("%.1fB", damage / 1e9):gsub("%.0B$", "B")
	elseif damage >= 1e6 then
		return string.format("%.1fM", damage / 1e6):gsub("%.0M$", "M")
	elseif damage >= 1e3 then
		return string.format("%.1fK", damage / 1e3):gsub("%.0K$", "K")
	end
	return tostring(math.round(damage))
end

local function rankText(s: State): string
	if s.you.rank then
		return `#{s.you.rank}`
	end
	if s.you.damage == 0 then
		return "--"
	end
	return if #s.top >= Config.BOARD_SIZE then `{Config.BOARD_SIZE}+` else "..."
end

local function bossPalette(bossId: string): BossPalette
	return BOSS_THEME[bossId] or BOSS_THEME.Galaxus
end

local function bossVfxImage(bossId: string, key: string): string
	local sprite = (Sheets.enemies :: any)[bossId]
	local effects = if sprite then sprite.ultimateEffects else nil
	local entry = if effects then effects[key] else nil
	return if entry then entry.image else ""
end

-- The rarity cards and the item preview are shared with the other drop lists (UI/GearPreview).
local buildRarityCard = GearPreview.rarityCard
local showOnRarityCard = GearPreview.showOnRarityCard

-- =============================================================================
-- TOP 10 REWARDS INFO POPUP (icon-driven tier ladder + damage milestone strip)
-- =============================================================================
local CLOSE_HINT = "TAP OUTSIDE TO CLOSE"

local function buildTop10Popup(parent: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "Top10Shade"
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
	card.Name = "Top10Card"
	card.Text = ""
	card.AutoButtonColor = false
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = scale(0.5, 0.5)
	card.Size = scale(0.56, 0.78)
	card.BackgroundColor3 = C.NavyBottom
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = shade
	Theme.corner(card, 5)
	Theme.gradient(card, C.NavyTop, C.NavyBottom, 90)
	Theme.stroke(card, C.Gold, 2.6)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = card

	local closeBtn = Theme.arcadeButton({
		name = "Close",
		text = "X",
		position = scale(0.878, 0.036),
		size = scale(0.084, 0.086),
		parent = card,
		palette = FIGHT_PALETTE,
		zIndex = 35,
	})

	local trophy =
		Theme.icon("Trophy", Icons.MoreMenu.Leaderboard, scale(0.038, 0.078), scale(0.085, 0.085), card, true)
	trophy.AnchorPoint = Vector2.new(0, 0.5)
	trophy.ZIndex = 33
	Theme.text("Title", "TOP 10 REWARDS", C.GoldLight, scale(0.135, 0.036), scale(0.72, 0.084), card, {
		align = left,
		strokeThickness = 2.2,
		zIndex = 33,
	})

	-- 5 Rank Tier Rows (#1, #2, #3, #4, #5-10) reading live from Config.TOP_EXTRA
	local tiers = {
		{ label = "#1", extra = Config.TOP_EXTRA[1], badge = C.Gold, text = C.GoldLight, fill = C.GoldDeep },
		{
			label = "#2",
			extra = Config.TOP_EXTRA[2],
			badge = Color3.fromRGB(206, 218, 238),
			text = Color3.fromRGB(232, 240, 252),
			fill = C.SteelDeep,
		},
		{
			label = "#3",
			extra = Config.TOP_EXTRA[3],
			badge = Color3.fromRGB(224, 146, 86),
			text = Color3.fromRGB(252, 188, 128),
			fill = Color3.fromRGB(88, 48, 24),
		},
		{ label = "#4", extra = Config.TOP_EXTRA[4], badge = C.Cyan, text = C.CyanLight, fill = C.CyanDeep },
		{
			label = "#5 - #10",
			extra = Config.TOP_EXTRA[5],
			badge = C.Steel,
			text = C.OffWhite,
			fill = C.Track,
		},
	}

	local tierBagIcons: { ImageLabel } = {}
	local tiersBox = UI.box(card, "TiersBox", 0.038, 0.145, 0.924, 0.525, C.SteelDeep, C.Inset)
	tiersBox.ZIndex = 32

	local rowH = 0.172
	local rowGap = 0.020
	local startY = 0.030
	for i, tier in tiers do
		local y = startY + (i - 1) * (rowH + rowGap)
		local row = UI.box(tiersBox, `Tier{i}`, 0.025, y, 0.950, rowH, tier.badge, C.Track)
		row.ZIndex = 33
		Theme.gradient(row, tier.fill:Lerp(C.Track, 0.55), C.Track, 0)

		local rankPill = UI.box(row, "RankPill", 0.022, 0.14, 0.28, 0.72, tier.badge, tier.fill)
		rankPill.ZIndex = 34
		Theme.text("Rank", tier.label, tier.text, scale(0.06, 0.10), scale(0.88, 0.80), rankPill, {
			strokeThickness = 1.6,
			zIndex = 35,
		})

		local bagIc = Theme.icon("Bag", Icons.Bag, scale(0.56, 0.5), scale(0.11, 0.80), row, true)
		bagIc.AnchorPoint = Vector2.new(0, 0.5)
		bagIc.ZIndex = 34
		tierBagIcons[i] = bagIc

		Theme.text("Reward", `+{tier.extra} BAGS`, C.GoldLight, scale(0.68, 0.12), scale(0.295, 0.76), row, {
			align = right,
			strokeThickness = 1.6,
			zIndex = 34,
		})
	end

	-- Bottom Damage Milestones Strip (stacks with Top 10 bonus!)
	local mileBox = UI.box(card, "MilestonesBox", 0.038, 0.692, 0.924, 0.220, C.SteelDeep, C.Inset)
	mileBox.ZIndex = 32
	Theme.text("MileTitle", "DAMAGE MILESTONES", C.CyanLight, scale(0.025, 0.08), scale(0.95, 0.26), mileBox, {
		align = left,
		strokeThickness = 1.4,
		zIndex = 33,
	})
	local stepCount = #Config.BAG_STEPS
	local stepGap = 0.016
	local stepW = (0.95 - stepGap * (stepCount - 1)) / stepCount
	for i, step in Config.BAG_STEPS do
		local x = 0.025 + (i - 1) * (stepW + stepGap)
		local chip = UI.box(mileBox, `Step{i}`, x, 0.39, stepW, 0.52, C.GoldDeep, C.Track)
		chip.ZIndex = 33
		Theme.text("Dmg", short(step.damage), C.OffWhite, scale(0.06, 0.08), scale(0.88, 0.44), chip, {
			strokeThickness = 1.2,
			zIndex = 34,
		})
		Theme.text("Bags", `+{step.bags}`, C.EmeraldLight, scale(0.06, 0.50), scale(0.88, 0.44), chip, {
			strokeThickness = 1.4,
			zIndex = 34,
		})
	end

	local hint = Theme.text("CloseHint", CLOSE_HINT, C.Muted, scale(0.038, 0.926), scale(0.924, 0.052), card, {
		strokeThickness = 1.3,
		zIndex = 33,
	})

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

	local function openPopup(boss: Bosses.Boss?)
		local bagImg = if boss then (Icons.WorldBossBags[boss.bag] or Icons.Bag) else Icons.Bag
		for _, ic in tierBagIcons do
			ic.Image = bagImg
		end
		shade.Visible = true
		panelScale.Scale = 0.94
		TweenService:Create(panelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	-- The popup lists what everyone gets; a player with 2x DROPS is told what it does for them.
	local function setBagTimes(times: number)
		hint.Text = if times > 1 then `YOUR DROPS PASS GIVES YOU {times}X THESE BAGS` else CLOSE_HINT
		hint.TextColor3 = if times > 1 then C.EmeraldLight else C.Muted
	end

	return shade, openPopup, closePopup, setBagTimes
end

-- =============================================================================
-- RIGHT TOP: GLOBAL TOP 10 LEADERBOARD (inline Top-10 bonus bag tags + info button)
-- =============================================================================
local function buildBoard(parent: Frame, onOpenInfo: () -> (), bagTimes: () -> number)
	local card = UI.box(parent, "Leaderboard", 0, 0.015, 1, 0.490, C.SteelDeep, C.Inset)
	Theme.gradient(card, C.PlateBottom, C.Inset, 90)

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = C.Track
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.Size = scale(1, 0.165)
	header.ZIndex = 6
	header.Parent = card
	Theme.corner(header, 4)

	local trophy = Theme.icon("Trophy", Icons.MoreMenu.Leaderboard, scale(0.03, 0.5), scale(0.085, 0.72), header, true)
	trophy.AnchorPoint = Vector2.new(0, 0.5)
	trophy.ZIndex = 7

	Theme.text("Title", "TOP 10", C.GoldLight, scale(0.125, 0.12), scale(0.38, 0.76), header, {
		align = left,
		strokeThickness = 1.8,
		zIndex = 7,
	})

	local scopePill = UI.box(header, "Scope", 0.535, 0.16, 0.305, 0.68, C.CyanDeep, C.Inset)
	scopePill.ZIndex = 7
	Theme.text("Text", "ALL SERVERS", C.CyanLight, scale(0.06, 0.10), scale(0.88, 0.80), scopePill, {
		strokeThickness = 1.2,
		zIndex = 8,
	})

	local infoBtn = Theme.arcadeButton({
		name = "Top10Info",
		text = "?",
		position = scale(0.860, 0.12),
		size = scale(0.115, 0.76),
		parent = header,
		palette = Theme.BUTTONS.Cyan,
		zIndex = 8,
	})
	infoBtn.root.Activated:Connect(function()
		Sound.play("ui_click")
		onOpenInfo()
	end)

	-- Keep exact `Ranks` ScrollingFrame geometry (4 rows per viewport, scroll preserved across updates)
	local list = UI.list(card, "Ranks", 0.02, 0.185, 0.96, 0.645)
	list.ScrollBarImageColor3 = C.Gold
	local empty = UI.text(card, "Empty", "BE THE FIRST TO STRIKE!", 0.06, 0.44, 0.88, 0.16, C.Muted)

	-- Pinned personal rank + damage footer
	local footer = Instance.new("Frame")
	footer.Name = "YourFooter"
	footer.BackgroundColor3 = C.Track
	footer.BorderSizePixel = 0
	footer.Position = scale(0.02, 0.848)
	footer.Size = scale(0.96, 0.132)
	footer.ZIndex = 6
	footer.Parent = card
	Theme.corner(footer, 3)
	Theme.stroke(footer, C.GoldDeep, 1.3)

	local mineRank = Theme.text("YourRank", "YOU  •  --", C.GoldLight, scale(0.03, 0.10), scale(0.46, 0.80), footer, {
		align = left,
		strokeThickness = 1.5,
		zIndex = 7,
	})
	local mineDmgIcon = Theme.icon("DmgIcon", Icons.Atk, scale(0.52, 0.5), scale(0.06, 0.66), footer, true)
	mineDmgIcon.AnchorPoint = Vector2.new(0, 0.5)
	mineDmgIcon.ZIndex = 7
	local mineDmg = Theme.text("YourDamage", "0", C.OffWhite, scale(0.59, 0.10), scale(0.38, 0.80), footer, {
		align = right,
		strokeThickness = 1.5,
		zIndex = 7,
	})

	local last: number? = nil
	return function(s: State)
		if last ~= s.window then
			list.CanvasPosition = Vector2.zero
		end
		last = s.window
		empty.Visible = #s.top == 0
		mineRank.Text = `YOU  •  {rankText(s)}`
		mineDmg.Text = commas(s.you.damage)

		local height = math.max(1, #s.top / 4)
		list.CanvasSize = scale(0, list.Size.Y.Scale * height)
		for index, row in s.top do
			local own = index == s.you.rank
			local name = "Row" .. index
			local r = list:FindFirstChild(name) :: Frame?
			if not r then
				r = UI.box(list, name, 0, 0, 1, 1)
				local rankCol = MEDAL_COLORS[index] or C.Muted
				UI.text(r, "Rank", "#" .. index, 0.015, 0.10, 0.12, 0.80, rankCol)
				UI.text(r, "Player", "", 0.145, 0.10, 0.42, 0.80, C.White, left)
				local extra = Config.TOP_EXTRA[index]
				if extra then
					local bonus = UI.box(r, "Bonus", 0.575, 0.16, 0.115, 0.68, C.GoldDeep, C.Track)
					bonus.ZIndex = 7
					Theme.text("Text", `+{extra}`, C.GoldLight, scale(0.05, 0.08), scale(0.90, 0.84), bonus, {
						strokeThickness = 1.2,
						zIndex = 8,
					})
				end
				UI.text(r, "Damage", "", 0.70, 0.10, 0.28, 0.80, C.White, right)
			end
			-- The rank's bonus bags. The player's 2x DROPS shows on their own row only (the others may not
			-- have it), as "+4+(4)" with the pass's part in green (owner, 2026-12-22). That needs a
			-- wider tag, so the name gives way.
			local player = r:FindFirstChild("Player") :: TextLabel
			local bonus = r:FindFirstChild("Bonus") :: Frame?
			local extra = Config.TOP_EXTRA[index]
			if bonus and extra then
				local fromPass = if own then math.round(extra * (bagTimes() - 1) * 10) / 10 else 0
				local split = fromPass > 0
				local tag = bonus:FindFirstChild("Text") :: TextLabel
				tag.RichText = split
				tag.Text = if split
					then `+{extra}+<font color="#{C.EmeraldLight:ToHex()}">({fromPass})</font>`
					else `+{extra}`
				bonus.Position = scale(if split then 0.515 else 0.575, 0.16)
				bonus.Size = scale(if split then 0.175 else 0.115, 0.68)
				player.Size = scale(if split then 0.36 else 0.42, 0.80)
			end
			r.Position = scale(0, (index - 1) / (4 * height))
			r.Size = UDim2.new(1, -8, 0.232 / height, 0)
			r.BackgroundColor3 = if own then C.CyanDeep elseif index % 2 == 1 then C.PlateTop else C.PlateBottom
			player.Text = row.name
			player.TextColor3 = if own then C.GoldLight else C.White
			local amount = r:FindFirstChild("Damage") :: TextLabel
			amount.Text = short(row.damage)
		end
		for i = #s.top + 1, Config.BOARD_SIZE do
			local row = list:FindFirstChild("Row" .. i)
			if not row then
				break
			end
			row:Destroy()
		end
	end
end

-- =============================================================================
-- RIGHT BOTTOM: LOOT BAG CONTENTS + 6 CLICKABLE SHIMMERING GEAR DROPS
-- =============================================================================
local function buildLootShowcase(parent: Frame, onInspect: (Bosses.Boss, string, number) -> ())
	local card = UI.box(parent, "LootShowcase", 0, 0.520, 1, 0.465, C.SteelDeep, C.Inset)
	Theme.gradient(card, C.PlateBottom, C.Inset, 90)

	-- Header strip: Boss Loot Bag icon + Bag Name + compact Every-Bag currency chips
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = C.Track
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.Size = scale(1, 0.215)
	header.ZIndex = 6
	header.Parent = card
	Theme.corner(header, 4)

	local bagIcon = Theme.icon("BagIcon", Icons.Bag, scale(0.02, 0.5), scale(0.11, 0.84), header, true)
	bagIcon.AnchorPoint = Vector2.new(0, 0.5)
	bagIcon.ZIndex = 7

	local bagTitle = Theme.text("BagTitle", "LOOT BAG", C.GoldLight, scale(0.135, 0.14), scale(0.415, 0.72), header, {
		align = left,
		strokeThickness = 1.6,
		zIndex = 7,
	})

	-- Compact icon+number bag contents chips on the right of the header
	local chipSpecs = {
		{ icon = Icons.Gem, text = short(Config.BAG_GEMS), color = C.CyanLight, x = 0.56 },
		{ icon = Icons.Ore, text = tostring(Config.BAG_ORE), color = C.OffWhite, x = 0.71 },
		{ icon = Icons.Emblem, text = tostring(Config.BAG_EMBLEM_TOKENS), color = C.PurpleLight, x = 0.86 },
	}
	local oreValue: TextLabel? = nil
	for idx, spec in chipSpecs do
		local chip = UI.box(header, `BagChip{idx}`, spec.x, 0.16, 0.135, 0.68, C.SteelDeep, C.Inset)
		chip.ZIndex = 7
		local ic = Theme.icon("Ic", spec.icon, scale(0.06, 0.5), scale(0.36, 0.72), chip, true)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.ZIndex = 8
		local value = Theme.text("Val", spec.text, spec.color, scale(0.42, 0.10), scale(0.54, 0.80), chip, {
			align = left,
			strokeThickness = 1.3,
			zIndex = 8,
		})
		if spec.icon == Icons.Ore then
			oreValue = value
		end
	end

	-- 6 Clickable Shimmering Gear Cards (2 rows × 3 columns: Legendary, Mythic, Secret)
	type DropTile = {
		button: TextButton,
		rarityCard: RarityCard,
		odds: TextLabel,
		gearId: string,
		chance: number,
	}
	local tiles: { DropTile } = {}
	local activeBoss: Bosses.Boss? = nil

	for index = 1, 6 do
		local col = (index - 1) % 3
		local row = (index - 1) // 3
		local w, h = 0.295, 0.315
		local x = 0.032 + col * 0.320 + w / 2
		local y = 0.245 + row * 0.335 + h / 2

		local btn = Instance.new("TextButton")
		btn.Name = `Drop{index}`
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = scale(x, y)
		btn.Size = scale(w, h)
		btn.BorderSizePixel = 0
		btn.ZIndex = 6
		btn.Parent = card
		Theme.corner(btn, 4)

		local rCard = buildRarityCard(btn, 6, 0.08, 0.24)
		local strip = Instance.new("Frame")
		strip.Name = "OddsStrip"
		strip.BackgroundColor3 = C.Ink
		strip.BackgroundTransparency = 0.20
		strip.BorderSizePixel = 0
		strip.Position = scale(0, 0.74)
		strip.Size = scale(1, 0.26)
		strip.ZIndex = 9
		strip.Parent = rCard.plate
		local oddsLbl = Theme.text("Odds", "", C.OffWhite, scale(0.04, 0.06), scale(0.92, 0.88), strip, {
			strokeThickness = 1.4,
			zIndex = 10,
		})

		local hoverScale = Instance.new("UIScale")
		hoverScale.Scale = 1
		hoverScale.Parent = btn
		btn.MouseEnter:Connect(function()
			TweenService:Create(hoverScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.06 }):Play()
			Sound.play("ui_hover")
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(hoverScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)

		local tile: DropTile = {
			button = btn,
			rarityCard = rCard,
			odds = oddsLbl,
			gearId = "",
			chance = 0,
		}
		btn.Activated:Connect(function()
			if activeBoss and tile.gearId ~= "" then
				Sound.play("ui_click")
				onInspect(activeBoss, tile.gearId, tile.chance)
			end
		end)
		tiles[index] = tile
	end

	-- Compact minimal footer: PER BAG on left, TAP GEAR FOR INFO on right
	Theme.text("HintLeft", "PER BAG", C.Muted, scale(0.032, 0.915), scale(0.36, 0.068), card, {
		align = left,
		strokeThickness = 1.1,
		zIndex = 7,
	})
	Theme.text("HintRight", "TAP GEAR FOR INFO", C.Muted, scale(0.42, 0.915), scale(0.548, 0.068), card, {
		align = right,
		strokeThickness = 1.1,
		zIndex = 7,
	})

	return function(boss: Bosses.Boss)
		activeBoss = boss
		bagIcon.Image = Icons.WorldBossBags[boss.bag] or Icons.Bag
		bagTitle.Text = string.upper(boss.bagName)
		-- Fill 2x3 grid column-wise by rarity: Col 1 = Legendary, Col 2 = Mythic, Col 3 = Secret
		-- so each column cleanly represents a rarity tier!
		for col, entry in Config.PIECE_ODDS do
			local pieces = (boss.pieces :: any)[entry.rarity] :: { string }
			local eachChance = entry.chance / math.max(#pieces, 1)
			local rarityColor = C.Rarity[entry.rarity] or C.OffWhite
			for row = 1, 2 do
				local id = pieces[row]
				local slotIdx = (row - 1) * 3 + col
				local tile = tiles[slotIdx]
				if tile and id then
					tile.gearId = id
					tile.chance = eachChance
					tile.button.Visible = true
					showOnRarityCard(tile.rarityCard, id)
					tile.odds.Text = string.format("%g%%", eachChance * 100)
					tile.odds.TextColor3 = rarityColor:Lerp(C.White, 0.32)
				elseif tile then
					tile.button.Visible = false
				end
			end
		end
	end, function(ore: number)
		if oreValue then
			oreValue.Text = tostring(ore)
		end
	end
end

-- =============================================================================
-- FIGHT RESULT PAGE (visual icon-driven cards matching Origin Boss & Celestial Rush)
-- =============================================================================
-- `boosted`: bags with the player's 2x DROPS.
local function resultPage(parent: Frame, boosted: (bags: number) -> number)
	-- Left Boss Stage Portrait
	local bossRim = Instance.new("Frame")
	bossRim.Name = "BossRim"
	bossRim.BackgroundColor3 = C.White
	bossRim.BorderSizePixel = 0
	bossRim.Position = scale(0.015, 0.03)
	bossRim.Size = scale(0.30, 0.72)
	bossRim.ZIndex = 5
	bossRim.Parent = parent
	Theme.corner(bossRim, 5)
	Theme.stroke(bossRim, C.Ink, 2.2)
	local bossRimGrad = Theme.gradient(bossRim, C.GoldLight, C.GoldDeep, 90)

	local bossBody = Instance.new("Frame")
	bossBody.Name = "Body"
	bossBody.BackgroundColor3 = C.White
	bossBody.BorderSizePixel = 0
	bossBody.Position = UDim2.fromOffset(4, 4)
	bossBody.Size = UDim2.new(1, -8, 1, -8)
	bossBody.ClipsDescendants = true
	bossBody.ZIndex = 6
	bossBody.Parent = bossRim
	Theme.corner(bossBody, 4)
	local bossBgGrad = Theme.gradient(bossBody, C.NavyTop, C.Track, 90)

	local art = UI.image(bossBody, "Boss", "", 0.06, 0.08, 0.88, 0.72)
	art.ZIndex = 7
	local name = Theme.text("BossName", "", C.GoldLight, scale(0.04, 0.82), scale(0.92, 0.14), bossBody, {
		strokeThickness = 2,
		zIndex = 8,
	})

	-- Right Top Outcome Banner
	local banner = UI.box(parent, "OutcomeBanner", 0.34, 0.03, 0.645, 0.17, C.Gold, C.Inset)
	local bannerStroke = Theme.stroke(banner, C.Gold, 2)
	local ending = Theme.text("Ending", "", C.GoldLight, scale(0.04, 0.10), scale(0.92, 0.80), banner, {
		strokeThickness = 2.4,
		zIndex = 8,
	})

	local function metric(key: string, label: string, x: number, y: number, tint: Color3)
		local box = UI.box(parent, key, x, y, 0.314, 0.174, tint, C.Inset)
		Theme.gradient(box, C.PlateTop, C.Track, 90)
		local heading = Theme.text(
			"Heading",
			label,
			C.Muted,
			scale(0.05, 0.08),
			scale(0.9, 0.32),
			box,
			{ strokeThickness = 1.3, zIndex = 7 }
		)
		local amount = Theme.text(
			"Value",
			"—",
			tint,
			scale(0.04, 0.44),
			scale(0.92, 0.48),
			box,
			{ strokeThickness = 1.8, zIndex = 8 }
		)
		return amount, heading
	end
	local dmgValue = metric("ThisFight", "THIS FIGHT", 0.34, 0.23, C.CyanLight)
	local total = metric("Total", "EVENT TOTAL", 0.671, 0.23, C.GoldLight)
	local rank, rankTitle = metric("Rank", "CURRENT RANK", 0.34, 0.43, C.PurpleLight)
	local bags, bagTitle = metric("Bags", "PROJECTED BAGS", 0.671, 0.43, C.EmeraldLight)
	local status = Theme.text(
		"Progress",
		"",
		C.GoldLight,
		scale(0.34, 0.62),
		scale(0.645, 0.062),
		parent,
		{ zIndex = 8, strokeThickness = 1.4 }
	)
	local track = UI.box(parent, "BagTrack", 0.34, 0.70, 0.645, 0.043, C.Steel, C.Inset)
	local fill = Kit.frame("Progress", C.White, scale(0, 0), scale(0, 1), track)
	fill.ZIndex = 9
	Theme.gradient(fill, C.CyanLight, C.Emerald, 0)
	local leave = UI.button(parent, "Leave", "LEAVE", 0.015, 0.79, 0.19, 0.175, P.Leave)
	local event = UI.button(parent, "Event", "VIEW EVENT", 0.22, 0.79, 0.233, 0.175, P.SpeedNormal)
	local autoBtn = UI.button(parent, "AutoFight", "AUTO FIGHT", 0.47, 0.79, 0.223, 0.175, AUTO_PALETTE)
	local again = UI.button(parent, "Again", "FIGHT AGAIN", 0.71, 0.79, 0.275, 0.175, P.AutoOn)
	local viewBags = UI.button(parent, "ViewBags", "VIEW BAGS", 0.71, 0.79, 0.275, 0.175, P.AutoOn)
	local nextSpawn = Theme.text(
		"NextSpawn",
		"",
		C.Muted,
		scale(0.465, 0.80),
		scale(0.23, 0.14),
		parent,
		{ zIndex = 8, strokeThickness = 1.5 }
	)
	local function receipt(r: Result, s: State?, paid: any, seconds: number?, live: boolean)
		local you = if s then s.you else nil
		local count = if paid then paid.bags elseif you then you.paid else nil
		local damage = if paid and paid.damage
			then paid.damage
			else math.max(r.total or r.damage, if you then you.damage else 0)
		local position = if paid then paid.rank elseif you then you.rank else nil
		-- Projected with the player's 2x DROPS, as the server pays them.
		local base = boosted(Rules.damageBags(damage))
		local bonus = boosted(Rules.bagsFor(damage, position, true)) - base
		total.Text = commas(damage)
		rankTitle.Text = if count ~= nil then "FINAL RANK" else "CURRENT RANK"
		rank.Text = if position
			then `#{position}`
			elseif damage == 0 then "UNRANKED"
			elseif not you and count == nil then "AWAITING RANK"
			else "OUTSIDE TOP " .. tostring(if count ~= nil then #Config.TOP_EXTRA else Config.BOARD_SIZE)
		bagTitle.Text = if count ~= nil then "BAGS PAID" else "PROJECTED BAGS"
		bags.Text = if count ~= nil then tostring(count) else `{base} + {bonus} RANK`
		local closed = (s ~= nil and not live) or count ~= nil or r.ending == "Fell" or r.ending == "Closed"
		local progress = 1
		status.Text = "ALL DAMAGE MILESTONES REACHED"
		for _, step in Config.BAG_STEPS do
			if step.damage > damage then
				status.Text = commas(step.damage - damage) .. " DAMAGE TO NEXT BAG"
				progress = damage / step.damage
				break
			end
		end
		fill.Size = scale(progress, 1)
		if count ~= nil then
			status.Text = if count > 0 then "DELIVERED TO BAG • MISC" else "NO BAGS EARNED"
		elseif closed then
			status.Text = if damage > 0 then "FINAL RANKS PENDING" else "NO DAMAGE CREDITED"
		elseif not s then
			status.Text = "UPDATING STANDINGS..."
		end
		autoBtn.root.Visible = not closed
		again.root.Visible = not closed
		viewBags.root.Visible = count ~= nil and count > 0
		nextSpawn.Visible = closed
		nextSpawn.Size = scale(if viewBags.root.Visible then 0.226 else 0.505, 0.14)
		nextSpawn.Text = if seconds and seconds > 0 then "NEXT BOSS IN " .. clock(seconds) else "VIEW CURRENT EVENT"
	end

	local function update(result: Result)
		local boss = Bosses.byId[result.boss]
		local pal = bossPalette(boss.id)
		local sprite = Sheets.enemies[boss.id]
		art.Image = if sprite.card then sprite.card.image else ""
		name.Text = string.upper(boss.name)
		bossRimGrad.Color = ColorSequence.new(pal.light, pal.deep)
		bossBgGrad.Color = ColorSequence.new(pal.deep, C.Track)

		local ends: { [string]: string } = {
			Fell = "BOSS DEFEATED!",
			Time = "TIME'S UP!",
			Closed = "EVENT ENDED",
			Defeated = "YOUR TEAM FELL",
		}
		ending.Text = ends[result.ending] or "FIGHT OVER"
		local fell = result.ending == "Fell"
		local lost = result.ending == "Defeated"
		ending.TextColor3 = if fell then C.GoldLight elseif lost then C.CrimsonLight else C.CyanLight
		bannerStroke.Color = if fell then C.Gold elseif lost then C.Crimson else pal.accent

		dmgValue.Text = commas(result.damage)
	end
	return again, autoBtn, leave, update, event, viewBags, receipt
end

-- =============================================================================
-- MAIN WORLD BOSS MODAL
-- =============================================================================
function WorldBossMenu.create(layer: Frame, callbacks: Callbacks): Menu
	local modal = Theme.modal({
		name = "WorldBoss",
		title = "WORLD BOSS",
		parent = layer,
		size = scale(0.926, 0.854),
		showBack = true,
	})
	local root = modal.content

	local lobby = UI.box(root, "Lobby", 0, 0, 1, 1)
	lobby.BackgroundTransparency = 1

	-- =========================================================================
	-- LEFT HERO STAGE (0.008 .. 0.564): COLOSSAL WORLD BOSS ALTAR!
	-- =========================================================================
	local arena = UI.box(lobby, "Arena", 0.008, 0.015, 0.556, 0.970, C.Gold, C.Track)
	arena.ClipsDescendants = true
	local arenaStroke = arena:FindFirstChildOfClass("UIStroke") :: UIStroke
	arenaStroke.Thickness = 2.4

	-- Full-stage cosmic backdrop tinted to active boss's cosmic signature
	local backdrop = UI.image(arena, "Backdrop", Sheets.backgrounds.BossRush.image, 0, 0, 1, 0.74)
	backdrop.ScaleType = Enum.ScaleType.Crop
	backdrop.ImageColor3 = Color3.fromRGB(168, 128, 224)
	backdrop.ZIndex = 5

	-- Smooth cosmic bottom vignette blending backdrop cleanly into the command dock (no bottom seam)
	local stageFade = Instance.new("Frame")
	stageFade.Name = "StageFade"
	stageFade.BackgroundColor3 = C.Track
	stageFade.BorderSizePixel = 0
	stageFade.Position = scale(0, 0.44)
	stageFade.Size = scale(1, 0.56)
	stageFade.ZIndex = 6
	stageFade.Parent = arena
	local fadeGrad = Instance.new("UIGradient")
	fadeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.36, 0.30),
		NumberSequenceKeypoint.new(0.48, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	fadeGrad.Rotation = 90
	fadeGrad.Parent = stageFade

	-- Spinning pixel-art boss cosmic VFX halo behind the towering boss (no oval/pill bar artifacts)
	local stageVfx = Instance.new("ImageLabel")
	stageVfx.Name = "BossVfx"
	stageVfx.BackgroundTransparency = 1
	stageVfx.AnchorPoint = Vector2.new(0.5, 0.5)
	stageVfx.Position = scale(0.5, 0.42)
	stageVfx.Size = scale(0.68, 0.54)
	stageVfx.ImageTransparency = 0.55
	stageVfx.ScaleType = Enum.ScaleType.Fit
	stageVfx.ResampleMode = Enum.ResamplerMode.Pixelated
	stageVfx.ZIndex = 6
	stageVfx.Parent = arena

	-- COLOSSAL Animated World Boss Sprite (center-stage hero!)
	local pose = UI.image(arena, "Idle", "", 0.5, 0.42, 0.66, 0.54)
	pose.AnchorPoint = Vector2.new(0.5, 0.5)
	pose.ZIndex = 7

	-- Top-Center Floating Boss Identity: centered Boss Name + Subtitle (full unobstructed width)
	local name = Theme.text("Name", "", C.GoldLight, scale(0.03, 0.018), scale(0.94, 0.088), arena, {
		strokeThickness = 2.6,
		zIndex = 9,
	})
	local epithet = Theme.text("Title", "", C.OffWhite, scale(0.03, 0.104), scale(0.94, 0.040), arena, {
		strokeThickness = 1.4,
		zIndex = 9,
	})

	-- Bottom-Right Countdown Plaque (just above SharedHP): sleek "NEXT BOSS IN" + Clock + borderless Boss Icon
	local nextPlaque = UI.box(arena, "NextPlaque", 0.725, 0.578, 0.245, 0.094, C.SteelDeep, C.Ink)
	nextPlaque.BackgroundTransparency = 0.18
	nextPlaque.ZIndex = 9
	local nextPlaqueStroke = nextPlaque:FindFirstChildOfClass("UIStroke") :: UIStroke

	local countdown =
		Theme.text("Countdown", "NEXT BOSS IN", C.Muted, scale(0.06, 0.09), scale(0.64, 0.34), nextPlaque, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 10,
		})
	local timer = Theme.text("Clock", "", C.CyanLight, scale(0.06, 0.44), scale(0.64, 0.48), nextPlaque, {
		align = left,
		strokeThickness = 1.8,
		zIndex = 10,
	})
	local nextBossIcon = Theme.icon("NextBossIcon", "", scale(0.96, 0.5), scale(0.28, 0.84), nextPlaque, true)
	nextBossIcon.AnchorPoint = Vector2.new(1, 0.5)
	nextBossIcon.ZIndex = 10

	-- Colossal Global Shared HP Bar (keeps exact `SharedHP.Health` naming!)
	local bar = UI.box(arena, "SharedHP", 0.03, 0.688, 0.94, 0.078, C.Ink, C.Track)
	bar.ClipsDescendants = true
	bar.ZIndex = 8
	local barStroke = bar:FindFirstChildOfClass("UIStroke") :: UIStroke
	barStroke.Thickness = 2

	local fill = UI.box(bar, "Health", 0, 0, 0, 1, nil, C.White)
	fill.ZIndex = 8
	local hpGrad = Theme.gradient(fill, C.CrimsonLight, C.CrimsonDeep, 90)
	local hpGleam = Instance.new("Frame")
	hpGleam.Name = "Gleam"
	hpGleam.BackgroundColor3 = C.White
	hpGleam.BackgroundTransparency = 0.72
	hpGleam.BorderSizePixel = 0
	hpGleam.Size = UDim2.new(1, 0, 0, 2)
	hpGleam.ZIndex = 9
	hpGleam.Parent = fill

	local hpPct = Theme.text("Percent", "100%", C.GoldLight, scale(0.02, 0.10), scale(0.14, 0.80), bar, {
		align = left,
		strokeThickness = 1.8,
		zIndex = 10,
	})
	local hp = Theme.text("Value", "", C.White, scale(0.16, 0.10), scale(0.82, 0.80), bar, {
		align = right,
		strokeThickness = 1.8,
		zIndex = 10,
	})

	-- Compact Personal Progress Strip: [⚔️ Your DMG] | [5 Bag Milestone Pips] | [BagIcon xN]
	local progressStrip = UI.box(arena, "ProgressStrip", 0.03, 0.782, 0.94, 0.076, C.SteelDeep, C.Inset)
	progressStrip.ZIndex = 8

	local myDmgIcon = Theme.icon("DmgIcon", Icons.Atk, scale(0.018, 0.5), scale(0.052, 0.64), progressStrip, true)
	myDmgIcon.AnchorPoint = Vector2.new(0, 0.5)
	myDmgIcon.ZIndex = 9
	local damage = Theme.text("Damage", "0", C.GoldLight, scale(0.075, 0.12), scale(0.20, 0.76), progressStrip, {
		align = left,
		strokeThickness = 1.6,
		zIndex = 9,
	})

	-- 5 Visual Damage Bag Milestones (WorldBossConfig.BAG_STEPS)
	local stepHolder = Instance.new("Frame")
	stepHolder.Name = "Steps"
	stepHolder.BackgroundTransparency = 1
	stepHolder.Position = scale(0.285, 0.10)
	stepHolder.Size = scale(0.495, 0.80)
	stepHolder.ZIndex = 9
	stepHolder.Parent = progressStrip

	local stepNodes: { { box: Frame, stroke: UIStroke, label: TextLabel } } = {}
	local stepCount = #Config.BAG_STEPS
	for i, step in Config.BAG_STEPS do
		local w = 1 / stepCount
		local node = UI.box(stepHolder, `Step{i}`, (i - 1) * w + 0.01, 0.08, w - 0.02, 0.84, C.SteelDeep, C.Track)
		node.ZIndex = 9
		local st = node:FindFirstChildOfClass("UIStroke") :: UIStroke
		local lbl = Theme.text("Label", short(step.damage), C.Muted, scale(0.04, 0.10), scale(0.92, 0.80), node, {
			strokeThickness = 1.2,
			zIndex = 10,
		})
		stepNodes[i] = { box = node, stroke = st, label = lbl }
	end

	-- Earned Bags badge on the right of the progress strip
	local myBagIcon = Theme.icon("MyBagIcon", Icons.Bag, scale(0.795, 0.5), scale(0.068, 0.76), progressStrip, true)
	myBagIcon.AnchorPoint = Vector2.new(0, 0.5)
	myBagIcon.ZIndex = 9
	-- Keep direct `arena.Bags` text label for clean readout & compatibility
	local bags = Theme.text("Bags", "x0  ", C.EmeraldLight, scale(0.846, 0.790), scale(0.114, 0.060), arena, {
		align = left,
		strokeThickness = 1.8,
		zIndex = 10,
	})

	-- Full-width Giant Arcade FIGHT CTA (no Boss Intel clutter!)
	local fight = UI.button(arena, "Fight", "FIGHT", 0.03, 0.874, 0.94, 0.106, FIGHT_PALETTE)
	fight.root.ZIndex = 10

	local state: State? = nil
	local result: Result? = nil
	local pending = false
	local autoFight = false
	local autoTriggerAt: number? = nil
	-- When a result that's held off the screen came, nil for none.
	local heldAt: number? = nil
	local received = 0
	local page = lobby
	local activeSpin = 18

	-- =========================================================================
	-- RIGHT COLUMN (0.578 .. 0.992): LEADERBOARD + CLICKABLE LOOT SHOWCASE
	-- =========================================================================
	local side = UI.box(lobby, "Standings", 0.578, 0, 0.414, 1)
	side.BackgroundTransparency = 1
	local top10Shade, openTop10Popup, closeTop10Popup, setTop10BagTimes = buildTop10Popup(root)
	-- The player's 2x DROPS (the dropTimes call below): what their own promised bags are multiplied by.
	local bagTimes, bagPart = 1, 0
	local function boosted(count: number): number
		return (Rules.boostedBags(count, bagTimes, bagPart))
	end
	local updateBoard = buildBoard(side, function()
		local boss = if state then Bosses.byId[state.boss] else nil
		openTop10Popup(boss)
	end, function()
		return bagTimes
	end)

	local itemPreview = GearPreview.create(root)
	local itemShade, closeItemPopup = itemPreview.shade, itemPreview.close
	local function openItemPopup(boss: Bosses.Boss, gearId: string, chance: number)
		itemPreview.open(gearId, {
			icon = Icons.WorldBossBags[boss.bag] or Icons.Bag,
			text = boss.bagName,
			chance = string.format("%g%% / BAG", chance * 100),
		})
	end
	local updateLoot, setBagOre = buildLootShowcase(side, openItemPopup)

	-- Fight Result Page
	local summary = UI.box(root, "Summary", 0.01, 0, 0.98, 1)
	summary.BackgroundTransparency = 1
	local again, autoBtn, leave, updateResult, eventBtn, viewBags, receipt = resultPage(summary, boosted)
	local payments: { [number]: any } = {}

	-- Floating Toast Notice
	local notice = Theme.text("Notice", "", C.GoldLight, scale(0.12, 0.42), scale(0.76, 0.14), root, {
		strokeThickness = 2,
		zIndex = 40,
	})
	notice.BackgroundColor3 = C.Ink
	notice.BackgroundTransparency = 0.06
	notice.Visible = false
	Theme.corner(notice, 4)
	Theme.stroke(notice, C.Crimson, 2)

	local function display(target: Frame)
		page = target
		closeItemPopup()
		closeTop10Popup()
		lobby.Visible = target == lobby
		summary.Visible = target == summary
		modal.titleLabel.Text = if target == summary then "FIGHT RESULT" else "WORLD BOSS"
		if modal.backButton then
			modal.backButton.root.Visible = target ~= summary
		end
	end

	local function now(s: State)
		return s.now + (os.clock() - received)
	end

	local function canFight(s: State?)
		return s ~= nil
			and s.open
			and not s.fell
			and now(s) < (s.escapesAt or s.endsAt)
			and not pending
			and not payments[s.window]
			and (not result or (result.window == s.window and result.ending ~= "Closed" and result.ending ~= "Fell"))
	end

	local start: () -> ()

	local function tickUI()
		local s = state
		local live = canFight(s)
		local btn = if result then again else fight
		btn.root.Interactable = live
		btn.setPalette(if live then (if result then P.AutoOn else FIGHT_PALETTE) else P.AutoOff)
		btn.setText(
			if pending
				then "STARTING..."
				elseif not s then "LOADING..."
				elseif live then (if result then "FIGHT AGAIN" else "FIGHT")
				elseif s.fell then "DEFEATED"
				else "ESCAPED"
		)
		if result then
			receipt(result, s, payments[result.window], if s then s.endsAt - now(s) else nil, live or pending)
			if s and s.open and now(s) >= (s.escapesAt or s.endsAt) then
				s.open = false
			end
			if s and not live and not pending then
				autoFight = false
				autoTriggerAt = nil
			end
			autoBtn.root.Interactable = live or autoFight
			if autoFight then
				if live and autoTriggerAt ~= nil then
					local waitLeft = autoTriggerAt - os.clock()
					if waitLeft <= 0 then
						autoTriggerAt = nil
						start()
						return
					end
					autoBtn.setPalette(Theme.BUTTONS.Red)
					autoBtn.setText(`STOP ({math.ceil(waitLeft)}S)`)
				else
					autoBtn.setPalette(Theme.BUTTONS.Red)
					autoBtn.setText("STOP")
				end
			else
				autoBtn.setPalette(if live then AUTO_PALETTE else P.AutoOff)
				autoBtn.setText("AUTO FIGHT")
			end
			return
		end
		if not s then
			return
		end
		local nextIn = s.endsAt - now(s)
		local escapeIn = (s.escapesAt or s.endsAt) - now(s)
		local up = s.open and escapeIn > 0 and not s.fell
		countdown.Text = "NEXT BOSS IN"
		timer.Text = clock(nextIn)
		pose.ImageColor3 = if up then C.White else C.Muted
	end

	-- The lobby's bag count: what the server paid (already with 2x DROPS), or what it will pay.
	local function drawBags(s: State)
		local count = if s.you.paid ~= nil
			then s.you.paid
			else boosted(Rules.bagsFor(s.you.damage, s.you.rank, s.fell or s.open))
		bags.Text = `x{count}  `
	end

	local function refresh(s: State)
		local current = result
		if not (modal.shade.Visible or heldAt) or (current and current.window ~= s.window) then
			return
		end
		if state and (s.now < state.now or s.window < state.window) then
			return
		end
		local changed = not state or state.window ~= s.window
		state = s
		received = os.clock()
		if current then
			updateResult(current)
		else
			local boss = Bosses.byId[s.boss]
			local pal = bossPalette(boss.id)
			if changed then
				AssetLoader.want(BattleArt.boss(boss), AssetLoader.NEXT_FIGHT)
				display(lobby)
				local sprite = Sheets.enemies[s.boss]
				local stillIndex = (sprite.idle[2] or sprite.idle[1]) - 1
				pose.Image = sprite.images[1]
				pose.ImageRectSize = sprite.cellSize
				pose.ImageRectOffset = Vector2.new(
					stillIndex % sprite.columns * sprite.cellSize.X,
					stillIndex // sprite.columns * sprite.cellSize.Y
				)
				name.Text = string.upper(boss.name)
				name.TextColor3 = pal.light
				epithet.Text = boss.title
				epithet.TextColor3 = pal.accent:Lerp(C.White, 0.35)

				-- Theme the Colossus Stage to the active World Boss!
				arenaStroke.Color = pal.accent
				backdrop.ImageColor3 = pal.sky
				nextPlaqueStroke.Color = pal.accent
				stageVfx.Image = bossVfxImage(boss.id, pal.vfxKey)
				stageVfx.ImageColor3 = pal.light
				activeSpin = pal.spinSpeed
				hpGrad.Color = ColorSequence.new(pal.light:Lerp(C.CrimsonLight, 0.55), C.CrimsonDeep)
				myBagIcon.Image = Icons.WorldBossBags[boss.bag] or Icons.Bag

				-- Show upcoming next boss icon in the countdown plaque
				local nextBoss = Rules.bossOf(s.window + 1)
				local nextIcon = Sheets.enemies[nextBoss.id].icon
				nextBossIcon.Image = if nextIcon then nextIcon.image else ""

				updateLoot(boss)
			end

			local remaining = math.max(0, s.hp - s.damage)
			local ratio = if s.hp > 0 then math.clamp(remaining / s.hp, 0, 1) else 0
			fill.Size = scale(ratio, 1)
			hpPct.Text = string.format("%d%%", math.ceil(ratio * 100))
			hp.Text = `{commas(remaining)} / {commas(s.hp)}`
			damage.Text = short(s.you.damage)

			-- Light up earned damage bag milestones
			for i, step in Config.BAG_STEPS do
				local hit = s.you.damage >= step.damage
				local node = stepNodes[i]
				node.box.BackgroundColor3 = if hit then pal.deep else C.Track
				node.stroke.Color = if hit then C.GoldLight else C.SteelDeep
				node.label.TextColor3 = if hit then C.GoldLight else C.Muted
			end

			drawBags(s)
			updateBoard(s)
		end
		tickUI()
	end

	local function hide()
		if modal.shade.Visible or heldAt then
			callbacks.watch(false, nil)
		end
		heldAt = nil
		closeItemPopup()
		closeTop10Popup()
		modal.shade.Visible = false
		pending = false
		result = nil
		state = nil
		notice.Visible = false
	end

	local function close()
		if not modal.shade.Visible or pending then
			return
		end
		autoFight = false
		autoTriggerAt = nil
		local wasResult = result ~= nil
		hide()
		Sound.play("ui_modal_close")
		if wasResult then
			callbacks.leave()
		end
	end

	start = function()
		local s = state
		if s and canFight(s) then
			pending = true
			autoTriggerAt = nil
			tickUI()
			if not heldAt then
				Sound.play("ui_click")
			end
			callbacks.fight(s.window)
		end
	end

	local function toggleAuto()
		if pending then
			return
		end
		Sound.play("ui_click")
		if autoFight then
			autoFight = false
			autoTriggerAt = nil
			tickUI()
		else
			autoFight = true
			if canFight(state) then
				start()
			else
				autoTriggerAt = os.clock()
				tickUI()
			end
		end
	end

	local function back()
		if pending then
			return
		end
		if itemShade.Visible then
			Sound.play("ui_click")
			closeItemPopup()
		elseif top10Shade.Visible then
			Sound.play("ui_click")
			closeTop10Popup()
		elseif page == summary then
			close()
		else
			hide()
			callbacks.back()
		end
	end

	if modal.backButton then
		modal.backButton.root.Activated:Connect(back)
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	leave.root.Activated:Connect(close)
	fight.root.Activated:Connect(start)
	again.root.Activated:Connect(start)
	autoBtn.root.Activated:Connect(toggleAuto)

	-- Gentle spinning cosmic halo behind the active World Boss when open
	local spinConn: RBXScriptConnection? = nil
	spinConn = RunService.RenderStepped:Connect(function(dt: number)
		if root.Parent == nil then
			if spinConn then
				spinConn:Disconnect()
				spinConn = nil
			end
			return
		end
		if modal.shade.Visible and lobby.Visible then
			stageVfx.Rotation = (stageVfx.Rotation + activeSpin * dt) % 360
		end
	end)

	task.spawn(function()
		while root.Parent do
			if modal.shade.Visible or heldAt then
				tickUI()
			end
			task.wait(0.25)
		end
	end)

	local function show(finished: Result?, hold: boolean?)
		pending = false
		state = nil
		result = finished
		heldAt = if finished and hold and not modal.shade.Visible then os.clock() else nil
		if finished then
			autoTriggerAt = if autoFight then os.clock() + AUTO_REQUEUE_DELAY else nil
			display(summary)
			updateResult(finished)
		else
			autoFight = false
			autoTriggerAt = nil
			display(lobby)
			name.Text = ""
			epithet.Text = ""
			pose.Image = ""
			timer.Text = ""
			countdown.Text = "NEXT BOSS IN"
			hp.Text = ""
			hpPct.Text = ""
			fill.Size = scale(0, 1)
			damage.Text = "0"
			bags.Text = "x0  "
			side.Visible = false
		end
		tickUI()
		if not heldAt then
			UI.show(modal)
		end
		callbacks.watch(true, if finished then finished.window else nil)
	end

	eventBtn.root.Activated:Connect(function()
		if pending or not result then
			return
		end
		close()
		show(nil)
	end)
	viewBags.root.Activated:Connect(function()
		if pending or not result then
			return
		end
		autoFight = false
		autoTriggerAt = nil
		hide()
		if callbacks.bags then
			callbacks.bags()
		end
	end)
	return {
		open = function()
			if heldAt then
				-- The fight behind this window is over: AUTO ends here, as from its result.
				callbacks.leave()
			end
			show(nil)
			Sound.play("ui_modal_open")
		end,
		loaded = function()
			if pending or result then
				hide()
			end
		end,
		close = close,
		result = show,
		release = function()
			if heldAt and (not autoFight or os.clock() - heldAt > LATE) then
				heldAt = nil
				UI.show(modal)
				tickUI()
			end
		end,
		waits = function()
			return heldAt ~= nil
		end,
		state = function(s)
			refresh(s)
			side.Visible = true
		end,
		refused = function(reason)
			pending = false
			autoFight = false
			autoTriggerAt = nil
			if not modal.shade.Visible and not heldAt then
				return
			end
			tickUI()
			notice.Text = reason
			notice.Visible = true
			task.delay(3, function()
				notice.Visible = false
			end)
			local r = result
			callbacks.watch(true, if r then r.window else nil)
		end,
		paid = function(p)
			payments[p.window] = p
			for window in payments do
				if window < p.window - 2 then
					payments[window] = nil
				end
			end
			if result and p.window == result.window then
				autoFight = false
				autoTriggerAt = nil
				tickUI()
			end
		end,
		bagOre = setBagOre,
		dropTimes = function(times: number, part: number)
			if times == bagTimes and part == bagPart then
				return
			end
			bagTimes, bagPart = times, part
			setTop10BagTimes(times)
			if state then
				drawBags(state)
				updateBoard(state)
			end
			if modal.shade.Visible then
				tickUI()
			end
		end,
		autoOn = function()
			return autoFight
		end,
		setAuto = function(on: boolean)
			autoFight = on
			autoTriggerAt = if on and result then os.clock() else nil
			if modal.shade.Visible then
				tickUI()
			end
		end,
	}
end

return WorldBossMenu
