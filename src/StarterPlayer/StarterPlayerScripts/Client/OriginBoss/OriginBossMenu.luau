--!strict
-- One hourly win per boss across all tiers. The hub shows all six origin bosses
-- in a radial comic-panel layout around the reset hex, the dossier shows
-- per-piece rates, and the server settles each fight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local AbilitySwitch = require(script.Parent.Parent.Heroes.AbilitySwitch)
local TeamUpModal = require(script.Parent.Parent.Heroes.TeamUpModal)
local RaidChrome = require(script.Parent.Parent.Raids.RaidChrome)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type Boss = OriginBossDefinitions.Boss
type Origin = Origins.Origin

-- What the server sends when a fight ends (OriginBossProgress.finish).
export type OriginBossResult = {
	boss: string,
	tier: string,
	won: boolean,
	paid: boolean,
	first: boolean,
	firstGems: number,
	gems: number,
	ore: number,
	drop: { gearId: string, quality: number }?,
	soldGems: number,
	autoSold: boolean,
	seconds: number,
	falls: number,
	winsLeft: number,
}

export type Callbacks = {
	-- FIGHT: the server starts the fight, or says why not (OriginBossRefused).
	onFight: (bossId: string, tier: string, squad: { string }) -> (),
	onClose: () -> (),
	-- The "<" tab on the ring: back to PLAY.
	onBack: () -> (),
	-- The result's LEAVE: back to the Infinite run.
	onLeave: () -> (),
	onRetry: ((string, string) -> boolean)?,
}

-- The menu's parts and what it shows; built once (create), filled in by refresh.
export type OriginBossMenu = { [string]: any }

local COLORS = SuperheroTheme.COLORS
local Z = 6
local SQUAD_SIZE = 4
local ROLE_PLACE: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }

-- Match the Raids showcase trim to each origin. The steel slice takes the
-- two blue origin tints without shifting their hue.
local RAID_FRAMES = UiIcons.Slices.Raid
local ORIGIN_FRAMES: { [string]: string } = {
	Mystic = RAID_FRAMES.Titan,
	Science = RAID_FRAMES.Deceptive,
	Skill = RAID_FRAMES.Robot,
	Mutant = RAID_FRAMES.Gold,
	Tech = RAID_FRAMES.Steel,
	Cosmic = RAID_FRAMES.Steel,
}

-- Normalized geometry for the 6-wedge radial comic hub (matches tools/ui/make_origin_boss_hub.py).
local HUB_CX = 0.500
local HUB_CY = 0.500
local HUB_HX = 0.124
local HUB_HY = 0.205
local HUB_HF = 0.104
local HUB_SLOPE = (HUB_CY - HUB_HF) / (HUB_CX - HUB_HX)
local HUB_IDLE_RULE = "USE SELECTED\nORIGIN SQUAD"

type HubSlotSpec = {
	slot: string,
	origin: Origin,
	maskBox: { number },
	bossBox: { number },
	iconPos: UDim2,
	iconSize: UDim2,
	namePos: UDim2,
	nameSize: UDim2,
	nameAlign: Enum.TextXAlignment,
	statusPos: UDim2,
	statusSize: UDim2,
	statusAlign: Enum.HorizontalAlignment,
}

local HUB_SLOTS: { HubSlotSpec } = {
	{
		slot = "ml",
		origin = "Tech",
		maskBox = { 0.003906, 0.019531, 0.369141, 0.960938 },
		bossBox = { 0.001953, 0.011719, 0.373047, 0.976562 },
		iconPos = UDim2.fromScale(0.058, 0.242),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.025, 0.455),
		nameSize = UDim2.fromScale(0.330, 0.075),
		nameAlign = Enum.TextXAlignment.Left,
		statusPos = UDim2.fromScale(0.025, 0.530),
		statusSize = UDim2.fromScale(0.175, 0.056),
		statusAlign = Enum.HorizontalAlignment.Left,
	},
	{
		slot = "tl",
		origin = "Mutant",
		maskBox = { 0.021484, 0.007812, 0.472656, 0.378906 },
		bossBox = { 0.013672, 0.003906, 0.482422, 0.386719 },
		iconPos = UDim2.fromScale(0.178, 0.080),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.208, 0.018),
		nameSize = UDim2.fromScale(0.138, 0.064),
		nameAlign = Enum.TextXAlignment.Right,
		statusPos = UDim2.fromScale(0.208, 0.088),
		statusSize = UDim2.fromScale(0.138, 0.054),
		statusAlign = Enum.HorizontalAlignment.Right,
	},
	{
		slot = "tr",
		origin = "Skill",
		maskBox = { 0.505859, 0.007812, 0.472656, 0.378906 },
		bossBox = { 0.503906, 0.003906, 0.482422, 0.386719 },
		iconPos = UDim2.fromScale(0.822, 0.080),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.668, 0.018),
		nameSize = UDim2.fromScale(0.124, 0.064),
		nameAlign = Enum.TextXAlignment.Left,
		statusPos = UDim2.fromScale(0.668, 0.088),
		statusSize = UDim2.fromScale(0.124, 0.054),
		statusAlign = Enum.HorizontalAlignment.Left,
	},
	{
		slot = "mr",
		origin = "Science",
		maskBox = { 0.626953, 0.019531, 0.369141, 0.960938 },
		bossBox = { 0.625, 0.011719, 0.373047, 0.976562 },
		iconPos = UDim2.fromScale(0.942, 0.242),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.645, 0.455),
		nameSize = UDim2.fromScale(0.330, 0.075),
		nameAlign = Enum.TextXAlignment.Right,
		statusPos = UDim2.fromScale(0.800, 0.530),
		statusSize = UDim2.fromScale(0.175, 0.056),
		statusAlign = Enum.HorizontalAlignment.Right,
	},
	{
		slot = "br",
		origin = "Mystic",
		maskBox = { 0.505859, 0.613281, 0.472656, 0.378906 },
		bossBox = { 0.503906, 0.609375, 0.482422, 0.386719 },
		iconPos = UDim2.fromScale(0.822, 0.920),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.668, 0.914),
		nameSize = UDim2.fromScale(0.124, 0.064),
		nameAlign = Enum.TextXAlignment.Left,
		statusPos = UDim2.fromScale(0.668, 0.856),
		statusSize = UDim2.fromScale(0.124, 0.054),
		statusAlign = Enum.HorizontalAlignment.Left,
	},
	{
		slot = "bl",
		origin = "Cosmic",
		maskBox = { 0.021484, 0.613281, 0.472656, 0.378906 },
		bossBox = { 0.013672, 0.609375, 0.482422, 0.386719 },
		iconPos = UDim2.fromScale(0.178, 0.920),
		iconSize = UDim2.fromScale(0.052, 0.098),
		namePos = UDim2.fromScale(0.208, 0.914),
		nameSize = UDim2.fromScale(0.124, 0.064),
		nameAlign = Enum.TextXAlignment.Right,
		statusPos = UDim2.fromScale(0.208, 0.856),
		statusSize = UDim2.fromScale(0.124, 0.054),
		statusAlign = Enum.HorizontalAlignment.Right,
	},
}

local HUB_HEX_GLOW_BOX = { 0.388672, 0.324219, 0.222656, 0.351562 }

local INFO_TABS = {
	{ key = "Trait", label = "TRAIT" },
	{ key = "Ultimate", label = "ULTIMATE" },
	{ key = "Twist", label = "HALF HP" },
	{ key = "Info", label = "TIPS" },
}

local STAGE_VFX: { [string]: string } = {
	TheCreator = "grid",
	MisterWicked = "octHelix",
	XuWenxu = "burstCircle",
	ElevatedEvolusionary = "well",
	Dormama = "swirl",
	Odin = "runeCircle",
}

local FIGHT_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(246, 86, 98),
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
}
local GOLD_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}
local MUTED_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
}
local EMERALD_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(86, 232, 138),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
}
local TAB_ON: SuperheroTheme.ButtonPalette = {
	top = COLORS.CyanLight,
	mid = COLORS.Cyan,
	deep = COLORS.CyanDeep,
	text = COLORS.White,
}
local TAB_OFF: SuperheroTheme.ButtonPalette = {
	top = COLORS.SteelLight,
	mid = COLORS.Steel,
	deep = COLORS.SteelDeep,
	text = COLORS.White,
}

local OriginBossMenu = {}

-- Stop the reset clock as soon as the result is dismissed.
local resultShows: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Building blocks ---------------------------------------------------------------------------------

local function box(name: string, position: UDim2, size: UDim2, parent: Instance, color: Color3?): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color or COLORS.Inset
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = Z
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	return made
end

local function label(
	name: string,
	content: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	align: Enum.TextXAlignment?,
	stroke: number?
): TextLabel
	return SuperheroTheme.text(name, content, color, position, size, parent, {
		align = align,
		strokeThickness = stroke or 1.4,
		zIndex = Z + 1,
	})
end

local function button(
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	palette: SuperheroTheme.ButtonPalette
): SuperheroTheme.ArcadeButton
	return SuperheroTheme.arcadeButton({
		name = name,
		text = text,
		position = position,
		size = size,
		parent = parent,
		palette = palette,
		zIndex = Z + 2,
	})
end

local function compactPower(power: number): string
	if power >= 1000000 then
		return `{string.format("%.1f", power / 1000000)}M`
	elseif power >= 10000 then
		return `{math.round(power / 1000)}K`
	elseif power >= 1000 then
		return `{string.format("%.1f", power / 1000)}K`
	end
	return tostring(math.round(power))
end

local function clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", whole // 3600, (whole % 3600) // 60, whole % 60)
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- The boss's art: its card (full body) or its icon (head).
local function bossArt(bossId: string, card: boolean): string
	local sprite = (SpriteSheets.enemies :: any)[bossId]
	if sprite == nil then
		return ""
	end
	local art = if card then sprite.card else sprite.icon
	return if art then art.image else ""
end

-- Subtle signature VFX art behind a boss on its showcase stage.
local function bossStageVfx(bossId: string): string
	local key = STAGE_VFX[bossId]
	if key == nil then
		return ""
	end
	local sprite = (SpriteSheets.enemies :: any)[bossId]
	local effects = if sprite then sprite.ultimateEffects else nil
	local entry = if effects then effects[key] else nil
	return if entry then entry.image else ""
end

type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

-- Celestial-Rush-style layered rarity gear card (shimmering rim + plate gradient + inner glow + pixelated sprite).
local function buildRarityCard(holder: GuiObject, zIndex: number, iconInset: number, bottomReserve: number?): RarityCard
	holder.BackgroundColor3 = COLORS.White
	holder.BackgroundTransparency = 0
	local rimGradient = SuperheroTheme.gradient(holder, COLORS.White, COLORS.White, 90)
	SuperheroTheme.stroke(holder, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = holder
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate

	local reserve = bottomReserve or 0
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(iconInset, iconInset)
	icon.Size = UDim2.fromScale(1 - iconInset * 2, 1 - iconInset * 2 - reserve)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = zIndex + 2
	icon.Parent = plate

	return {
		plate = plate,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		glow = glow,
		icon = icon,
	}
end

local function showOnRarityCard(card: RarityCard, gearId: string)
	MenuKit.showGear(card.icon, gearId)
	local definition = GearDefinitions[gearId]
	local rarity = if definition then definition.rarity else "Legendary"
	SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
	SuperheroTheme.styleRarityGlow(card.glow, rarity, true)
end

-- The player's data ------------------------------------------------------------------------------

local function heroBonuses(view: PlayerView)
	return EmblemStats.heroBonuses(
		view.gear,
		view.emblems,
		view.heroes,
		PetStats.equippedPassive(view.pets, view.equippedPet)
	)
end

-- Each owned hero's power, with its gear, emblem, Bond and pet (as HeroStats.teamPower counts it).
local function heroPowers(view: PlayerView): { [string]: number }
	local bonuses = heroBonuses(view)
	local powers: { [string]: number } = {}
	for heroId, hero in view.heroes do
		if HeroDefinitions[heroId] then
			powers[heroId] = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId], hero.ascended)
		end
	end
	return powers
end

-- The owned heroes of `origin`, strongest first.
local function heroesOf(menu: OriginBossMenu, origin: Origin): { string }
	local powers: { [string]: number } = menu.powers
	local ids: { string } = {}
	for heroId in powers do
		if HeroDefinitions[heroId].origin == origin then
			table.insert(ids, heroId)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		if powers[a] ~= powers[b] then
			return powers[a] > powers[b]
		end
		return a < b
	end)
	return ids
end

-- The squad FIGHT sends for `origin`: the one picked here, else the one saved with the last fight,
-- else the four strongest (tanks in front, ranged heroes at the back, as Progress.bestTeam).
local function squadOf(menu: OriginBossMenu, origin: Origin): { string }
	local picked = menu.squads[origin]
	if picked then
		return picked
	end
	local view: PlayerView? = menu.view
	local saved = if view then view.originBoss.squads[origin] else nil
	if saved and #saved > 0 then
		local valid: { string } = {}
		for _, heroId in saved do
			local hero = HeroDefinitions[heroId]
			if hero and hero.origin == origin and menu.powers[heroId] and not table.find(valid, heroId) then
				table.insert(valid, heroId)
			end
		end
		if #valid > 0 then
			return valid
		end
	end
	local best = table.move(heroesOf(menu, origin), 1, SQUAD_SIZE, 1, {})
	local powers: { [string]: number } = menu.powers
	table.sort(best, function(a: string, b: string): boolean
		local placeA = ROLE_PLACE[HeroDefinitions[a].role] or 0
		local placeB = ROLE_PLACE[HeroDefinitions[b].role] or 0
		if placeA ~= placeB then
			return placeA < placeB
		end
		return powers[a] > powers[b]
	end)
	return best
end

local function squadPower(menu: OriginBossMenu, squad: { string }): number
	local view: PlayerView? = menu.view
	return if view then HeroStats.teamPower(squad, view.heroes, heroBonuses(view)) else 0
end

local function winsLeft(menu: OriginBossMenu, bossId: string): number
	local view: PlayerView? = menu.view
	return if view then OriginBossRules.winsLeft(view.originBoss, bossId, now()) else OriginBossConfig.WINS_PER_HOUR
end

local function highest(menu: OriginBossMenu, bossId: string): number
	local view: PlayerView? = menu.view
	return if view then view.originBoss.highest[bossId] or 0 else 0
end

-- A piece's chance to drop on a win on tier `index` (OriginBossRules.rollDrop), with `view`'s 2x
-- DROPS counted.
local function dropChance(view: PlayerView?, boss: Boss, index: number, gearId: string): number
	local tier = OriginBossConfig.TIERS[index]
	local place = table.find(boss.items, gearId)
	if place == nil then
		return 0
	end
	local chance = if place <= 3 then tier.legendary / 3 elseif place == 4 then tier.mythic else tier.secret
	return Passes.dropChance(view, chance)
end

local function showToast(menu: OriginBossMenu, message: string, color: Color3?)
	menu.toastVersion += 1
	local version = menu.toastVersion
	local toast: TextLabel = menu.toast
	local toastBg: Frame = menu.toastBg
	toast.Text = message
	toast.TextColor3 = color or COLORS.CrimsonLight
	toastBg.Visible = true
	task.delay(3, function()
		if menu.toastVersion == version then
			toastBg.Visible = false
		end
	end)
end

-- Refreshing --------------------------------------------------------------------------------------

local HOVER_TWEEN = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function applyWedgeVisual(node: any, hovered: boolean, instant: boolean?)
	local ready: boolean = node.ready
	local glowAlpha = if hovered then (if ready then 0.08 else 0.48) else (if ready then 0.84 else 0.96)
	local rimAlpha = if hovered then (if ready then 0.72 else 0.86) else 1.0
	local clearedVeilAlpha = if hovered then 0.24 else 0.34
	local bossTint = if ready
		then (if hovered then COLORS.White else Color3.fromRGB(238, 242, 252))
		else (if hovered then Color3.fromRGB(165, 174, 196) else Color3.fromRGB(118, 125, 148))
	local nameColor = if hovered then COLORS.White elseif ready then COLORS.OffWhite else COLORS.Muted

	node.nameLabel.TextColor3 = nameColor
	node.clearedTag.Visible = (not ready) and hovered
	if instant then
		node.glowMask.ImageTransparency = glowAlpha
		node.rimFlash.ImageTransparency = rimAlpha
		node.clearedMask.ImageTransparency = clearedVeilAlpha
		node.bossImg.ImageColor3 = bossTint
	else
		TweenService:Create(node.glowMask, HOVER_TWEEN, { ImageTransparency = glowAlpha }):Play()
		TweenService:Create(node.rimFlash, HOVER_TWEEN, { ImageTransparency = rimAlpha }):Play()
		TweenService:Create(node.clearedMask, HOVER_TWEEN, { ImageTransparency = clearedVeilAlpha }):Play()
		TweenService:Create(node.bossImg, HOVER_TWEEN, { ImageColor3 = bossTint }):Play()
	end
end

local function setHoveredSlot(menu: OriginBossMenu, slotId: string?)
	if menu.hoveredSlot == slotId then
		return
	end
	local previous = menu.hoveredSlot
	menu.hoveredSlot = slotId
	if previous then
		local prevNode = menu.slotNodes[previous]
		if prevNode then
			applyWedgeVisual(prevNode, false)
		end
	end
	if slotId then
		local nextNode = menu.slotNodes[slotId]
		if nextNode then
			applyWedgeVisual(nextNode, true)
			local originColor = Origins.COLORS[nextNode.boss.origin]
			TweenService:Create(menu.hexGlow, HOVER_TWEEN, {
				ImageColor3 = originColor,
				ImageTransparency = 0.12,
			}):Play()
			TweenService:Create(menu.hexDivider, HOVER_TWEEN, {
				BackgroundColor3 = originColor,
			}):Play()
			menu.hexRule.Text = `{string.upper(nextNode.boss.origin)} SQUAD\nONLY`
			menu.hexRule.TextColor3 = originColor:Lerp(COLORS.White, 0.25)
		end
	else
		TweenService:Create(menu.hexGlow, HOVER_TWEEN, {
			ImageColor3 = COLORS.Gold,
			ImageTransparency = 0.44,
		}):Play()
		TweenService:Create(menu.hexDivider, HOVER_TWEEN, {
			BackgroundColor3 = COLORS.Gold,
		}):Play()
		menu.hexRule.Text = HUB_IDLE_RULE
		menu.hexRule.TextColor3 = COLORS.OffWhite
	end
end

local function refreshTimers(menu: OriginBossMenu)
	local reset = clock(OriginBossRules.secondsToReset(now()))
	menu.ringReset.Text = reset
	menu.resetLabel.Text = reset
	for _, boss in OriginBossDefinitions.BOSSES do
		local ready = winsLeft(menu, boss.id) > 0
		local node = menu.nodes[boss.id]
		if node then
			node.ready = ready
			node.clearedMask.Visible = not ready
			applyWedgeVisual(node, menu.hoveredSlot == node.slot, true)
		end
		if menu.bossId == boss.id then
			menu.winsLabel.Text = if ready then "1 WIN" else "CLEARED"
			menu.winsLabel.TextColor3 = if ready then COLORS.EmeraldLight else COLORS.CrimsonLight
			menu.winsIcon.Image = if ready then UiIcons.Spark else UiIcons.Check
			menu.winsIcon.ImageColor3 = if ready then COLORS.EmeraldLight else COLORS.CrimsonLight
			-- A locked tier can be opened to look at (owner, 2026-12-16); FIGHT says LOCKED there.
			local locked = menu.tier > highest(menu, boss.id) + 1
			local state = if locked then "LOCKED" elseif ready then "FIGHT" else "CLEARED"
			if menu.fightState ~= state then
				menu.fightState = state
				menu.fight.setText(state)
				menu.fight.setPalette(if state == "FIGHT" then FIGHT_PALETTE else MUTED_PALETTE)
			end
		end
	end
end

-- Why the shown tier can't be fought yet, or nil if it's open.
local function lockedReason(menu: OriginBossMenu): string?
	if menu.bossId == nil or menu.tier <= highest(menu, menu.bossId) + 1 then
		return nil
	end
	local before = OriginBossConfig.TIERS[menu.tier - 1]
	return `BEAT {string.upper(before.name)} TO UNLOCK {string.upper(OriginBossConfig.TIERS[menu.tier].name)}`
end

local function closeItemPopup(menu: OriginBossMenu)
	if menu.itemShade then
		menu.itemShade.Visible = false
	end
end

local function openItemPopup(menu: OriginBossMenu, boss: Boss, gearId: string)
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return
	end
	menu.piece = gearId
	local rarity = definition.rarity
	local rarityColor = COLORS.Rarity[rarity] or COLORS.Steel
	local originColor = Origins.COLORS[boss.origin]

	showOnRarityCard(menu.itemCard, gearId)
	SuperheroTheme.setRarityBadge(menu.itemBadge, rarity)
	menu.itemCardStroke.Color = rarityColor
	menu.itemSlotLabel.Text = string.upper(definition.slot)
	menu.itemName.Text = string.upper(definition.name)
	menu.itemName.TextColor3 = rarityColor

	local odds = MenuKit.dropPercent(dropChance(menu.view, boss, menu.tier, gearId))
	menu.itemChance.Text = `{odds}  •  {string.upper(OriginBossConfig.TIERS[menu.tier].name)}`
	menu.itemChance.TextColor3 = rarityColor

	menu.itemOriginIcon.Image = UiIcons.Origins[boss.origin]
	menu.itemOriginBonus.Text = `+25% PASSIVE ON {string.upper(boss.origin)}`
	menu.itemOriginBonus.TextColor3 = originColor:Lerp(COLORS.White, 0.2)
	menu.itemOriginStroke.Color = originColor

	-- Its main stat at grade S, and how many random ones it rolls
	local statsRow: Frame = menu.itemStatsRow
	for _, child in statsRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local statLines = GearStats.preview(gearId)
	for order, statText in statLines do
		local chip = Instance.new("Frame")
		chip.Name = `Stat{order}`
		chip.BackgroundColor3 = COLORS.Track
		chip.BorderSizePixel = 0
		chip.AutomaticSize = Enum.AutomaticSize.X
		chip.Size = UDim2.fromScale(0, 0.78)
		chip.LayoutOrder = order
		chip.ZIndex = Z + 28
		chip.Parent = statsRow
		SuperheroTheme.corner(chip, 3)
		SuperheroTheme.stroke(chip, COLORS.SteelDeep, 1.4)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = chip
		local statLbl = Instance.new("TextLabel")
		statLbl.Name = "Text"
		statLbl.BackgroundTransparency = 1
		statLbl.Font = Enum.Font.Arcade
		statLbl.Text = statText
		statLbl.TextColor3 = COLORS.EmeraldLight
		statLbl.TextSize = menu.popupStatSize or 15
		statLbl.AutomaticSize = Enum.AutomaticSize.X
		statLbl.Size = UDim2.fromScale(0, 1)
		statLbl.ZIndex = Z + 29
		statLbl.Parent = chip
		local outline = Instance.new("UIStroke")
		outline.Color = COLORS.Ink
		outline.Thickness = 1.4
		outline.Parent = statLbl
	end

	local passiveName, passiveText = GearStats.describePassive(gearId, 1, boss.origin)
	local abilityName, abilityText, cooldown = GearStats.describeAbility(gearId, 1)

	local bodyPx = menu.dossierBodySize or 15
	menu.itemPassiveBox.Visible = passiveName ~= nil
	if passiveName then
		menu.itemPassiveTitle.Text = string.upper(passiveName)
		menu.itemPassiveTitle.TextSize = bodyPx + 2
		menu.itemPassiveBody.RichText = true
		StatusTip.attach(menu.itemPassiveBody)
		menu.itemPassiveBody.Text = StatusEffects.richText(passiveText or "")
		menu.itemPassiveBody.TextSize = bodyPx
	end
	menu.itemAbilityBox.Visible = abilityName ~= nil
	if abilityName then
		menu.itemAbilityTitle.Text = `{string.upper(abilityName)}  •  {cooldown}S`
		menu.itemAbilityTitle.TextSize = bodyPx + 2
		menu.itemAbilityBody.RichText = true
		StatusTip.attach(menu.itemAbilityBody)
		menu.itemAbilityBody.Text = StatusEffects.richText(abilityText or "")
		menu.itemAbilityBody.TextSize = bodyPx
	end

	menu.itemDescScroll.CanvasPosition = Vector2.zero
	menu.itemShade.Visible = true
	menu.itemPanelScale.Scale = 0.93
	TweenService:Create(menu.itemPanelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function refreshSquad(menu: OriginBossMenu, boss: Boss)
	local squad = squadOf(menu, boss.origin)
	for index, slot in menu.slots do
		local heroId = squad[index]
		local def = if heroId then HeroDefinitions[heroId] else nil
		local hero = if menu.view and heroId then menu.view.heroes[heroId] else nil
		MenuKit.showArt(slot.art, heroId, true, false, if hero then hero.skin else nil)
		slot.plus.Visible = heroId == nil
		if heroId and def then
			slot.level.Text = if hero then `LV {hero.level}` else ""
			slot.levelBg.Visible = true
			slot.roleIcon.Image = UiIcons.Roles[def.role] or ""
			slot.roleIcon.Visible = true
			SuperheroTheme.styleRarityRim(slot.rimGradient, def.rarity)
			SuperheroTheme.styleRarityPlate(slot.plateGradient, def.rarity)
			SuperheroTheme.styleRarityGlow(slot.glow, def.rarity, true)
		else
			slot.level.Text = ""
			slot.levelBg.Visible = false
			slot.roleIcon.Visible = false
			SuperheroTheme.stopRarityShimmer(slot.rimGradient)
			slot.rimGradient.Rotation = 90
			slot.rimGradient.Color = ColorSequence.new(COLORS.Steel, COLORS.SteelDeep)
			slot.plateGradient.Rotation = 90
			slot.plateGradient.Color = ColorSequence.new(COLORS.PlateBottom, COLORS.Inset)
			SuperheroTheme.styleRarityGlow(slot.glow, "Rare", false)
		end
	end
	local power = squadPower(menu, squad)
	local tier = OriginBossConfig.TIERS[menu.tier]
	local ratio = if tier.power > 0 then math.clamp(power / tier.power, 0, 1) else 1
	local color = if power >= tier.power
		then COLORS.EmeraldLight
		elseif power >= tier.power * 0.7 then COLORS.AmberLight
		else COLORS.CrimsonLight
	local barMain = if power >= tier.power
		then COLORS.Emerald
		elseif power >= tier.power * 0.7 then COLORS.Amber
		else COLORS.Crimson

	menu.squadPower.Text = compactPower(power)
	menu.squadPower.TextColor3 = color
	menu.powerCurrent.Text = compactPower(power)
	menu.powerCurrent.TextColor3 = color
	menu.powerTarget.Text = `/ {compactPower(tier.power)}`
	menu.powerBarGrad.Color = ColorSequence.new(color, barMain)
	TweenService:Create(
		menu.powerBarFill,
		TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(math.max(0.03, ratio), 1) }
	):Play()
end

local function refreshDossier(menu: OriginBossMenu)
	local boss = OriginBossDefinitions.byId[menu.bossId]
	if boss == nil then
		return
	end
	local originColor = Origins.COLORS[boss.origin]
	menu.portrait.Image = bossArt(boss.id, true)
	menu.stageVfx.Image = bossStageVfx(boss.id)
	menu.stageVfx.ImageColor3 = originColor:Lerp(COLORS.White, 0.35)
	local slice = ORIGIN_FRAMES[boss.origin] or RAID_FRAMES.Steel
	menu.stageArmor.setFrame(slice)
	menu.stageArmor.overlay.ImageColor3 = if slice == RAID_FRAMES.Steel
		then originColor:Lerp(COLORS.White, 0.18)
		else COLORS.White
	menu.stageBgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, originColor:Lerp(COLORS.NavyTop, 0.70)),
		ColorSequenceKeypoint.new(0.6, COLORS.NavyBottom),
		ColorSequenceKeypoint.new(1, COLORS.Track),
	})
	menu.stageHalo.BackgroundColor3 = originColor
	menu.bossTitle.Text = boss.title
	menu.bossTitle.TextColor3 = originColor:Lerp(COLORS.White, 0.22)
	menu.originIcon.Image = UiIcons.Origins[boss.origin]
	menu.originName.Text = string.upper(boss.origin)
	menu.originName.TextColor3 = originColor:Lerp(COLORS.White, 0.2)
	menu.originPillStroke.Color = originColor
	menu.squadOriginIcon.Image = UiIcons.Origins[boss.origin]
	menu.infoAccent.BackgroundColor3 = originColor

	local open = highest(menu, boss.id) + 1
	for index, entry in menu.tierTabs do
		local tier = OriginBossConfig.TIERS[index]
		local name = string.upper(tier.name)
		local locked = index > open
		entry.tab.setText(name)
		entry.lock.Visible = locked
		entry.tab.label.Position = if locked then UDim2.fromScale(0.24, 0.12) else UDim2.fromScale(0.08, 0.12)
		entry.tab.label.Size = if locked then UDim2.fromScale(0.70, 0.64) else UDim2.fromScale(0.84, 0.64)
		-- The tier on show is gold even when it's locked (it can be opened to look at); the lock stays.
		if index == menu.tier then
			entry.tab.setPalette(GOLD_PALETTE)
		else
			entry.tab.setPalette(if locked then MUTED_PALETTE else TAB_OFF)
		end
	end

	local tier = OriginBossConfig.TIERS[menu.tier]
	menu.bossLevel.Text = `LV {tier.level}`
	local key = `{boss.id}/{tier.name}`
	local firstPaid = menu.view and menu.view.originBoss.firstPaid[key]
	-- The gems with VIP and 2x GEMS counted, as a win pays them (OriginBossProgress).
	menu.rewardGems.Text = tostring(Passes.gems(menu.view, tier.gems))
	menu.rewardOre.Text = tostring(Passes.ore(menu.view, tier.ore))
	menu.rewardFirstChip.Visible = not firstPaid
	menu.rewardFirstLabel.Text = `+{Passes.gems(menu.view, tier.first)} 1ST`

	for index, tab in menu.infoTabs do
		tab.setPalette(if INFO_TABS[index].key == menu.info then TAB_ON else TAB_OFF)
	end
	local heading, body
	if menu.info == "Trait" then
		heading, body = string.upper(boss.traitName), boss.trait
	elseif menu.info == "Ultimate" then
		heading, body = string.upper(boss.specialName), boss.special
	elseif menu.info == "Twist" then
		heading, body = string.upper(boss.twistName), boss.twist
	else
		heading = "BATTLE TIPS"
		body =
			`{boss.tip}\n\nAfter 75s: FURY increases boss damage & speed every 10s. Bosses can't be stunned. Losses cost no win.`
	end
	menu.infoHeading.Text = heading
	menu.infoBody.RichText = true
	StatusTip.attach(menu.infoBody)
	-- Only another text starts at the top: every save update comes through here too.
	local infoText = StatusEffects.richText(body)
	if menu.infoBody.Text ~= infoText then
		menu.infoBody.Text = infoText
		menu.infoScroll.CanvasPosition = Vector2.zero
	end

	for index, card in menu.pieceCards do
		local gearId = boss.items[index]
		local definition = GearDefinitions[gearId]
		card.gearId = gearId
		card.rarity = if definition then definition.rarity else "Legendary"
		showOnRarityCard(card.rarityCard, gearId)
		local chance = dropChance(menu.view, boss, menu.tier, gearId)
		card.odds.Text = if chance > 0 then MenuKit.dropPercent(chance) else "--"
		card.odds.TextColor3 = if chance > 0
			then (COLORS.Rarity[card.rarity] or COLORS.OffWhite):Lerp(COLORS.White, 0.35)
			else COLORS.Muted
	end
	refreshSquad(menu, boss)
	refreshTimers(menu)
end

local function refresh(menu: OriginBossMenu)
	local view: PlayerView? = menu.view
	menu.powers = if view then heroPowers(view) else {}
	refreshTimers(menu)
	if menu.bossId then
		refreshDossier(menu)
	end
end

local function showRing(menu: OriginBossMenu)
	menu.bossId = nil
	menu.pressedSlot = nil
	setHoveredSlot(menu, nil)
	closeItemPopup(menu)
	menu.pickerShade.Visible = false
	menu.ringPage.Visible = true
	menu.dossierPage.Visible = false
	menu.modal.titleLabel.Text = "ORIGIN BOSS"
	refreshTimers(menu)
end

local function showDossier(menu: OriginBossMenu, bossId: string, tier: number?)
	local boss = OriginBossDefinitions.byId[bossId]
	if boss == nil then
		return
	end
	menu.bossId = bossId
	menu.tier = tier or math.min(highest(menu, bossId) + 1, #OriginBossConfig.TIERS)
	menu.info = "Trait"
	menu.piece = boss.items[1]
	closeItemPopup(menu)
	menu.pickerShade.Visible = false
	menu.ringPage.Visible = false
	menu.dossierPage.Visible = true
	menu.modal.titleLabel.Text = string.upper(boss.name)
	refreshDossier(menu)
end

-- The squad picker --------------------------------------------------------------------------------

local function closePicker(menu: OriginBossMenu)
	menu.pickerShade.Visible = false
end

-- Puts `heroId` in slot `slot` of the boss's origin's squad: a hero already in it swaps places, and a
-- slot past the end adds it there.
local function place(menu: OriginBossMenu, origin: Origin, slot: number, heroId: string)
	local squad = table.clone(squadOf(menu, origin))
	local at = table.find(squad, heroId)
	if slot > #squad then
		if at then
			table.remove(squad, at)
		end
		table.insert(squad, heroId)
	else
		if at then
			squad[at] = squad[slot]
		end
		squad[slot] = heroId
	end
	menu.squads[origin] = squad
end

local PICKER_STAR_WIDTH = 0.135

local function refreshPickerDetail(menu: OriginBossMenu)
	local heroId: string? = menu.pickerSelected
	local boss = OriginBossDefinitions.byId[menu.bossId]
	local view: PlayerView? = menu.view
	local def = if heroId then HeroDefinitions[heroId] else nil
	local hero = if heroId and view then view.heroes[heroId] else nil
	local hasHero = heroId ~= nil and def ~= nil and hero ~= nil and boss ~= nil

	menu.pickerDetailContent.Visible = hasHero
	menu.pickerDetailEmpty.Visible = not hasHero
	if not hasHero or heroId == nil or def == nil or hero == nil or boss == nil or view == nil then
		return
	end

	-- Highlight selected card in grid
	for _, tileInfo in menu.pickerTiles do
		local isSelected = tileInfo.heroId == heroId
		tileInfo.selectStroke.Enabled = isSelected
	end

	local squad = squadOf(menu, boss.origin)
	local target: number = menu.pickerSlot
	local at = table.find(squad, heroId)
	local shortTarget = TeamSlots.SHORT[target] or `S{target}`

	menu.pickerDetailName.Text = string.upper(HeroStats.displayName(heroId, hero.ascended))
	SuperheroTheme.setRarityBadge(menu.pickerDetailRarity, def.rarity)
	SuperheroTheme.styleRarityRim(menu.pickerDetailRimGrad, def.rarity)
	SuperheroTheme.styleRarityPlate(menu.pickerDetailPlateGrad, def.rarity)
	SuperheroTheme.styleRarityGlow(menu.pickerDetailGlow, def.rarity, true)
	MenuKit.showArt(menu.pickerDetailArt, heroId, true, false, hero.skin)

	menu.pickerDetailRole.Image = UiIcons.Roles[def.role] or ""
	menu.pickerDetailOrigin.Image = UiIcons.Origins[def.origin] or ""

	local emblemId = view.emblems and view.emblems[heroId]
	local hasEmblem = emblemId ~= nil and EmblemDefinitions[emblemId] ~= nil
	menu.pickerDetailEmblem.Visible = hasEmblem
	MenuKit.showEmblem(menu.pickerDetailEmblem, if hasEmblem then emblemId else nil)

	MenuKit.showStars(menu.pickerDetailStars, def.rarity, PICKER_STAR_WIDTH)

	local grade = hero.grade or 0
	menu.pickerDetailGrade.Visible = grade > 0
	SuperheroTheme.styleHeroGrade(menu.pickerDetailGrade, grade, COLORS.GoldLight)
	if grade > 0 then
		menu.pickerDetailGrade.Text = `+{grade}`
	end

	local level = hero.level or 1
	local bondLevel = hero.bondLevel or 1
	local bonus = EmblemStats.heroBonus(view.gear, view.emblems, heroId, bondLevel, hero.skin)
	bonus = HeroStats.addBonuses(
		bonus :: any,
		PetStats.equippedPassive(view.pets, view.equippedPet) :: any,
		TeamUps.bonus(squad, heroId)
	)
	local stats = HeroStats.stats(heroId, level, grade, bonus, hero.ascended)
	local power = HeroStats.power(heroId, level, grade, bonus, hero.ascended)
	local rangeKind = if stats.range > BattleConfig.MELEE_RANGE then "RANGED" else "MELEE"

	menu.pickerDetailLevel.Text = `LV {level} / {HeroStats.MAX_LEVEL}`
	menu.pickerDetailCombat.Text = `{string.upper(def.role)}  •  {rangeKind}`
	menu.pickerDetailHp.Text = SuperheroTheme.withCommas(stats.maxHp)
	menu.pickerDetailAtk.Text = SuperheroTheme.withCommas(stats.attack)
	menu.pickerDetailPwr.Text = SuperheroTheme.withCommas(power)
	menu.pickerDetailExtra.Text =
		`SPD {string.format("%.2f", 1 / stats.attackInterval)}/S  •  CRIT {math.round(stats.critChance * 100)}%`

	if at then
		local atShort = TeamSlots.SHORT[at] or `S{at}`
		menu.pickerDetailSlotBadge.Visible = true
		menu.pickerDetailSlotLabel.Text = `IN SQUAD: {atShort}`
		menu.pickerDetailSlotStroke.Color = if at <= 2 then COLORS.Gold else COLORS.Cyan
	else
		menu.pickerDetailSlotBadge.Visible = false
	end

	AbilitySwitch.show(menu.pickerAbilitySwitch, heroId, hero.ascended, squad)

	if at == target then
		menu.pickerAction.setText(`REMOVE ({shortTarget})`)
		menu.pickerAction.setPalette(FIGHT_PALETTE)
	elseif at ~= nil then
		local fromShort = TeamSlots.SHORT[at] or `S{at}`
		menu.pickerAction.setText(`SWAP {fromShort} → {shortTarget}`)
		menu.pickerAction.setPalette(GOLD_PALETTE)
	else
		menu.pickerAction.setText(`ASSIGN TO {shortTarget}`)
		menu.pickerAction.setPalette(EMERALD_PALETTE)
	end
end

local function openPicker(menu: OriginBossMenu, slot: number)
	local boss = OriginBossDefinitions.byId[menu.bossId]
	if boss == nil then
		return
	end
	local origin = boss.origin
	local originColor = Origins.COLORS[origin]
	local squad = squadOf(menu, origin)
	local target = math.min(slot, #squad + 1)
	local list: ScrollingFrame = menu.pickerList
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	menu.pickerTiles = {}

	local ids = heroesOf(menu, origin)
	local fullName = TeamSlots.NAMES[target] or `SLOT {target}`
	local shortName = TeamSlots.SHORT[target] or `S{target}`
	menu.pickerOriginIcon.Image = UiIcons.Origins[origin]
	menu.pickerTitle.Text = `{fullName} ({shortName})  •  {string.upper(origin)}`
	menu.pickerTitle.TextColor3 = originColor:Lerp(COLORS.White, 0.25)
	menu.pickerPanelStroke.Color = originColor
	menu.pickerEmpty.Visible = #ids == 0
	menu.pickerEmpty.Text = `NO {string.upper(origin)} HEROES OWNED`
	menu.pickerRemove.root.Visible = target <= #squad

	local cardNamePx = menu.pickerNameSize or 12
	local cardMetaPx = menu.pickerMetaSize or 11
	local lastClickHero: string? = nil
	local lastClickTime = 0

	for order, heroId in ids do
		local definition = HeroDefinitions[heroId]
		local hero = menu.view and menu.view.heroes[heroId]
		local at = table.find(squad, heroId)
		local rarity = definition.rarity

		local tile = Instance.new("TextButton")
		tile.Name = heroId
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.BackgroundColor3 = COLORS.White
		tile.BorderSizePixel = 0
		tile.LayoutOrder = order
		tile.ZIndex = Z + 23
		tile.Parent = list
		SuperheroTheme.corner(tile, 4)
		local rimGrad = SuperheroTheme.gradient(tile, COLORS.White, COLORS.White, 90)
		SuperheroTheme.styleRarityRim(rimGrad, rarity)
		SuperheroTheme.stroke(tile, COLORS.Ink, 1.8)

		-- Bright golden selection outline when currently inspected in the right panel
		local selectOutline = Instance.new("Frame")
		selectOutline.Name = "SelectRing"
		selectOutline.BackgroundTransparency = 1
		selectOutline.Position = UDim2.fromOffset(-1, -1)
		selectOutline.Size = UDim2.new(1, 2, 1, 2)
		selectOutline.ZIndex = Z + 28
		selectOutline.Parent = tile
		SuperheroTheme.corner(selectOutline, 5)
		local selectStroke = SuperheroTheme.stroke(selectOutline, COLORS.GoldLight, 2.5)
		selectStroke.Enabled = false

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ClipsDescendants = true
		plate.ZIndex = Z + 24
		plate.Parent = tile
		SuperheroTheme.corner(plate, 3)
		local plateGrad = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
		SuperheroTheme.styleRarityPlate(plateGrad, rarity)

		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.BorderSizePixel = 0
		glow.Size = UDim2.fromScale(1, 1)
		glow.ZIndex = Z + 24
		glow.Parent = plate
		SuperheroTheme.styleRarityGlow(glow, rarity, true)

		local art = MenuKit.portrait("Art", UDim2.fromScale(0.08, 0.06), UDim2.fromScale(0.84, 0.60), plate, false)
		art.ZIndex = Z + 25
		MenuKit.showArt(art, heroId, true, false, if hero then hero.skin else nil)

		-- Top-right Role icon + optional Emblem icon underneath
		local roleImg = SuperheroTheme.icon(
			"Role",
			UiIcons.Roles[definition.role] or "",
			UDim2.fromScale(0.95, 0.04),
			UDim2.fromScale(0.24, 0.18),
			plate,
			true
		)
		roleImg.AnchorPoint = Vector2.new(1, 0)
		roleImg.ZIndex = Z + 26

		local emblemId = menu.view and menu.view.emblems and menu.view.emblems[heroId]
		if emblemId and EmblemDefinitions[emblemId] then
			local emb =
				MenuKit.portrait("Emblem", UDim2.fromScale(0.95, 0.24), UDim2.fromScale(0.25, 0.19), plate, true)
			emb.AnchorPoint = Vector2.new(1, 0)
			emb.ZIndex = Z + 26
			MenuKit.showEmblem(emb, emblemId)
		end

		-- Top-left Formation Badge (FL / FR / BL / BR) when already in this origin's squad
		if at then
			local badge = Instance.new("Frame")
			badge.Name = "SlotBadge"
			badge.BackgroundColor3 = COLORS.Ink
			badge.BackgroundTransparency = 0.12
			badge.BorderSizePixel = 0
			badge.Position = UDim2.fromScale(0.05, 0.04)
			badge.Size = UDim2.fromScale(0.36, 0.17)
			badge.ZIndex = Z + 26
			badge.Parent = plate
			SuperheroTheme.corner(badge, 3)
			local isFront = at <= 2
			SuperheroTheme.stroke(
				badge,
				if at == target then COLORS.GoldLight elseif isFront then COLORS.Gold else COLORS.Cyan,
				1.5
			)
			local mark = label(
				"SlotText",
				TeamSlots.SHORT[at] or `S{at}`,
				if at == target then COLORS.GoldLight elseif isFront then COLORS.GoldLight else COLORS.CyanLight,
				UDim2.fromScale(0.04, 0.08),
				UDim2.fromScale(0.92, 0.84),
				badge,
				nil,
				1.4
			)
			mark.ZIndex = Z + 27
		end

		-- Dark readable footer with consistent pixel font sizes (zero erratic shrinkage!)
		local footer = Instance.new("Frame")
		footer.Name = "Footer"
		footer.BackgroundColor3 = COLORS.Ink
		footer.BackgroundTransparency = 0.22
		footer.BorderSizePixel = 0
		footer.Position = UDim2.fromScale(0, 0.67)
		footer.Size = UDim2.fromScale(1, 0.33)
		footer.ZIndex = Z + 26
		footer.Parent = plate

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "Name"
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.Arcade
		nameLbl.Text = string.upper(definition.name)
		nameLbl.TextColor3 = COLORS.White
		nameLbl.TextScaled = false
		nameLbl.TextSize = cardNamePx
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.TextXAlignment = Enum.TextXAlignment.Center
		nameLbl.Position = UDim2.fromScale(0.04, 0.06)
		nameLbl.Size = UDim2.fromScale(0.92, 0.44)
		nameLbl.ZIndex = Z + 27
		nameLbl.Parent = footer
		local nameStroke = Instance.new("UIStroke")
		nameStroke.Color = COLORS.Ink
		nameStroke.Thickness = 1.4
		nameStroke.Parent = nameLbl

		-- Bottom telemetry row: [⚡] 757 on left, LV 1 on right
		local pwrIc = SuperheroTheme.icon(
			"PwrIcon",
			UiIcons.Power,
			UDim2.fromScale(0.05, 0.72),
			UDim2.fromScale(0.14, 0.38),
			footer,
			true
		)
		pwrIc.AnchorPoint = Vector2.new(0, 0.5)
		pwrIc.ZIndex = Z + 27

		local pwrLbl = Instance.new("TextLabel")
		pwrLbl.Name = "Power"
		pwrLbl.BackgroundTransparency = 1
		pwrLbl.Font = Enum.Font.Arcade
		pwrLbl.Text = compactPower(menu.powers[heroId] or 0)
		pwrLbl.TextColor3 = COLORS.GoldLight
		pwrLbl.TextScaled = false
		pwrLbl.TextSize = cardMetaPx
		pwrLbl.TextXAlignment = Enum.TextXAlignment.Left
		pwrLbl.Position = UDim2.fromScale(0.20, 0.50)
		pwrLbl.Size = UDim2.fromScale(0.42, 0.44)
		pwrLbl.ZIndex = Z + 27
		pwrLbl.Parent = footer
		local pwrStroke = Instance.new("UIStroke")
		pwrStroke.Color = COLORS.Ink
		pwrStroke.Thickness = 1.2
		pwrStroke.Parent = pwrLbl

		local lvLbl = Instance.new("TextLabel")
		lvLbl.Name = "Level"
		lvLbl.BackgroundTransparency = 1
		lvLbl.Font = Enum.Font.Arcade
		lvLbl.Text = `LV {if hero then hero.level else 1}`
		lvLbl.TextColor3 = COLORS.OffWhite
		lvLbl.TextScaled = false
		lvLbl.TextSize = cardMetaPx
		lvLbl.TextXAlignment = Enum.TextXAlignment.Right
		lvLbl.Position = UDim2.fromScale(0.56, 0.50)
		lvLbl.Size = UDim2.fromScale(0.39, 0.44)
		lvLbl.ZIndex = Z + 27
		lvLbl.Parent = footer
		local lvStroke = Instance.new("UIStroke")
		lvStroke.Color = COLORS.Ink
		lvStroke.Thickness = 1.2
		lvStroke.Parent = lvLbl

		tile.MouseEnter:Connect(function()
			SoundPlayer.play("ui_hover")
		end)

		tile.Activated:Connect(function()
			local clickNow = os.clock()
			SoundPlayer.play("ui_click")
			if lastClickHero == heroId and (clickNow - lastClickTime) < 0.38 then
				-- Double-click shortcut: assign immediately!
				place(menu, origin, target, heroId)
				closePicker(menu)
				refreshDossier(menu)
				return
			end
			lastClickHero = heroId
			lastClickTime = clickNow
			menu.pickerSelected = heroId
			refreshPickerDetail(menu)
		end)

		table.insert(menu.pickerTiles, {
			heroId = heroId,
			selectStroke = selectStroke,
			nameLbl = nameLbl,
			pwrLbl = pwrLbl,
			lvLbl = lvLbl,
		})
	end

	menu.pickerSlot = target
	menu.pickerSelected = squad[target] or ids[1]
	menu.pickerList.CanvasPosition = Vector2.zero
	menu.pickerShade.Visible = true
	menu.pickerPanelScale.Scale = 0.94
	TweenService:Create(menu.pickerPanelScale, TweenInfo.new(0.14, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	refreshPickerDetail(menu)
end

-- Building the pages ------------------------------------------------------------------------------

local function buildRingPage(menu: OriginBossMenu, content: Frame)
	local page = Instance.new("Frame")
	page.Name = "RingPage"
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.ClipsDescendants = true
	page.ZIndex = Z
	page.Parent = content
	menu.ringPage = page

	local bossByOrigin: { [Origin]: Boss } = {}
	for _, boss in OriginBossDefinitions.BOSSES do
		bossByOrigin[boss.origin] = boss
	end

	-- 1) 6-panel Comic-Tech radial backdrop (dithered gradients, halftones, speedlines & motifs)
	local backdrop = Instance.new("ImageLabel")
	backdrop.Name = "HubBackdrop"
	backdrop.BackgroundTransparency = 1
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Image = UiIcons.OriginHub.Backdrop
	backdrop.ScaleType = Enum.ScaleType.Stretch
	backdrop.ResampleMode = Enum.ResamplerMode.Pixelated
	backdrop.ZIndex = Z
	backdrop.Parent = page

	-- 2) Per-wedge interactive glow, uniform polygon-clipped boss bust, origin emblem & cleared veil
	menu.nodes = {}
	menu.slotNodes = {}

	for _, spec in HUB_SLOTS do
		local boss = bossByOrigin[spec.origin]
		if boss == nil then
			continue
		end
		local originColor = Origins.COLORS[boss.origin]
		local maskImage = UiIcons.OriginHub.Wedges[spec.slot]
		local bossImage = UiIcons.OriginHub.Bosses[spec.slot]
		local mb = spec.maskBox
		local bb = spec.bossBox

		-- Subtle resting / electric hover origin wash behind the boss bust (exact irregular polygon)
		local glowMask = Instance.new("ImageLabel")
		glowMask.Name = `Glow_{spec.slot}`
		glowMask.BackgroundTransparency = 1
		glowMask.Position = UDim2.fromScale(mb[1], mb[2])
		glowMask.Size = UDim2.fromScale(mb[3], mb[4])
		glowMask.Image = maskImage
		glowMask.ImageColor3 = originColor:Lerp(COLORS.White, 0.28)
		glowMask.ImageTransparency = 0.84
		glowMask.ScaleType = Enum.ScaleType.Stretch
		glowMask.ResampleMode = Enum.ResamplerMode.Pixelated
		glowMask.ZIndex = Z + 1
		glowMask.Parent = page

		-- Uniform-scale close-up boss bust portrait, polygon-clipped cleanly behind comic gutters
		local bossImg = Instance.new("ImageLabel")
		bossImg.Name = `BossBust_{boss.id}`
		bossImg.BackgroundTransparency = 1
		bossImg.Position = UDim2.fromScale(bb[1], bb[2])
		bossImg.Size = UDim2.fromScale(bb[3], bb[4])
		bossImg.Image = bossImage
		bossImg.ScaleType = Enum.ScaleType.Stretch
		bossImg.ResampleMode = Enum.ResamplerMode.Default
		bossImg.ZIndex = Z + 2
		bossImg.Parent = page

		-- Foreground luminous rim flash over the bust edge on hover
		local rimFlash = Instance.new("ImageLabel")
		rimFlash.Name = `RimFlash_{spec.slot}`
		rimFlash.BackgroundTransparency = 1
		rimFlash.Position = UDim2.fromScale(mb[1], mb[2])
		rimFlash.Size = UDim2.fromScale(mb[3], mb[4])
		rimFlash.Image = maskImage
		rimFlash.ImageColor3 = originColor:Lerp(COLORS.White, 0.55)
		rimFlash.ImageTransparency = 1
		rimFlash.ScaleType = Enum.ScaleType.Stretch
		rimFlash.ResampleMode = Enum.ResamplerMode.Pixelated
		rimFlash.ZIndex = Z + 3
		rimFlash.Parent = page

		-- Dark polygon veil shown only when this boss is CLEARED this hour
		local clearedMask = Instance.new("ImageLabel")
		clearedMask.Name = `Cleared_{spec.slot}`
		clearedMask.BackgroundTransparency = 1
		clearedMask.Position = UDim2.fromScale(mb[1], mb[2])
		clearedMask.Size = UDim2.fromScale(mb[3], mb[4])
		clearedMask.Image = maskImage
		clearedMask.ImageColor3 = COLORS.Ink
		clearedMask.ImageTransparency = 0.42
		clearedMask.ScaleType = Enum.ScaleType.Stretch
		clearedMask.ResampleMode = Enum.ResamplerMode.Pixelated
		clearedMask.Visible = false
		clearedMask.ZIndex = Z + 4
		clearedMask.Parent = page

		-- Crisp Origin 16-bit emblem with soft drop shadow
		local iconShadow = SuperheroTheme.icon(
			`OriginShadow_{spec.slot}`,
			UiIcons.Origins[boss.origin],
			UDim2.new(spec.iconPos.X.Scale, 2, spec.iconPos.Y.Scale, 3),
			spec.iconSize,
			page,
			true
		)
		iconShadow.AnchorPoint = Vector2.new(0.5, 0.5)
		iconShadow.ImageColor3 = COLORS.Ink
		iconShadow.ImageTransparency = 0.35
		iconShadow.ZIndex = Z + 5

		local originIcon = SuperheroTheme.icon(
			`OriginIcon_{spec.slot}`,
			UiIcons.Origins[boss.origin],
			spec.iconPos,
			spec.iconSize,
			page,
			true
		)
		originIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		originIcon.ZIndex = Z + 6

		-- Minimal Boss Name (unified pixel TextSize across all 6 bosses, heavy comic ink outline)
		local nameLabel = label(
			`Name_{boss.id}`,
			string.upper(boss.name),
			COLORS.OffWhite,
			spec.namePos,
			spec.nameSize,
			page,
			spec.nameAlign,
			2.4
		)
		nameLabel.TextScaled = false
		nameLabel.TextSize = 18
		nameLabel.ZIndex = Z + 6

		-- Hover-only "✓ CLEARED" indicator shown exclusively when hovering a cleared wedge
		local clearedTag = Instance.new("Frame")
		clearedTag.Name = `ClearedTag_{boss.id}`
		clearedTag.BackgroundTransparency = 1
		clearedTag.Position = spec.statusPos
		clearedTag.Size = spec.statusSize
		clearedTag.Visible = false
		clearedTag.ZIndex = Z + 6
		clearedTag.Parent = page

		local tagLayout = Instance.new("UIListLayout")
		tagLayout.FillDirection = Enum.FillDirection.Horizontal
		tagLayout.HorizontalAlignment = spec.statusAlign
		tagLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		tagLayout.SortOrder = Enum.SortOrder.LayoutOrder
		tagLayout.Padding = UDim.new(0.04, 0)
		tagLayout.Parent = clearedTag

		local checkIcon = Instance.new("ImageLabel")
		checkIcon.Name = "ClearedCheck"
		checkIcon.BackgroundTransparency = 1
		checkIcon.Image = UiIcons.Check
		checkIcon.ScaleType = Enum.ScaleType.Fit
		checkIcon.ResampleMode = Enum.ResamplerMode.Pixelated
		checkIcon.Size = UDim2.fromScale(0.16, 0.78)
		checkIcon.LayoutOrder = 1
		checkIcon.ZIndex = Z + 6
		checkIcon.Parent = clearedTag
		local checkAspect = Instance.new("UIAspectRatioConstraint")
		checkAspect.AspectRatio = 1
		checkAspect.Parent = checkIcon

		local clearedLabel = SuperheroTheme.text(
			"ClearedLabel",
			"CLEARED",
			COLORS.EmeraldLight,
			UDim2.new(),
			UDim2.fromScale(0.76, 0.90),
			clearedTag,
			{
				align = if spec.statusAlign == Enum.HorizontalAlignment.Left
					then Enum.TextXAlignment.Left
					else Enum.TextXAlignment.Right,
				strokeThickness = 2,
				zIndex = Z + 6,
			}
		)
		clearedLabel.LayoutOrder = 2

		local node = {
			slot = spec.slot,
			boss = boss,
			ready = true,
			glowMask = glowMask,
			rimFlash = rimFlash,
			clearedMask = clearedMask,
			bossImg = bossImg,
			nameLabel = nameLabel,
			clearedTag = clearedTag,
		}
		menu.nodes[boss.id] = node
		menu.slotNodes[spec.slot] = node
	end

	-- 3) Foreground Comic-Ink Panel Gutters + 3D Gold-Beveled Center Hexagon Medallion
	local frameImg = Instance.new("ImageLabel")
	frameImg.Name = "HubFrame"
	frameImg.BackgroundTransparency = 1
	frameImg.Size = UDim2.fromScale(1, 1)
	frameImg.Image = UiIcons.OriginHub.Frame
	frameImg.ScaleType = Enum.ScaleType.Stretch
	frameImg.ResampleMode = Enum.ResamplerMode.Pixelated
	frameImg.ZIndex = Z + 8
	frameImg.Parent = page

	-- Reactive inner hexagonal rim glow (gold at rest, origin color when hovering a boss)
	local hexGlow = Instance.new("ImageLabel")
	hexGlow.Name = "HexGlow"
	hexGlow.BackgroundTransparency = 1
	hexGlow.Position = UDim2.fromScale(HUB_HEX_GLOW_BOX[1], HUB_HEX_GLOW_BOX[2])
	hexGlow.Size = UDim2.fromScale(HUB_HEX_GLOW_BOX[3], HUB_HEX_GLOW_BOX[4])
	hexGlow.Image = UiIcons.OriginHub.HexGlow
	hexGlow.ImageColor3 = COLORS.Gold
	hexGlow.ImageTransparency = 0.44
	hexGlow.ScaleType = Enum.ScaleType.Stretch
	hexGlow.ResampleMode = Enum.ResamplerMode.Pixelated
	hexGlow.ZIndex = Z + 9
	hexGlow.Parent = page
	menu.hexGlow = hexGlow

	-- Center Hexagon Telemetry: hourly reset timer + concise origin-squad rule
	local resetHeading = label(
		"ResetHeading",
		"RESET IN",
		COLORS.Muted,
		UDim2.fromScale(0.435, 0.362),
		UDim2.fromScale(0.130, 0.042),
		page,
		nil,
		1.5
	)
	resetHeading.ZIndex = Z + 10

	menu.ringReset = label(
		"Reset",
		"00:00:00",
		COLORS.GoldLight,
		UDim2.fromScale(0.404, 0.406),
		UDim2.fromScale(0.192, 0.088),
		page,
		nil,
		2.6
	)
	menu.ringReset.ZIndex = Z + 10

	local hexDivider = Instance.new("Frame")
	hexDivider.Name = "HexDivider"
	hexDivider.AnchorPoint = Vector2.new(0.5, 0.5)
	hexDivider.Position = UDim2.fromScale(0.5, 0.508)
	hexDivider.Size = UDim2.new(0.155, 0, 0, 2)
	hexDivider.BackgroundColor3 = COLORS.Gold
	hexDivider.BorderSizePixel = 0
	hexDivider.ZIndex = Z + 10
	hexDivider.Parent = page
	menu.hexDivider = hexDivider

	local hexRule = label(
		"HexRule",
		HUB_IDLE_RULE,
		COLORS.OffWhite,
		UDim2.fromScale(0.394, 0.514),
		UDim2.fromScale(0.212, 0.114),
		page,
		nil,
		2
	)
	hexRule.TextScaled = false
	hexRule.TextWrapped = false
	hexRule.TextSize = 20
	hexRule.ZIndex = Z + 10
	menu.hexRule = hexRule

	-- Keep all 6 boss names at one unified pixel size and the center-hex rule bold & 2-line consistent.
	local function syncHubTextSizes()
		local absSize = page.AbsoluteSize
		if absSize.X <= 0 or absSize.Y <= 0 then
			return
		end
		local unifiedName = math.max(10, math.floor(math.min(absSize.Y * 0.042, absSize.X * 0.0176)))
		for _, node in menu.slotNodes do
			node.nameLabel.TextSize = unifiedName
		end
		hexRule.TextSize = math.max(12, math.floor(math.min(absSize.Y * 0.050, absSize.X * 0.0235)))
	end
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncHubTextSizes)
	syncHubTextSizes()

	-- 4) Hit strips: each wedge is built from thin invisible buttons, one per row band, that follow
	-- its slanted edges, so Roblox's own hit testing picks the slot on mouse and touch alike (no
	-- screen-position math, which phones' notch and top-bar insets threw off).
	local hitLayer = Instance.new("Frame")
	hitLayer.Name = "HubHitLayer"
	hitLayer.BackgroundTransparency = 1
	hitLayer.Size = UDim2.fromScale(1, 1)
	hitLayer.ZIndex = Z + 15
	hitLayer.Parent = page

	-- How many strips of each slot the pointer is over, so moving between two strips of one wedge
	-- doesn't flicker its hover.
	local over: { [string]: number } = {}
	local function strip(slotId: string, u0: number, u1: number, v0: number, v1: number)
		if u1 - u0 <= 0 then
			return
		end
		local hit = Instance.new("TextButton")
		hit.Name = `Hit_{slotId}`
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.BorderSizePixel = 0
		hit.Position = UDim2.fromScale(u0, v0)
		hit.Size = UDim2.fromScale(u1 - u0, v1 - v0)
		hit.ZIndex = Z + 15
		hit.Parent = hitLayer
		hit.MouseEnter:Connect(function()
			over[slotId] = (over[slotId] or 0) + 1
			setHoveredSlot(menu, slotId)
		end)
		hit.MouseLeave:Connect(function()
			over[slotId] = math.max(0, (over[slotId] or 0) - 1)
			if over[slotId] == 0 and menu.hoveredSlot == slotId then
				setHoveredSlot(menu, nil)
			end
		end)
		hit.Activated:Connect(function()
			local node = menu.slotNodes[slotId]
			if node then
				SoundPlayer.play("ui_click")
				table.clear(over)
				setHoveredSlot(menu, nil)
				showDossier(menu, node.boss.id)
			end
		end)
	end

	-- The wedges' shapes (as in make_origin_boss_hub.py), row band by row band: the middle wedge
	-- out to the slanted edge, the top or bottom wedge from there to the center hexagon, mirrored
	-- on the right.
	local ROWS = 60
	for row = 1, ROWS do
		local v0, v1 = (row - 1) / ROWS, row / ROWS
		local v = (v0 + v1) / 2
		local edge = math.min(math.min(v, 1 - v) / HUB_SLOPE, HUB_CX)
		local dy = math.abs(v - HUB_CY)
		local hex = if dy > HUB_HY then 0 else math.min(HUB_HX, (HUB_HY - dy) * HUB_HX / (HUB_HY - HUB_HF))
		local inner = HUB_CX - hex
		local middle = math.min(edge, inner)
		local top = v < HUB_CY
		strip("ml", 0, middle, v0, v1)
		strip(if top then "tl" else "bl", middle, inner, v0, v1)
		strip("mr", 1 - middle, 1, v0, v1)
		strip(if top then "tr" else "br", HUB_CX + hex, 1 - middle, v0, v1)
	end
end

local function buildDossierPage(menu: OriginBossMenu, content: Frame)
	local page = Instance.new("Frame")
	page.Name = "DossierPage"
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.Visible = false
	page.ZIndex = Z
	page.Parent = content
	menu.dossierPage = page

	-- =========================================================================
	-- LEFT COLUMN (0.005 .. 0.340): FULL-HEIGHT ORIGIN-REACTIVE BOSS STAGE
	-- =========================================================================
	local armor = RaidChrome.armorFrame({
		parent = page,
		name = "BossStageRim",
		position = UDim2.fromScale(0.005, 0.015),
		size = UDim2.fromScale(0.335, 0.970),
		sliceId = RAID_FRAMES.Steel,
		sliceScale = 0.85,
		insetPixels = 9,
		zIndex = Z,
		overlayZ = Z + 8,
	})
	menu.stageArmor = armor
	local stageBody = armor.stage
	stageBody.Name = "StageBody"
	stageBody.BackgroundColor3 = COLORS.White
	menu.stageBgGrad = SuperheroTheme.gradient(stageBody, COLORS.NavyTop, COLORS.Track, 90)
	SuperheroTheme.addHalftoneStrip(stageBody, 12, true, 0.88)

	-- Soft origin halo + signature boss VFX behind the full-body sprite
	local stageHalo = Instance.new("Frame")
	stageHalo.Name = "Halo"
	stageHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	stageHalo.Position = UDim2.fromScale(0.5, 0.48)
	stageHalo.Size = UDim2.fromScale(0.84, 0.56)
	stageHalo.BackgroundColor3 = COLORS.Gold
	stageHalo.BackgroundTransparency = 0.78
	stageHalo.BorderSizePixel = 0
	stageHalo.ZIndex = Z + 1
	stageHalo.Parent = stageBody
	SuperheroTheme.corner(stageHalo, 999)
	local haloGrad = Instance.new("UIGradient")
	haloGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.55, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	haloGrad.Rotation = 90
	haloGrad.Parent = stageHalo
	menu.stageHalo = stageHalo

	local stageVfx = Instance.new("ImageLabel")
	stageVfx.Name = "StageVfx"
	stageVfx.BackgroundTransparency = 1
	stageVfx.AnchorPoint = Vector2.new(0.5, 0.5)
	stageVfx.Position = UDim2.fromScale(0.5, 0.46)
	stageVfx.Size = UDim2.fromScale(0.92, 0.58)
	stageVfx.ImageTransparency = 0.70
	stageVfx.ScaleType = Enum.ScaleType.Fit
	stageVfx.ResampleMode = Enum.ResamplerMode.Pixelated
	stageVfx.ZIndex = Z + 2
	stageVfx.Parent = stageBody
	menu.stageVfx = stageVfx

	-- Floating Top-Left Origin Crest Pill (icon + origin name, no redundant "ORIGIN" word)
	local originPill =
		box("OriginPill", UDim2.fromScale(0.04, 0.025), UDim2.fromScale(0.48, 0.082), stageBody, COLORS.Track)
	originPill.BackgroundTransparency = 0.18
	originPill.ZIndex = Z + 4
	menu.originPillStroke = SuperheroTheme.stroke(originPill, COLORS.Gold, 1.8)
	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		"",
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.28, 0.76),
		originPill,
		true
	)
	originIcon.ZIndex = Z + 5
	menu.originIcon = originIcon
	menu.originName = label(
		"OriginName",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.36, 0.12),
		UDim2.fromScale(0.58, 0.76),
		originPill,
		Enum.TextXAlignment.Left,
		1.6
	)
	menu.originName.ZIndex = Z + 5

	-- Floating Top-Right Boss Level Pill ("LV 82")
	local lvPill = box("LevelPill", UDim2.fromScale(0.96, 0.025), UDim2.fromScale(0.32, 0.082), stageBody, COLORS.Track)
	lvPill.AnchorPoint = Vector2.new(1, 0)
	lvPill.BackgroundTransparency = 0.18
	lvPill.ZIndex = Z + 4
	SuperheroTheme.stroke(lvPill, COLORS.Gold, 1.8)
	menu.bossLevel = label(
		"BossLevel",
		"LV 65",
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.12),
		UDim2.fromScale(0.84, 0.76),
		lvPill,
		nil,
		1.8
	)
	menu.bossLevel.ZIndex = Z + 5

	-- Heroic Full-Body Boss Portrait
	local portrait =
		SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.455), UDim2.fromScale(0.88, 0.62), stageBody, false)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = Z + 3
	menu.portrait = portrait

	-- Bottom Poster Footer: Boss Epithet + Compact Win/Timer Pill
	local stageFooter = Instance.new("Frame")
	stageFooter.Name = "Footer"
	stageFooter.BackgroundColor3 = COLORS.Ink
	stageFooter.BackgroundTransparency = 0.18
	stageFooter.BorderSizePixel = 0
	stageFooter.Position = UDim2.fromScale(0, 0.785)
	stageFooter.Size = UDim2.fromScale(1, 0.215)
	stageFooter.ZIndex = Z + 4
	stageFooter.Parent = stageBody
	local footerTopLine = Instance.new("Frame")
	footerTopLine.Name = "Line"
	footerTopLine.BackgroundColor3 = COLORS.SteelDeep
	footerTopLine.BorderSizePixel = 0
	footerTopLine.Size = UDim2.new(1, 0, 0, 2)
	footerTopLine.ZIndex = Z + 5
	footerTopLine.Parent = stageFooter

	menu.bossTitle = label(
		"Title",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.08),
		UDim2.fromScale(0.92, 0.34),
		stageFooter,
		nil,
		1.8
	)
	menu.bossTitle.ZIndex = Z + 5

	local statusPill =
		box("WinStatus", UDim2.fromScale(0.06, 0.48), UDim2.fromScale(0.88, 0.42), stageFooter, COLORS.Inset)
	statusPill.ZIndex = Z + 5
	SuperheroTheme.stroke(statusPill, COLORS.SteelDeep, 1.4)

	local winsIcon = SuperheroTheme.icon(
		"WinsIcon",
		UiIcons.Spark,
		UDim2.fromScale(0.04, 0.5),
		UDim2.fromScale(0.11, 0.66),
		statusPill,
		true
	)
	winsIcon.AnchorPoint = Vector2.new(0, 0.5)
	winsIcon.ZIndex = Z + 6
	menu.winsIcon = winsIcon

	menu.winsLabel = label(
		"Wins",
		"1 WIN",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.16, 0.12),
		UDim2.fromScale(0.38, 0.76),
		statusPill,
		Enum.TextXAlignment.Left,
		1.6
	)
	menu.winsLabel.ZIndex = Z + 6

	menu.resetLabel = label(
		"Reset",
		"00:00:00",
		COLORS.GoldLight,
		UDim2.fromScale(0.55, 0.12),
		UDim2.fromScale(0.41, 0.76),
		statusPill,
		Enum.TextXAlignment.Right,
		1.6
	)
	menu.resetLabel.ZIndex = Z + 6

	-- =========================================================================
	-- RIGHT COLUMN (0.358 .. 0.995): TIERS, ICON TELEMETRY, INTEL, DROPS, SQUAD
	-- =========================================================================

	-- Row 1: Difficulty Tier Tabs (with crisp padlock icon when locked)
	menu.tierTabs = {}
	for index in OriginBossConfig.TIERS do
		local tab = button(
			"Tier" .. index,
			"",
			UDim2.fromScale(0.358 + (index - 1) * 0.215, 0.015),
			UDim2.fromScale(0.207, 0.088),
			page,
			TAB_OFF
		)
		local lockIcon = SuperheroTheme.icon(
			"Lock",
			UiIcons.Lock,
			UDim2.fromScale(0.09, 0.45),
			UDim2.fromScale(0.14, 0.54),
			tab.face,
			true
		)
		lockIcon.AnchorPoint = Vector2.new(0, 0.5)
		lockIcon.Visible = false
		lockIcon.ZIndex = 5
		-- Every tier opens, locked ones too, to see their level, pay and drops (owner, 2026-12-16:
		-- "make everything watchable"). FIGHT refuses a locked one (lockedReason).
		tab.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			menu.tier = index
			refreshDossier(menu)
		end)
		menu.tierTabs[index] = { tab = tab, lock = lockIcon }
	end

	-- Row 2: Icon-Driven Encounter Telemetry Strip (Power Matchup Bar + Reward Chips)
	local telemetry = box("Telemetry", UDim2.fromScale(0.358, 0.116), UDim2.fromScale(0.637, 0.108), page, COLORS.Inset)
	SuperheroTheme.stroke(telemetry, COLORS.SteelDeep, 1.5)
	SuperheroTheme.gradient(telemetry, COLORS.PlateBottom, COLORS.Inset, 90)

	-- Left half of telemetry: [⚡] 93K / 95K + glowing Power Readiness Bar
	local pwrIcon = SuperheroTheme.icon(
		"PowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.02, 0.30),
		UDim2.fromScale(0.052, 0.44),
		telemetry,
		true
	)
	pwrIcon.AnchorPoint = Vector2.new(0, 0.5)
	pwrIcon.ZIndex = Z + 2

	menu.powerCurrent = label(
		"PowerCurrent",
		"0",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.075, 0.08),
		UDim2.fromScale(0.18, 0.46),
		telemetry,
		Enum.TextXAlignment.Left,
		1.8
	)
	menu.powerCurrent.ZIndex = Z + 2

	menu.powerTarget = label(
		"PowerTarget",
		"/ 60K",
		COLORS.Muted,
		UDim2.fromScale(0.255, 0.12),
		UDim2.fromScale(0.22, 0.40),
		telemetry,
		Enum.TextXAlignment.Left,
		1.4
	)
	menu.powerTarget.ZIndex = Z + 2

	local pwrTrack =
		box("PowerTrack", UDim2.fromScale(0.025, 0.62), UDim2.fromScale(0.455, 0.24), telemetry, COLORS.Track)
	pwrTrack.ClipsDescendants = true
	pwrTrack.ZIndex = Z + 2
	SuperheroTheme.stroke(pwrTrack, COLORS.Ink, 1.4)

	local pwrFill = Instance.new("Frame")
	pwrFill.Name = "Fill"
	pwrFill.BackgroundColor3 = COLORS.White
	pwrFill.BorderSizePixel = 0
	pwrFill.Size = UDim2.fromScale(0.5, 1)
	pwrFill.ZIndex = Z + 3
	pwrFill.Parent = pwrTrack
	SuperheroTheme.corner(pwrFill, 2)
	menu.powerBarFill = pwrFill
	menu.powerBarGrad = SuperheroTheme.gradient(pwrFill, COLORS.EmeraldLight, COLORS.Emerald, 90)

	local pwrGleam = Instance.new("Frame")
	pwrGleam.Name = "Gleam"
	pwrGleam.BackgroundColor3 = COLORS.White
	pwrGleam.BackgroundTransparency = 0.72
	pwrGleam.BorderSizePixel = 0
	pwrGleam.Size = UDim2.new(1, 0, 0, 2)
	pwrGleam.ZIndex = Z + 4
	pwrGleam.Parent = pwrFill

	-- Divider between power matchup and reward chips
	local teleDiv = Instance.new("Frame")
	teleDiv.Name = "Divider"
	teleDiv.BackgroundColor3 = COLORS.SteelDeep
	teleDiv.BorderSizePixel = 0
	teleDiv.Position = UDim2.fromScale(0.50, 0.16)
	teleDiv.Size = UDim2.new(0, 2, 0.68, 0)
	teleDiv.ZIndex = Z + 2
	teleDiv.Parent = telemetry

	-- Right half of telemetry: Beveled Reward Chips ([💎] 100, [Ore] 45, [✨] +600 1ST)
	local rewardRow = Instance.new("Frame")
	rewardRow.Name = "Rewards"
	rewardRow.BackgroundTransparency = 1
	rewardRow.Position = UDim2.fromScale(0.52, 0.12)
	rewardRow.Size = UDim2.fromScale(0.465, 0.76)
	rewardRow.ZIndex = Z + 2
	rewardRow.Parent = telemetry
	local rewardLayout = Instance.new("UIListLayout")
	rewardLayout.FillDirection = Enum.FillDirection.Horizontal
	rewardLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	rewardLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rewardLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rewardLayout.Padding = UDim.new(0.025, 0)
	rewardLayout.Parent = rewardRow

	local function rewardChip(
		name: string,
		iconImg: string,
		textColor: Color3,
		borderColor: Color3,
		widthScale: number,
		order: number
	): (Frame, TextLabel)
		local chip = Instance.new("Frame")
		chip.Name = name
		chip.BackgroundColor3 = COLORS.Track
		chip.BorderSizePixel = 0
		chip.Size = UDim2.fromScale(widthScale, 0.86)
		chip.LayoutOrder = order
		chip.ZIndex = Z + 2
		chip.Parent = rewardRow
		SuperheroTheme.corner(chip, 4)
		SuperheroTheme.stroke(chip, borderColor, 1.5)
		local ic =
			SuperheroTheme.icon("Icon", iconImg, UDim2.fromScale(0.08, 0.5), UDim2.fromScale(0.32, 0.68), chip, true)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.ZIndex = Z + 3
		local val = label(
			"Value",
			"",
			textColor,
			UDim2.fromScale(0.40, 0.12),
			UDim2.fromScale(0.54, 0.76),
			chip,
			Enum.TextXAlignment.Left,
			1.6
		)
		val.ZIndex = Z + 3
		return chip, val
	end

	local _, rewardGems = rewardChip("GemsChip", UiIcons.Gem, COLORS.CyanLight, COLORS.SteelDeep, 0.28, 1)
	local _, rewardOre = rewardChip("OreChip", UiIcons.Ore, COLORS.OffWhite, COLORS.SteelDeep, 0.25, 2)
	local rewardFirstChip, rewardFirstLabel =
		rewardChip("FirstChip", UiIcons.Gem, COLORS.GoldLight, COLORS.Gold, 0.41, 3)
	menu.rewardGems = rewardGems
	menu.rewardOre = rewardOre
	menu.rewardFirstChip = rewardFirstChip
	menu.rewardFirstLabel = rewardFirstLabel

	-- Row 3: Boss Intel (4 compact tabs + consistent-size scrolling mechanic card)
	menu.infoTabs = {}
	for index, info in INFO_TABS do
		local tab = button(
			info.key,
			info.label,
			UDim2.fromScale(0.358 + (index - 1) * 0.161, 0.238),
			UDim2.fromScale(0.154, 0.066),
			page,
			TAB_OFF
		)
		tab.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			menu.info = info.key
			refreshDossier(menu)
		end)
		menu.infoTabs[index] = tab
	end

	local infoBox = box("Info", UDim2.fromScale(0.358, 0.312), UDim2.fromScale(0.637, 0.208), page, COLORS.Inset)
	infoBox.ClipsDescendants = true
	SuperheroTheme.stroke(infoBox, COLORS.SteelDeep, 1.4)

	local infoAccent = Instance.new("Frame")
	infoAccent.Name = "Accent"
	infoAccent.BackgroundColor3 = COLORS.Gold
	infoAccent.BorderSizePixel = 0
	infoAccent.Size = UDim2.new(0, 4, 1, 0)
	infoAccent.ZIndex = Z + 2
	infoAccent.Parent = infoBox
	menu.infoAccent = infoAccent

	menu.infoHeading = label(
		"Heading",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.025, 0.05),
		UDim2.fromScale(0.95, 0.24),
		infoBox,
		Enum.TextXAlignment.Left,
		1.8
	)
	menu.infoHeading.ZIndex = Z + 2

	local infoScroll = Instance.new("ScrollingFrame")
	infoScroll.Name = "BodyScroll"
	infoScroll.BackgroundTransparency = 1
	infoScroll.BorderSizePixel = 0
	infoScroll.Position = UDim2.fromScale(0.025, 0.31)
	infoScroll.Size = UDim2.fromScale(0.955, 0.65)
	infoScroll.CanvasSize = UDim2.new()
	infoScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	infoScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	infoScroll.ScrollBarThickness = 4
	infoScroll.ScrollBarImageColor3 = COLORS.Gold
	infoScroll.ZIndex = Z + 2
	infoScroll.Parent = infoBox
	menu.infoScroll = infoScroll

	local infoBody = Instance.new("TextLabel")
	infoBody.Name = "Body"
	infoBody.BackgroundTransparency = 1
	infoBody.Font = Enum.Font.Arcade
	infoBody.Text = ""
	infoBody.TextColor3 = COLORS.OffWhite
	infoBody.TextSize = 15
	infoBody.TextWrapped = true
	infoBody.TextXAlignment = Enum.TextXAlignment.Left
	infoBody.TextYAlignment = Enum.TextYAlignment.Top
	infoBody.AutomaticSize = Enum.AutomaticSize.Y
	infoBody.Size = UDim2.new(1, -8, 0, 0)
	infoBody.ZIndex = Z + 3
	infoBody.Parent = infoScroll
	local infoStroke = Instance.new("UIStroke")
	infoStroke.Color = COLORS.Ink
	infoStroke.Thickness = 1.2
	infoStroke.Parent = infoBody
	menu.infoBody = infoBody

	-- Row 4: Clickable Shimmering Gear Drops Bar (Celestial Rush Style!)
	label(
		"DropsHeading",
		"LOOT DROPS",
		COLORS.GoldLight,
		UDim2.fromScale(0.358, 0.532),
		UDim2.fromScale(0.28, 0.044),
		page,
		Enum.TextXAlignment.Left,
		1.8
	)
	label(
		"DropsHint",
		"TAP ITEM FOR INFO",
		COLORS.Muted,
		UDim2.fromScale(0.68, 0.535),
		UDim2.fromScale(0.315, 0.038),
		page,
		Enum.TextXAlignment.Right,
		1.3
	)

	menu.pieceCards = {}
	for index = 1, 5 do
		local x = 0.358 + (index - 1) * 0.1298
		local btn = Instance.new("TextButton")
		btn.Name = "Piece" .. index
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.fromScale(x + 0.059, 0.668)
		btn.Size = UDim2.fromScale(0.118, 0.172)
		btn.BorderSizePixel = 0
		btn.ZIndex = Z + 1
		btn.Parent = page
		SuperheroTheme.corner(btn, 4)

		local rarityCard = buildRarityCard(btn, Z + 1, 0.08, 0.22)

		local oddsStrip = Instance.new("Frame")
		oddsStrip.Name = "OddsStrip"
		oddsStrip.BackgroundColor3 = COLORS.Ink
		oddsStrip.BackgroundTransparency = 0.22
		oddsStrip.BorderSizePixel = 0
		oddsStrip.Position = UDim2.fromScale(0, 0.76)
		oddsStrip.Size = UDim2.fromScale(1, 0.24)
		oddsStrip.ZIndex = Z + 4
		oddsStrip.Parent = rarityCard.plate

		local odds = label(
			"Odds",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.06),
			UDim2.fromScale(0.92, 0.88),
			oddsStrip,
			nil,
			1.5
		)
		odds.ZIndex = Z + 5

		local cardScale = Instance.new("UIScale")
		cardScale.Scale = 1
		cardScale.Parent = btn

		btn.MouseEnter:Connect(function()
			TweenService:Create(cardScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.07 }):Play()
			SoundPlayer.play("ui_hover")
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(cardScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)

		local card = {
			button = btn,
			rarityCard = rarityCard,
			odds = odds,
			rarity = "Legendary",
			gearId = "",
		}
		btn.Activated:Connect(function()
			local boss = OriginBossDefinitions.byId[menu.bossId]
			if boss and card.gearId ~= "" then
				SoundPlayer.play("ui_click")
				openItemPopup(menu, boss, card.gearId)
			end
		end)
		menu.pieceCards[index] = card
	end

	-- Row 5: Origin Squad Dock (Left) + Big 3D Arcade FIGHT Button (Right)
	local squadOriginIcon =
		SuperheroTheme.icon("SquadOrigin", "", UDim2.fromScale(0.358, 0.788), UDim2.fromScale(0.032, 0.046), page, true)
	squadOriginIcon.AnchorPoint = Vector2.new(0, 0.5)
	squadOriginIcon.ZIndex = Z + 2
	menu.squadOriginIcon = squadOriginIcon

	label(
		"SquadHeading",
		"SQUAD",
		COLORS.GoldLight,
		UDim2.fromScale(0.394, 0.766),
		UDim2.fromScale(0.11, 0.044),
		page,
		Enum.TextXAlignment.Left,
		1.8
	)

	-- Icon + Number squad power chip (replaces "SQUAD POWER 93K" text)
	local squadPwrIcon = SuperheroTheme.icon(
		"SquadPowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.575, 0.788),
		UDim2.fromScale(0.028, 0.044),
		page,
		true
	)
	squadPwrIcon.AnchorPoint = Vector2.new(0, 0.5)
	squadPwrIcon.ZIndex = Z + 2

	menu.squadPower = label(
		"SquadPower",
		"0",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.606, 0.766),
		UDim2.fromScale(0.125, 0.044),
		page,
		Enum.TextXAlignment.Left,
		1.8
	)

	-- 4 Rarity-Framed Formation Slots laid out left-to-right matching HeroesMenu's battle line:
	-- BR (4) | BL (3) | FR (2) | FL (1) — front (nearest the boss) on the right!
	menu.slots = {}
	for index = 1, SQUAD_SIZE do
		local visualOrder = SQUAD_SIZE - index
		local slot = Instance.new("TextButton")
		slot.Name = "Slot" .. index
		slot.Text = ""
		slot.AutoButtonColor = false
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.BackgroundColor3 = COLORS.White
		slot.BorderSizePixel = 0
		slot.Position = UDim2.fromScale(0.358 + visualOrder * 0.094 + 0.043, 0.902)
		slot.Size = UDim2.fromScale(0.086, 0.166)
		slot.ZIndex = Z + 1
		slot.Parent = page
		SuperheroTheme.corner(slot, 4)
		local rimGradient = SuperheroTheme.gradient(slot, COLORS.Steel, COLORS.SteelDeep, 90)
		SuperheroTheme.stroke(slot, COLORS.Ink, 2)

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ClipsDescendants = true
		plate.ZIndex = Z + 2
		plate.Parent = slot
		SuperheroTheme.corner(plate, 3)
		local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateBottom, COLORS.Inset, 90)
		SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.BorderSizePixel = 0
		glow.Size = UDim2.fromScale(1, 1)
		glow.ZIndex = Z + 2
		glow.Parent = plate
		SuperheroTheme.styleRarityGlow(glow, "Rare", false)

		local slotScale = Instance.new("UIScale")
		slotScale.Scale = 1
		slotScale.Parent = slot
		slot.MouseEnter:Connect(function()
			TweenService:Create(slotScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.06 }):Play()
			SoundPlayer.play("ui_hover")
		end)
		slot.MouseLeave:Connect(function()
			TweenService:Create(slotScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)

		-- Top-left formation pill: BR / BL / FR / FL
		local isFront = index <= 2
		local posPill = Instance.new("Frame")
		posPill.Name = "PosPill"
		posPill.BackgroundColor3 = COLORS.Ink
		posPill.BackgroundTransparency = 0.16
		posPill.BorderSizePixel = 0
		posPill.Position = UDim2.fromScale(0.05, 0.04)
		posPill.Size = UDim2.fromScale(0.42, 0.21)
		posPill.ZIndex = Z + 4
		posPill.Parent = plate
		SuperheroTheme.corner(posPill, 2)
		SuperheroTheme.stroke(posPill, if isFront then COLORS.Gold else COLORS.Cyan, 1.2)
		local posTag = label(
			"PosTag",
			TeamSlots.SHORT[index] or `S{index}`,
			if isFront then COLORS.GoldLight else COLORS.CyanLight,
			UDim2.fromScale(0.04, 0.06),
			UDim2.fromScale(0.92, 0.88),
			posPill,
			nil,
			1.4
		)
		posTag.ZIndex = Z + 5

		-- Top-right Class / Role icon
		local roleIcon =
			SuperheroTheme.icon("RoleIcon", "", UDim2.fromScale(0.95, 0.04), UDim2.fromScale(0.28, 0.22), plate, true)
		roleIcon.AnchorPoint = Vector2.new(1, 0)
		roleIcon.Visible = false
		roleIcon.ZIndex = Z + 4

		local art = MenuKit.portrait("Art", UDim2.fromScale(0.06, 0.10), UDim2.fromScale(0.88, 0.68), plate, false)
		art.ZIndex = Z + 3
		local plus =
			label("Plus", "+", COLORS.Muted, UDim2.fromScale(0.2, 0.24), UDim2.fromScale(0.6, 0.54), plate, nil, 2)
		plus.ZIndex = Z + 3
		local levelBg = Instance.new("Frame")
		levelBg.Name = "LevelBg"
		levelBg.BackgroundColor3 = COLORS.Ink
		levelBg.BackgroundTransparency = 0.22
		levelBg.BorderSizePixel = 0
		levelBg.Position = UDim2.fromScale(0, 0.76)
		levelBg.Size = UDim2.fromScale(1, 0.24)
		levelBg.ZIndex = Z + 4
		levelBg.Parent = plate
		local level = label(
			"Level",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.08),
			UDim2.fromScale(0.92, 0.84),
			levelBg,
			nil,
			1.4
		)
		level.ZIndex = Z + 5

		slot.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			openPicker(menu, index)
		end)
		menu.slots[index] = {
			root = slot,
			rimGradient = rimGradient,
			plateGradient = plateGradient,
			glow = glow,
			roleIcon = roleIcon,
			art = art,
			plus = plus,
			level = level,
			levelBg = levelBg,
		}
	end

	menu.fight =
		button("Fight", "FIGHT", UDim2.fromScale(0.744, 0.785), UDim2.fromScale(0.251, 0.200), page, FIGHT_PALETTE)
	menu.fight.root.Activated:Connect(function()
		local boss = OriginBossDefinitions.byId[menu.bossId]
		if boss == nil then
			return
		end
		local squad = squadOf(menu, boss.origin)
		local reason = lockedReason(menu)
		if reason then
			SoundPlayer.play("ui_error")
			showToast(menu, reason)
			return
		elseif #heroesOf(menu, boss.origin) == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, `NO {string.upper(boss.origin)} HEROES OWNED`)
			return
		elseif #squad == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, "PICK 1 TO 4 HEROES")
			return
		elseif winsLeft(menu, boss.id) == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, `CLEARED THIS HOUR  •  {menu.resetLabel.Text}`)
			return
		end
		menu.modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.callbacks.onFight(boss.id, OriginBossConfig.TIERS[menu.tier].name, table.clone(squad))
	end)

	-- Floating Toast Banner (shown only on lock/error feedback)
	local toastBg = box("ToastBg", UDim2.fromScale(0.358, 0.525), UDim2.fromScale(0.637, 0.064), page, COLORS.Ink)
	toastBg.BackgroundTransparency = 0.08
	toastBg.Visible = false
	toastBg.ZIndex = Z + 16
	SuperheroTheme.stroke(toastBg, COLORS.Crimson, 2)
	menu.toastBg = toastBg
	menu.toast = label(
		"Toast",
		"",
		COLORS.CrimsonLight,
		UDim2.fromScale(0.03, 0.1),
		UDim2.fromScale(0.94, 0.8),
		toastBg,
		nil,
		1.8
	)
	menu.toast.ZIndex = Z + 17

	-- Consistent readable font sizing for the scrolling intel body & popup descriptions
	local function syncDossierTextSizes()
		local absSize = page.AbsoluteSize
		if absSize.Y <= 0 then
			return
		end
		local bodyPx = math.clamp(math.floor(absSize.Y * 0.030), 12, 20)
		menu.dossierBodySize = bodyPx
		infoBody.TextSize = bodyPx
		menu.popupStatSize = math.clamp(math.floor(absSize.Y * 0.028), 11, 18)
		if menu.itemPassiveBody then
			menu.itemPassiveTitle.TextSize = bodyPx + 2
			menu.itemPassiveBody.TextSize = bodyPx
		end
		if menu.itemAbilityBody then
			menu.itemAbilityTitle.TextSize = bodyPx + 2
			menu.itemAbilityBody.TextSize = bodyPx
		end
	end
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncDossierTextSizes)
	syncDossierTextSizes()
end

local function buildItemPopup(menu: OriginBossMenu, content: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "ItemShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.Visible = false
	shade.ZIndex = Z + 25
	shade.Parent = content
	shade.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		closeItemPopup(menu)
	end)
	menu.itemShade = shade

	local card = Instance.new("TextButton")
	card.Name = "ItemCard"
	card.Text = ""
	card.AutoButtonColor = false
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(0.72, 0.84)
	card.BackgroundColor3 = COLORS.NavyBottom
	card.BorderSizePixel = 0
	card.ZIndex = Z + 26
	card.Parent = shade
	SuperheroTheme.corner(card, 5)
	SuperheroTheme.gradient(card, COLORS.NavyTop, COLORS.NavyBottom, 90)
	menu.itemCardStroke = SuperheroTheme.stroke(card, COLORS.Gold, 2.6)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = card
	menu.itemPanelScale = panelScale

	-- Top-right X close button
	local closeBtn =
		button("Close", "X", UDim2.fromScale(0.905, 0.025), UDim2.fromScale(0.072, 0.10), card, FIGHT_PALETTE)
	closeBtn.root.ZIndex = Z + 30
	closeBtn.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		closeItemPopup(menu)
	end)

	-- Large square shimmering Rarity Card on left
	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "IconHolder"
	iconHolder.Position = UDim2.fromScale(0.03, 0.04)
	iconHolder.Size = UDim2.fromScale(0.22, 0.32)
	iconHolder.BorderSizePixel = 0
	iconHolder.ZIndex = Z + 27
	iconHolder.Parent = card
	SuperheroTheme.corner(iconHolder, 5)
	local iconAspect = Instance.new("UIAspectRatioConstraint")
	iconAspect.AspectRatio = 1
	iconAspect.Parent = iconHolder
	menu.itemCard = buildRarityCard(iconHolder, Z + 27, 0.08)

	-- Header meta to the right of the icon
	menu.itemBadge = SuperheroTheme.rarityBadge({
		name = "RarityBadge",
		position = UDim2.fromScale(0.27, 0.045),
		size = UDim2.fromScale(0.22, 0.072),
		parent = card,
		zIndex = Z + 28,
	})

	local slotChip = box("SlotChip", UDim2.fromScale(0.505, 0.045), UDim2.fromScale(0.18, 0.072), card, COLORS.Track)
	slotChip.ZIndex = Z + 28
	SuperheroTheme.stroke(slotChip, COLORS.SteelDeep, 1.4)
	menu.itemSlotLabel =
		label("Slot", "", COLORS.OffWhite, UDim2.fromScale(0.06, 0.12), UDim2.fromScale(0.88, 0.76), slotChip, nil, 1.4)
	menu.itemSlotLabel.ZIndex = Z + 29

	menu.itemChance = label(
		"Chance",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.70, 0.048),
		UDim2.fromScale(0.19, 0.066),
		card,
		Enum.TextXAlignment.Left,
		1.5
	)
	menu.itemChance.ZIndex = Z + 28

	menu.itemName = label(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.27, 0.135),
		UDim2.fromScale(0.62, 0.11),
		card,
		Enum.TextXAlignment.Left,
		2.2
	)
	menu.itemName.ZIndex = Z + 28

	-- Origin Bonus Pill ([OriginIcon] +25% PASSIVE ON MUTANT)
	local originChip =
		box("OriginBonus", UDim2.fromScale(0.27, 0.262), UDim2.fromScale(0.62, 0.088), card, COLORS.Track)
	originChip.ZIndex = Z + 28
	menu.itemOriginStroke = SuperheroTheme.stroke(originChip, COLORS.Gold, 1.5)
	local itemOriginIcon =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.02, 0.5), UDim2.fromScale(0.09, 0.76), originChip, true)
	itemOriginIcon.AnchorPoint = Vector2.new(0, 0.5)
	itemOriginIcon.ZIndex = Z + 29
	menu.itemOriginIcon = itemOriginIcon
	menu.itemOriginBonus = label(
		"Bonus",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.12, 0.12),
		UDim2.fromScale(0.85, 0.76),
		originChip,
		Enum.TextXAlignment.Left,
		1.5
	)
	menu.itemOriginBonus.ZIndex = Z + 29

	-- Grade S Base Stats Bar
	local statsBar = box("StatsBar", UDim2.fromScale(0.03, 0.382), UDim2.fromScale(0.94, 0.105), card, COLORS.Inset)
	statsBar.ZIndex = Z + 27
	SuperheroTheme.stroke(statsBar, COLORS.SteelDeep, 1.4)
	local gradeTag = label(
		"GradeTag",
		"GRADE S",
		COLORS.GoldLight,
		UDim2.fromScale(0.015, 0.16),
		UDim2.fromScale(0.145, 0.68),
		statsBar,
		Enum.TextXAlignment.Left,
		1.5
	)
	gradeTag.ZIndex = Z + 28

	local statsRow = Instance.new("Frame")
	statsRow.Name = "StatsRow"
	statsRow.BackgroundTransparency = 1
	statsRow.Position = UDim2.fromScale(0.17, 0)
	statsRow.Size = UDim2.fromScale(0.815, 1)
	statsRow.ZIndex = Z + 28
	statsRow.Parent = statsBar
	local statsLayout = Instance.new("UIListLayout")
	statsLayout.FillDirection = Enum.FillDirection.Horizontal
	statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	statsLayout.Padding = UDim.new(0, 8)
	statsLayout.Parent = statsRow
	menu.itemStatsRow = statsRow

	-- Consistent-size Scrolling Passive & Ability Description Panel
	local descScroll = Instance.new("ScrollingFrame")
	descScroll.Name = "DescScroll"
	descScroll.BackgroundTransparency = 1
	descScroll.BorderSizePixel = 0
	descScroll.Position = UDim2.fromScale(0.03, 0.505)
	descScroll.Size = UDim2.fromScale(0.94, 0.405)
	descScroll.CanvasSize = UDim2.new()
	descScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	descScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	descScroll.ScrollBarThickness = 5
	descScroll.ScrollBarImageColor3 = COLORS.Gold
	descScroll.ZIndex = Z + 27
	descScroll.Parent = card
	local descLayout = Instance.new("UIListLayout")
	descLayout.FillDirection = Enum.FillDirection.Vertical
	descLayout.SortOrder = Enum.SortOrder.LayoutOrder
	descLayout.Padding = UDim.new(0, 8)
	descLayout.Parent = descScroll
	menu.itemDescScroll = descScroll

	local function buildEffectCard(
		name: string,
		accentColor: Color3,
		titleColor: Color3,
		order: number
	): (Frame, TextLabel, TextLabel)
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.BackgroundColor3 = COLORS.Inset
		holder.BorderSizePixel = 0
		holder.AutomaticSize = Enum.AutomaticSize.Y
		holder.Size = UDim2.new(1, -8, 0, 0)
		holder.LayoutOrder = order
		holder.ZIndex = Z + 28
		holder.Parent = descScroll
		SuperheroTheme.corner(holder, 4)
		SuperheroTheme.stroke(holder, accentColor, 1.5)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = holder

		local innerLayout = Instance.new("UIListLayout")
		innerLayout.FillDirection = Enum.FillDirection.Vertical
		innerLayout.SortOrder = Enum.SortOrder.LayoutOrder
		innerLayout.Padding = UDim.new(0, 4)
		innerLayout.Parent = holder

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Arcade
		title.Text = ""
		title.TextColor3 = titleColor
		title.TextSize = 16
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.AutomaticSize = Enum.AutomaticSize.Y
		title.Size = UDim2.fromScale(1, 0)
		title.LayoutOrder = 1
		title.ZIndex = Z + 29
		title.Parent = holder
		local titleStroke = Instance.new("UIStroke")
		titleStroke.Color = COLORS.Ink
		titleStroke.Thickness = 1.6
		titleStroke.Parent = title

		local body = Instance.new("TextLabel")
		body.Name = "Body"
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.Arcade
		body.Text = ""
		body.TextColor3 = COLORS.OffWhite
		body.TextSize = 15
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.AutomaticSize = Enum.AutomaticSize.Y
		body.Size = UDim2.fromScale(1, 0)
		body.LayoutOrder = 2
		body.ZIndex = Z + 29
		body.Parent = holder
		local bodyStroke = Instance.new("UIStroke")
		bodyStroke.Color = COLORS.Ink
		bodyStroke.Thickness = 1.2
		bodyStroke.Parent = body

		return holder, title, body
	end

	menu.itemPassiveBox, menu.itemPassiveTitle, menu.itemPassiveBody =
		buildEffectCard("PassiveCard", COLORS.GoldDeep, COLORS.GoldLight, 1)
	menu.itemAbilityBox, menu.itemAbilityTitle, menu.itemAbilityBody =
		buildEffectCard("AbilityCard", COLORS.CyanDeep, COLORS.CyanLight, 2)

	local hint = label(
		"CloseHint",
		"TAP OUTSIDE TO CLOSE",
		COLORS.Muted,
		UDim2.fromScale(0.03, 0.925),
		UDim2.fromScale(0.94, 0.052),
		card,
		nil,
		1.3
	)
	hint.ZIndex = Z + 28
end

-- `menuLayer` holds the TEAM-UP screen, over the whole menu.
local function buildPicker(menu: OriginBossMenu, content: Frame, menuLayer: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "PickerShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.30
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.Visible = false
	shade.ZIndex = Z + 20
	shade.Parent = content
	shade.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		closePicker(menu)
	end)
	menu.pickerShade = shade

	local panel = Instance.new("TextButton")
	panel.Name = "Panel"
	panel.Text = ""
	panel.AutoButtonColor = false
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.95, 0.94)
	panel.BackgroundColor3 = COLORS.NavyBottom
	panel.BorderSizePixel = 0
	panel.ZIndex = Z + 21
	panel.Parent = shade
	SuperheroTheme.corner(panel, 5)
	SuperheroTheme.gradient(panel, COLORS.NavyTop, COLORS.NavyBottom, 90)
	menu.pickerPanelStroke = SuperheroTheme.stroke(panel, COLORS.Gold, 2.5)

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = panel
	menu.pickerPanelScale = panelScale

	-- Aligned Header Bar
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = COLORS.Inset
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.Position = UDim2.fromScale(0.015, 0.018)
	header.Size = UDim2.fromScale(0.97, 0.102)
	header.ZIndex = Z + 22
	header.Parent = panel
	SuperheroTheme.corner(header, 4)
	SuperheroTheme.stroke(header, COLORS.SteelDeep, 1.4)

	local pickerOriginIcon =
		SuperheroTheme.icon("OriginIcon", "", UDim2.fromScale(0.014, 0.5), UDim2.fromScale(0.044, 0.72), header, true)
	pickerOriginIcon.AnchorPoint = Vector2.new(0, 0.5)
	pickerOriginIcon.ZIndex = Z + 23
	menu.pickerOriginIcon = pickerOriginIcon

	menu.pickerTitle = label(
		"Title",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.065, 0.14),
		UDim2.fromScale(0.62, 0.72),
		header,
		Enum.TextXAlignment.Left,
		2
	)
	menu.pickerTitle.ZIndex = Z + 23

	menu.pickerRemove =
		button("Remove", "REMOVE", UDim2.fromScale(0.755, 0.12), UDim2.fromScale(0.145, 0.76), header, FIGHT_PALETTE)
	menu.pickerRemove.root.ZIndex = Z + 24
	menu.pickerRemove.root.Activated:Connect(function()
		local boss = OriginBossDefinitions.byId[menu.bossId]
		if boss == nil then
			return
		end
		SoundPlayer.play("ui_click")
		local squad = table.clone(squadOf(menu, boss.origin))
		if menu.pickerSlot <= #squad then
			table.remove(squad, menu.pickerSlot)
		end
		menu.squads[boss.origin] = squad
		closePicker(menu)
		refreshDossier(menu)
	end)

	local close =
		button("Close", "X", UDim2.fromScale(0.912, 0.12), UDim2.fromScale(0.076, 0.76), header, FIGHT_PALETTE)
	close.root.ZIndex = Z + 24
	close.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		closePicker(menu)
	end)

	-- =========================================================================
	-- LEFT PANE (0.015 .. 0.630): RARITY-FRAMED HERO GRID (PROPERLY PADDED!)
	-- =========================================================================
	local gridBox = box("GridBox", UDim2.fromScale(0.015, 0.135), UDim2.fromScale(0.615, 0.845), panel, COLORS.Inset)
	gridBox.BackgroundTransparency = 0.2
	gridBox.ZIndex = Z + 22
	SuperheroTheme.stroke(gridBox, COLORS.SteelDeep, 1.4)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.012, 0.018)
	list.Size = UDim2.fromScale(0.976, 0.964)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = COLORS.Gold
	list.ZIndex = Z + 22
	list.Parent = gridBox

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 6)
	listPad.PaddingBottom = UDim.new(0, 12)
	listPad.PaddingLeft = UDim.new(0, 6)
	listPad.PaddingRight = UDim.new(0, 12)
	listPad.Parent = list

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(0.232, 0.44)
	grid.CellPadding = UDim2.fromScale(0.02, 0.03)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 0.78
	aspect.Parent = grid
	menu.pickerList = list
	menu.pickerTiles = {}
	menu.pickerEmpty = label(
		"Empty",
		"",
		COLORS.CrimsonLight,
		UDim2.fromScale(0.06, 0.44),
		UDim2.fromScale(0.88, 0.1),
		gridBox,
		nil,
		2
	)
	menu.pickerEmpty.ZIndex = Z + 23

	-- =========================================================================
	-- RIGHT PANE (0.642 .. 0.985): LIVE HERO DETAILS INSPECTOR
	-- =========================================================================
	local detailBox =
		box("DetailBox", UDim2.fromScale(0.642, 0.135), UDim2.fromScale(0.343, 0.845), panel, COLORS.Inset)
	detailBox.ZIndex = Z + 22
	SuperheroTheme.stroke(detailBox, COLORS.SteelDeep, 1.5)

	menu.pickerDetailEmpty = label(
		"DetailEmpty",
		"SELECT A HERO\nTO INSPECT",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.40),
		UDim2.fromScale(0.84, 0.18),
		detailBox,
		nil,
		1.8
	)
	menu.pickerDetailEmpty.ZIndex = Z + 23

	local dContent = Instance.new("Frame")
	dContent.Name = "DetailContent"
	dContent.BackgroundTransparency = 1
	dContent.Size = UDim2.fromScale(1, 1)
	dContent.ZIndex = Z + 23
	dContent.Parent = detailBox
	menu.pickerDetailContent = dContent

	-- Hero Name + Rarity Badge
	menu.pickerDetailName = label(
		"HeroName",
		"",
		COLORS.White,
		UDim2.fromScale(0.035, 0.02),
		UDim2.fromScale(0.62, 0.075),
		dContent,
		Enum.TextXAlignment.Left,
		2
	)
	menu.pickerDetailName.ZIndex = Z + 24

	menu.pickerDetailRarity = SuperheroTheme.rarityBadge({
		name = "RarityBadge",
		position = UDim2.fromScale(0.67, 0.025),
		size = UDim2.fromScale(0.295, 0.068),
		parent = dContent,
		zIndex = Z + 24,
	})

	-- Portrait Stage (Left half of top detail area)
	local pRim = Instance.new("Frame")
	pRim.Name = "PortraitRim"
	pRim.BackgroundColor3 = COLORS.White
	pRim.BorderSizePixel = 0
	pRim.Position = UDim2.fromScale(0.035, 0.112)
	pRim.Size = UDim2.fromScale(0.41, 0.345)
	pRim.ZIndex = Z + 24
	pRim.Parent = dContent
	SuperheroTheme.corner(pRim, 4)
	menu.pickerDetailRimGrad = SuperheroTheme.gradient(pRim, COLORS.GoldLight, COLORS.GoldDeep, 90)
	SuperheroTheme.stroke(pRim, COLORS.Ink, 2)

	local pPlate = Instance.new("Frame")
	pPlate.Name = "Plate"
	pPlate.BackgroundColor3 = COLORS.White
	pPlate.BorderSizePixel = 0
	pPlate.Position = UDim2.fromOffset(3, 3)
	pPlate.Size = UDim2.new(1, -6, 1, -6)
	pPlate.ClipsDescendants = true
	pPlate.ZIndex = Z + 25
	pPlate.Parent = pRim
	SuperheroTheme.corner(pPlate, 3)
	menu.pickerDetailPlateGrad = SuperheroTheme.gradient(pPlate, COLORS.PlateTop, COLORS.Inset, 90)

	local pGlow = Instance.new("Frame")
	pGlow.Name = "Glow"
	pGlow.BorderSizePixel = 0
	pGlow.Size = UDim2.fromScale(1, 1)
	pGlow.ZIndex = Z + 25
	pGlow.Parent = pPlate
	menu.pickerDetailGlow = pGlow

	local dArt = MenuKit.portrait("Art", UDim2.fromScale(0.08, 0.06), UDim2.fromScale(0.84, 0.72), pPlate, false)
	dArt.ZIndex = Z + 26
	menu.pickerDetailArt = dArt

	local dRole =
		SuperheroTheme.icon("Role", "", UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.24, 0.20), pPlate, true)
	dRole.ZIndex = Z + 27
	menu.pickerDetailRole = dRole

	local dOrigin =
		SuperheroTheme.icon("Origin", "", UDim2.fromScale(0.95, 0.04), UDim2.fromScale(0.24, 0.20), pPlate, true)
	dOrigin.AnchorPoint = Vector2.new(1, 0)
	dOrigin.ZIndex = Z + 27
	menu.pickerDetailOrigin = dOrigin

	local dEmblem = MenuKit.portrait("Emblem", UDim2.fromScale(0.95, 0.26), UDim2.fromScale(0.26, 0.22), pPlate, true)
	dEmblem.AnchorPoint = Vector2.new(1, 0)
	dEmblem.Visible = false
	dEmblem.ZIndex = Z + 27
	menu.pickerDetailEmblem = dEmblem

	local dGrade = label(
		"Grade",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.26),
		UDim2.fromScale(0.32, 0.16),
		pPlate,
		Enum.TextXAlignment.Left,
		1.8
	)
	dGrade.Visible = false
	dGrade.ZIndex = Z + 27
	menu.pickerDetailGrade = dGrade

	local starRow = Instance.new("Frame")
	starRow.Name = "Stars"
	starRow.BackgroundTransparency = 1
	starRow.Position = UDim2.fromScale(0.06, 0.82)
	starRow.Size = UDim2.fromScale(0.88, 0.14)
	starRow.ZIndex = Z + 27
	starRow.Parent = pPlate
	local starLayout = Instance.new("UIListLayout")
	starLayout.FillDirection = Enum.FillDirection.Horizontal
	starLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starLayout.Padding = UDim.new(0.01, 0)
	starLayout.Parent = starRow
	local dStars: { ImageLabel } = {}
	for starIndex = 1, HeroStats.MAX_STARS do
		local st = SuperheroTheme.icon(
			`Star{starIndex}`,
			UiIcons.Star,
			UDim2.new(),
			UDim2.fromScale(PICKER_STAR_WIDTH, 0.95),
			starRow,
			true
		)
		st.Visible = false
		st.ZIndex = Z + 27
		table.insert(dStars, st)
	end
	menu.pickerDetailStars = dStars

	-- Live Icon-Driven Stats (Right half of top detail area)
	menu.pickerDetailLevel = label(
		"Level",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.47, 0.112),
		UDim2.fromScale(0.495, 0.052),
		dContent,
		Enum.TextXAlignment.Left,
		1.5
	)
	menu.pickerDetailLevel.ZIndex = Z + 24

	menu.pickerDetailCombat = label(
		"Combat",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.47, 0.165),
		UDim2.fromScale(0.495, 0.042),
		dContent,
		Enum.TextXAlignment.Left,
		1.2
	)
	menu.pickerDetailCombat.ZIndex = Z + 24

	local function statLine(name: string, iconImg: string, y: number, color: Color3): TextLabel
		local ic = SuperheroTheme.icon(
			`{name}Icon`,
			iconImg,
			UDim2.fromScale(0.47, y + 0.028),
			UDim2.fromScale(0.085, 0.052),
			dContent,
			true
		)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.ZIndex = Z + 24
		local val = label(
			name,
			"",
			color,
			UDim2.fromScale(0.565, y),
			UDim2.fromScale(0.40, 0.056),
			dContent,
			Enum.TextXAlignment.Left,
			1.6
		)
		val.ZIndex = Z + 24
		return val
	end

	menu.pickerDetailHp = statLine("Hp", UiIcons.Hp, 0.215, COLORS.EmeraldLight)
	menu.pickerDetailAtk = statLine("Atk", UiIcons.Atk, 0.275, COLORS.CrimsonLight)
	menu.pickerDetailPwr = statLine("Pwr", UiIcons.Power, 0.335, COLORS.GoldLight)

	menu.pickerDetailExtra = label(
		"Extra",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.47, 0.398),
		UDim2.fromScale(0.495, 0.036),
		dContent,
		Enum.TextXAlignment.Left,
		1.1
	)
	menu.pickerDetailExtra.ZIndex = Z + 24

	-- Squad status chip (e.g. "IN SQUAD: BR")
	local slotChip =
		box("SlotChip", UDim2.fromScale(0.47, 0.440), UDim2.fromScale(0.495, 0.048), dContent, COLORS.Track)
	slotChip.Visible = false
	slotChip.ZIndex = Z + 24
	menu.pickerDetailSlotStroke = SuperheroTheme.stroke(slotChip, COLORS.Gold, 1.4)
	menu.pickerDetailSlotLabel = label(
		"Text",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.10),
		UDim2.fromScale(0.90, 0.80),
		slotChip,
		nil,
		1.3
	)
	menu.pickerDetailSlotLabel.ZIndex = Z + 25
	menu.pickerDetailSlotBadge = slotChip

	-- Ultimate / Passive Ability Card (using HeroesMenu's exact AbilitySwitch!)
	local abilityCard =
		box("AbilityCard", UDim2.fromScale(0.035, 0.502), UDim2.fromScale(0.93, 0.335), dContent, COLORS.Track)
	abilityCard.ZIndex = Z + 24
	SuperheroTheme.stroke(abilityCard, COLORS.SteelDeep, 1.4)

	local abilName = label(
		"AbilityName",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.24),
		UDim2.fromScale(0.92, 0.16),
		abilityCard,
		Enum.TextXAlignment.Left,
		1.6
	)
	abilName.ZIndex = Z + 25

	local abilDesc = label(
		"AbilityDesc",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.42),
		UDim2.fromScale(0.92, 0.54),
		abilityCard,
		Enum.TextXAlignment.Left,
		1.1
	)
	abilDesc.TextYAlignment = Enum.TextYAlignment.Top
	abilDesc.ZIndex = Z + 25

	local teamUpModal = TeamUpModal.create(menuLayer)
	menu.pickerAbilitySwitch = AbilitySwitch.new({
		card = abilityCard,
		nameLabel = abilName,
		descLabel = abilDesc,
		position = UDim2.fromScale(0.03, 0.04),
		size = UDim2.fromScale(0.94, 0.175),
		zIndex = Z + 25,
		onTeamUp = function(teamUp, team)
			TeamUpModal.open(teamUpModal, teamUp, nil, team)
		end,
	})

	-- Primary Action Button: ASSIGN TO FL / SWAP BR → FL / REMOVE (FL)
	menu.pickerAction = button(
		"Assign",
		"ASSIGN",
		UDim2.fromScale(0.035, 0.855),
		UDim2.fromScale(0.93, 0.122),
		dContent,
		EMERALD_PALETTE
	)
	menu.pickerAction.root.ZIndex = Z + 25
	menu.pickerAction.root.Activated:Connect(function()
		local boss = OriginBossDefinitions.byId[menu.bossId]
		local heroId: string? = menu.pickerSelected
		if boss == nil or heroId == nil then
			return
		end
		local origin = boss.origin
		local squad = table.clone(squadOf(menu, origin))
		local target: number = menu.pickerSlot
		SoundPlayer.play("ui_click")
		if squad[target] == heroId then
			table.remove(squad, target)
			menu.squads[origin] = squad
		else
			place(menu, origin, target, heroId)
		end
		closePicker(menu)
		refreshDossier(menu)
	end)

	-- Consistent pixel font sizing for picker roster cards across all viewport resolutions
	local function syncPickerCardSizes()
		local absSize = panel.AbsoluteSize
		if absSize.Y <= 0 then
			return
		end
		local namePx = math.clamp(math.floor(absSize.Y * 0.025), 10, 16)
		local metaPx = math.clamp(math.floor(absSize.Y * 0.022), 9, 14)
		menu.pickerNameSize = namePx
		menu.pickerMetaSize = metaPx
		for _, tileInfo in menu.pickerTiles do
			tileInfo.nameLbl.TextSize = namePx
			tileInfo.pwrLbl.TextSize = metaPx
			tileInfo.lvLbl.TextSize = metaPx
		end
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPickerCardSizes)
	syncPickerCardSizes()
end

local function buildResult(menu: OriginBossMenu, menuLayer: Frame)
	local result = SuperheroTheme.modal({
		name = "OriginBossResult",
		title = "ORIGIN BOSS",
		parent = menuLayer,
		size = UDim2.fromScale(0.72, 0.79),
	})
	local content = result.content

	-- =========================================================================
	-- TOP OUTCOME BANNER (0.02 .. 0.28): Boss Portrait + VICTORY/DEFEATED + Pills
	-- =========================================================================
	local banner = box("Banner", UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.27), content, COLORS.Inset)
	banner.ClipsDescendants = true
	banner.ZIndex = Z + 1
	menu.resultBannerGrad = SuperheroTheme.gradient(banner, COLORS.PlateTop, COLORS.Inset, 90)
	menu.resultBannerStroke = SuperheroTheme.stroke(banner, COLORS.Gold, 2)

	-- Boss portrait framed cleanly on the left of the outcome banner
	local bossFrame = box("BossFrame", UDim2.fromScale(0.02, 0.10), UDim2.fromScale(0.16, 0.80), banner, COLORS.Track)
	bossFrame.ZIndex = Z + 2
	menu.resultBossStroke = SuperheroTheme.stroke(bossFrame, COLORS.Gold, 1.8)
	local bossAspect = Instance.new("UIAspectRatioConstraint")
	bossAspect.AspectRatio = 1
	bossAspect.Parent = bossFrame
	local bossPortrait =
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.88, 0.88), bossFrame, false)
	bossPortrait.ZIndex = Z + 3
	menu.resultBossPortrait = bossPortrait
	local bossOrigin =
		SuperheroTheme.icon("Origin", "", UDim2.fromScale(0.96, 0.04), UDim2.fromScale(0.34, 0.34), bossFrame, true)
	bossOrigin.AnchorPoint = Vector2.new(1, 0)
	bossOrigin.ZIndex = Z + 4
	menu.resultBossOrigin = bossOrigin

	menu.resultTitle = label(
		"Ending",
		"VICTORY!",
		COLORS.GoldLight,
		UDim2.fromScale(0.20, 0.08),
		UDim2.fromScale(0.77, 0.46),
		banner,
		Enum.TextXAlignment.Left,
		2.6
	)
	menu.resultTitle.ZIndex = Z + 3

	-- Compact Telemetry Pills Row: [EASY] [14S] [HARD UNLOCKED! / FREE RETRY]
	local pillRow = Instance.new("Frame")
	pillRow.Name = "Pills"
	pillRow.BackgroundTransparency = 1
	pillRow.Position = UDim2.fromScale(0.20, 0.58)
	pillRow.Size = UDim2.fromScale(0.77, 0.30)
	pillRow.ZIndex = Z + 3
	pillRow.Parent = banner
	local pillLayout = Instance.new("UIListLayout")
	pillLayout.FillDirection = Enum.FillDirection.Horizontal
	pillLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	pillLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pillLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pillLayout.Padding = UDim.new(0.025, 0)
	pillLayout.Parent = pillRow

	local function metaPill(name: string, widthScale: number, order: number): (Frame, UIStroke, TextLabel)
		local p = Instance.new("Frame")
		p.Name = name
		p.BackgroundColor3 = COLORS.Track
		p.BorderSizePixel = 0
		p.Size = UDim2.fromScale(widthScale, 0.92)
		p.LayoutOrder = order
		p.ZIndex = Z + 3
		p.Parent = pillRow
		SuperheroTheme.corner(p, 3)
		local st = SuperheroTheme.stroke(p, COLORS.SteelDeep, 1.4)
		local txt =
			label("Text", "", COLORS.OffWhite, UDim2.fromScale(0.06, 0.08), UDim2.fromScale(0.88, 0.84), p, nil, 1.4)
		txt.ZIndex = Z + 4
		return p, st, txt
	end

	local tierPill, tierPillStroke, tierPillText = metaPill("TierPill", 0.24, 1)
	local timePill, _, timePillText = metaPill("TimePill", 0.16, 2)
	local tagPill, tagPillStroke, tagPillText = metaPill("TagPill", 0.48, 3)
	menu.resultTierPill = tierPill
	menu.resultTierStroke = tierPillStroke
	menu.resultTierText = tierPillText
	menu.resultTimePill = timePill
	menu.resultTimeText = timePillText
	menu.resultTagPill = tagPill
	menu.resultTagStroke = tagPillStroke
	menu.resultTagText = tagPillText

	-- =========================================================================
	-- MIDDLE BODY (0.31 .. 0.76): VICTORY REWARDS vs DEFEAT COUNTER-TIP
	-- =========================================================================

	-- Victory Body: Big Icon Reward Tiles + Optional Shimmering Gear Drop Card
	local winBody = Instance.new("Frame")
	winBody.Name = "WinBody"
	winBody.BackgroundTransparency = 1
	winBody.Position = UDim2.fromScale(0.03, 0.31)
	winBody.Size = UDim2.fromScale(0.94, 0.46)
	winBody.Visible = false
	winBody.ZIndex = Z + 1
	winBody.Parent = content
	menu.resultWinBody = winBody

	-- Centered row of chunky icon+number reward tiles (Gems, Ore, 1st Win Bonus, Drop Card)
	local lootRow = Instance.new("Frame")
	lootRow.Name = "LootRow"
	lootRow.BackgroundTransparency = 1
	lootRow.Position = UDim2.fromScale(0, 0.04)
	lootRow.Size = UDim2.fromScale(1, 0.78)
	lootRow.ZIndex = Z + 2
	lootRow.Parent = winBody
	local lootLayout = Instance.new("UIListLayout")
	lootLayout.FillDirection = Enum.FillDirection.Horizontal
	lootLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lootLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	lootLayout.SortOrder = Enum.SortOrder.LayoutOrder
	lootLayout.Padding = UDim.new(0.03, 0)
	lootLayout.Parent = lootRow

	local function makeRewardTile(
		name: string,
		iconImg: string,
		tagText: string,
		accent: Color3,
		valueColor: Color3,
		order: number
	): (Frame, TextLabel)
		local tile = Instance.new("Frame")
		tile.Name = name
		tile.BackgroundColor3 = COLORS.Inset
		tile.BorderSizePixel = 0
		tile.Size = UDim2.fromScale(0.22, 0.92)
		tile.LayoutOrder = order
		tile.ZIndex = Z + 2
		tile.Parent = lootRow
		SuperheroTheme.corner(tile, 5)
		SuperheroTheme.gradient(tile, COLORS.PlateBottom, COLORS.Track, 90)
		SuperheroTheme.stroke(tile, accent, 2)

		local tag =
			label("Tag", tagText, accent, UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.88, 0.18), tile, nil, 1.4)
		tag.ZIndex = Z + 3

		local ic =
			SuperheroTheme.icon("Icon", iconImg, UDim2.fromScale(0.5, 0.48), UDim2.fromScale(0.54, 0.44), tile, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.ZIndex = Z + 3

		local val =
			label("Value", "+0", valueColor, UDim2.fromScale(0.06, 0.72), UDim2.fromScale(0.88, 0.24), tile, nil, 2)
		val.ZIndex = Z + 3
		return tile, val
	end

	menu.resultGemsTile, menu.resultGemsVal =
		makeRewardTile("GemsTile", UiIcons.Gem, "GEMS", COLORS.Cyan, COLORS.CyanLight, 1)
	menu.resultOreTile, menu.resultOreVal =
		makeRewardTile("OreTile", UiIcons.Ore, "ORE", COLORS.SteelLight, COLORS.OffWhite, 2)
	menu.resultFirstTile, menu.resultFirstVal =
		makeRewardTile("FirstTile", UiIcons.Gem, "1ST WIN", COLORS.Gold, COLORS.GoldLight, 3)

	-- Shimmering Gear Drop Tile (shown right beside the currency tiles when gear drops!)
	local dropTile = Instance.new("Frame")
	dropTile.Name = "DropTile"
	dropTile.BackgroundColor3 = COLORS.White
	dropTile.BorderSizePixel = 0
	dropTile.Size = UDim2.fromScale(0.24, 0.96)
	dropTile.LayoutOrder = 4
	dropTile.Visible = false
	dropTile.ZIndex = Z + 2
	dropTile.Parent = lootRow
	SuperheroTheme.corner(dropTile, 5)
	local dropRarityCard = buildRarityCard(dropTile, Z + 2, 0.12, 0.26)

	local dropGradePill = Instance.new("Frame")
	dropGradePill.Name = "GradePill"
	dropGradePill.BackgroundColor3 = COLORS.Ink
	dropGradePill.BackgroundTransparency = 0.15
	dropGradePill.BorderSizePixel = 0
	dropGradePill.Position = UDim2.fromScale(0.06, 0.05)
	dropGradePill.Size = UDim2.fromScale(0.40, 0.18)
	dropGradePill.ZIndex = Z + 5
	dropGradePill.Parent = dropRarityCard.plate
	SuperheroTheme.corner(dropGradePill, 3)
	menu.resultDropGradeStroke = SuperheroTheme.stroke(dropGradePill, COLORS.GoldLight, 1.4)
	menu.resultDropGrade = label(
		"Grade",
		"S",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		dropGradePill,
		nil,
		1.5
	)
	menu.resultDropGrade.ZIndex = Z + 6

	local dropFooter = Instance.new("Frame")
	dropFooter.Name = "Footer"
	dropFooter.BackgroundColor3 = COLORS.Ink
	dropFooter.BackgroundTransparency = 0.18
	dropFooter.BorderSizePixel = 0
	dropFooter.Position = UDim2.fromScale(0, 0.72)
	dropFooter.Size = UDim2.fromScale(1, 0.28)
	dropFooter.ZIndex = Z + 5
	dropFooter.Parent = dropRarityCard.plate
	menu.resultDropName =
		label("Name", "", COLORS.White, UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.90, 0.84), dropFooter, nil, 1.4)
	menu.resultDropName.TextWrapped = true
	menu.resultDropName.ZIndex = Z + 6

	menu.resultDropTile = dropTile
	menu.resultDropCard = dropRarityCard

	-- Subtle bottom micro-caption on Victory (only for already-cleared or hourly reset notice)
	menu.resultWinNote =
		label("WinNote", "", COLORS.Muted, UDim2.fromScale(0.04, 0.85), UDim2.fromScale(0.92, 0.14), winBody, nil, 1.4)
	menu.resultWinNote.ZIndex = Z + 3

	-- Defeat Body: Clean Framed Counter-Tip Card (no redundant walls of text!)
	local loseBody = box("LoseBody", UDim2.fromScale(0.03, 0.33), UDim2.fromScale(0.94, 0.42), content, COLORS.Inset)
	loseBody.ClipsDescendants = true
	loseBody.Visible = false
	loseBody.ZIndex = Z + 1
	SuperheroTheme.stroke(loseBody, COLORS.SteelDeep, 1.6)
	menu.resultLoseBody = loseBody

	local loseAccent = Instance.new("Frame")
	loseAccent.Name = "Accent"
	loseAccent.BackgroundColor3 = COLORS.Crimson
	loseAccent.BorderSizePixel = 0
	loseAccent.Size = UDim2.new(0, 5, 1, 0)
	loseAccent.ZIndex = Z + 2
	loseAccent.Parent = loseBody
	menu.resultLoseAccent = loseAccent

	local tipHeader = label(
		"TipHeader",
		"COUNTER TIP",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.92, 0.22),
		loseBody,
		Enum.TextXAlignment.Left,
		1.8
	)
	tipHeader.ZIndex = Z + 2

	local tipBody = Instance.new("TextLabel")
	tipBody.Name = "TipBody"
	tipBody.BackgroundTransparency = 1
	tipBody.Font = Enum.Font.Arcade
	tipBody.Text = ""
	tipBody.TextColor3 = COLORS.OffWhite
	tipBody.TextSize = 18
	tipBody.TextWrapped = true
	tipBody.TextXAlignment = Enum.TextXAlignment.Left
	tipBody.TextYAlignment = Enum.TextYAlignment.Top
	tipBody.Position = UDim2.fromScale(0.04, 0.36)
	tipBody.Size = UDim2.fromScale(0.92, 0.56)
	tipBody.ZIndex = Z + 2
	tipBody.Parent = loseBody
	local tipStroke = Instance.new("UIStroke")
	tipStroke.Color = COLORS.Ink
	tipStroke.Thickness = 1.4
	tipStroke.Parent = tipBody
	menu.resultTipBody = tipBody

	tipBody.TextScaled = true
	local function candidate(): Boss?
		local view = menu.view
		if not view then
			return nil
		end
		local bosses = OriginBossDefinitions.BOSSES
		local index = table.find(bosses, OriginBossDefinitions.byId[menu.resultBoss]) or 0
		for offset = 1, #bosses - 1 do
			local target = bosses[(index + offset - 1) % #bosses + 1]
			if
				winsLeft(menu, target.id) > 0
				and OriginBossRules.squad(target, view.heroes, squadOf(menu, target.origin))
			then
				return target
			end
		end
		return nil
	end
	menu.nextEligible = candidate
	local palette = SuperheroTheme.PALETTES
	local leave =
		button("Leave", "LEAVE", UDim2.fromScale(0.03, 0.81), UDim2.fromScale(0.245, 0.16), content, palette.Leave)
	local setup = button(
		"Setup",
		"EDIT SQUAD",
		UDim2.fromScale(0.295, 0.81),
		UDim2.fromScale(0.29, 0.16),
		content,
		palette.SpeedNormal
	)
	local again =
		button("Again", "RETRY", UDim2.fromScale(0.605, 0.81), UDim2.fromScale(0.365, 0.16), content, FIGHT_PALETTE)
	menu.resultSetup = setup
	menu.resultAgain = again
	setup.root.Activated:Connect(function()
		if not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		OriginBossMenu.open(menu, menu.resultBoss, menu.resultTier)
	end)

	local function leaveFight()
		if not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.callbacks.onLeave()
	end
	again.root.Activated:Connect(function()
		if not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		if menu.resultWon then
			local target = candidate()
			OriginBossMenu.open(menu, if target then target.id else nil)
		elseif not menu.callbacks.onRetry or not menu.callbacks.onRetry(menu.resultBoss, menu.resultTier) then
			OriginBossMenu.open(menu, menu.resultBoss, menu.resultTier)
		end
	end)
	leave.root.Activated:Connect(leaveFight)
	result.closeButton.root.Activated:Connect(leaveFight)
	result.shade.Activated:Connect(leaveFight)
	menu.result = result
end

-- The menu ----------------------------------------------------------------------------------------

function OriginBossMenu.create(menuLayer: Frame, callbacks: Callbacks): OriginBossMenu
	local modal = SuperheroTheme.modal({
		name = "OriginBossMenu",
		title = "ORIGIN BOSS",
		parent = menuLayer,
		size = UDim2.fromScale(0.92, 0.87),
		showBack = true,
	})
	local menu: OriginBossMenu = {
		callbacks = callbacks,
		modal = modal,
		view = nil,
		powers = {},
		squads = {},
		bossId = nil,
		tier = 1,
		info = "Trait",
		piece = "",
		pickerSlot = 1,
		toastVersion = 0,
		resultBoss = nil,
		resultTier = nil,
		hoveredSlot = nil,
		pressedSlot = nil,
	}
	local content = modal.content
	buildRingPage(menu, content)
	buildDossierPage(menu, content)
	buildItemPopup(menu, content)
	buildPicker(menu, content, menuLayer)
	buildResult(menu, menuLayer)

	local function closeMenu()
		if not modal.shade.Visible then
			return
		end
		closeItemPopup(menu)
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)
	local back = modal.backButton
	if back then
		back.root.Activated:Connect(function()
			if not modal.shade.Visible then
				return
			end
			SoundPlayer.play("ui_click")
			if menu.itemShade.Visible then
				closeItemPopup(menu)
			elseif menu.pickerShade.Visible then
				closePicker(menu)
			elseif menu.bossId then
				showRing(menu)
			else
				modal.shade.Visible = false
				callbacks.onBack()
			end
		end)
	end

	task.spawn(function()
		while modal.shade.Parent do
			if modal.shade.Visible then
				refreshTimers(menu)
			end
			task.wait(1)
		end
	end)

	refresh(menu)
	return menu
end

-- Opens on the ring, or on a boss's dossier (and tier) if given.
function OriginBossMenu.open(menu: OriginBossMenu, bossId: string?, tier: string?)
	refresh(menu)
	if bossId then
		local index = if tier then OriginBossRules.tierIndex(tier) else nil
		if index and index > highest(menu, bossId) + 1 then
			index = nil
		end
		showDossier(menu, bossId, index)
	else
		showRing(menu)
	end
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function OriginBossMenu.close(menu: OriginBossMenu)
	if not menu.modal.shade.Visible then
		return
	end
	closeItemPopup(menu)
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function OriginBossMenu.isOpen(menu: OriginBossMenu): boolean
	return menu.modal.shade.Visible
end

function OriginBossMenu.setData(menu: OriginBossMenu, view: PlayerView)
	menu.view = view
	-- A squad picked here drops heroes the player no longer owns.
	for origin, squad in menu.squads do
		local kept = {}
		for _, heroId in squad do
			if view.heroes[heroId] then
				table.insert(kept, heroId)
			end
		end
		menu.squads[origin] = kept
	end
	refresh(menu)
end

-- The server refused FIGHT: back on the dossier, saying why.
function OriginBossMenu.refused(menu: OriginBossMenu, reason: string)
	local bossId = menu.bossId
	OriginBossMenu.open(menu, bossId, if bossId then OriginBossConfig.TIERS[menu.tier].name else nil)
	SoundPlayer.play("ui_error")
	if bossId then
		showToast(menu, reason)
	end
end

function OriginBossMenu.showResult(menu: OriginBossMenu, shown: OriginBossResult)
	local boss = OriginBossDefinitions.byId[shown.boss]
	if boss == nil then
		return
	end
	menu.resultBoss = boss.id
	menu.resultTier = shown.tier
	menu.resultWon = shown.won
	menu.resultSetup.setText(if shown.won then "VIEW BOSS" else "EDIT SQUAD")
	local originColor = Origins.COLORS[boss.origin]
	local tierName = string.upper(shown.tier)
	menu.result.titleLabel.Text = string.upper(boss.name)
	menu.resultBossPortrait.Image = bossArt(boss.id, true)
	menu.resultBossOrigin.Image = UiIcons.Origins[boss.origin]
	menu.resultBossStroke.Color = originColor

	menu.resultTierText.Text = tierName
	menu.resultTierStroke.Color = if tierName == "NIGHTMARE"
		then COLORS.Crimson
		elseif tierName == "HARD" then COLORS.Gold
		else COLORS.Emerald
	menu.resultTierText.TextColor3 = if tierName == "NIGHTMARE"
		then COLORS.CrimsonLight
		elseif tierName == "HARD" then COLORS.GoldLight
		else COLORS.EmeraldLight

	menu.resultTimeText.Text = `{math.round(shown.seconds)}S`

	if shown.won then
		menu.resultTitle.Text = "VICTORY!"
		menu.resultTitle.TextColor3 = COLORS.GoldLight
		menu.resultBannerStroke.Color = COLORS.Gold
		menu.resultBannerGrad.Color = ColorSequence.new(originColor:Lerp(COLORS.NavyTop, 0.65), COLORS.Inset)
		menu.resultBossPortrait.ImageColor3 = Color3.fromRGB(140, 148, 170)

		local unlockedNext: string? = nil
		if shown.first then
			local index = OriginBossRules.tierIndex(shown.tier)
			local nextTier = if index then OriginBossConfig.TIERS[index + 1] else nil
			if nextTier then
				unlockedNext = `{string.upper(nextTier.name)} UNLOCKED!`
			end
		end
		menu.resultTagPill.Visible = unlockedNext ~= nil
		if unlockedNext then
			menu.resultTagText.Text = unlockedNext
			menu.resultTagText.TextColor3 = COLORS.EmeraldLight
			menu.resultTagStroke.Color = COLORS.Emerald
		end

		menu.resultWinBody.Visible = true
		menu.resultLoseBody.Visible = false

		menu.resultGemsTile.Visible = shown.paid and shown.gems > 0
		menu.resultGemsVal.Text = `+{SuperheroTheme.withCommas(shown.gems)}`
		menu.resultOreTile.Visible = shown.paid and shown.ore > 0
		menu.resultOreVal.Text = `+{SuperheroTheme.withCommas(shown.ore)}`
		menu.resultFirstTile.Visible = shown.paid and shown.first and shown.firstGems > 0
		menu.resultFirstVal.Text = `+{SuperheroTheme.withCommas(shown.firstGems)}`

		local drop = if shown.paid then shown.drop else nil
		menu.resultDropTile.Visible = drop ~= nil
		if drop then
			local definition = GearDefinitions[drop.gearId]
			local name = if definition then string.upper(definition.name) else drop.gearId
			showOnRarityCard(menu.resultDropCard, drop.gearId)
			menu.resultDropGrade.Text = GearStats.grade(drop.quality)
			menu.resultDropName.Text = name
			menu.resultDropName.TextColor3 = COLORS.White
		end

		local delivery = if not shown.paid
			then "ALREADY CLEARED THIS HOUR"
			elseif not drop then "NO GEAR THIS WIN"
			elseif shown.soldGems > 0 then (if shown.autoSold then "AUTO-SOLD" else "BAG FULL • SOLD")
				.. ` +{shown.soldGems} GEMS`
			else "ADDED TO BAG"
		menu.resultWinNote.TextColor3 = if shown.soldGems > 0 then COLORS.GoldLight else COLORS.CyanLight
		menu.resultAgain.setPalette(SuperheroTheme.PALETTES.AutoOn)
		local generation = (resultShows[menu] or 0) + 1
		task.defer(function()
			while generation == resultShows[menu] and menu.result.shade.Visible and menu.result.shade.Parent do
				local target = menu.nextEligible()
				menu.resultAgain.setText(if target then "NEXT • " .. string.upper(target.name) else "BOSS LIST")
				local waitText = if winsLeft(menu, boss.id) > 0 and menu.view
					then "AVAILABLE"
					else (if unlockedNext then "PLAYABLE IN " else "RESET IN ") .. clock(
						OriginBossRules.secondsToReset(now())
					)
				menu.resultWinNote.Text = delivery .. "  •  " .. waitText
				task.wait(1)
			end
		end)
	else
		menu.resultTitle.Text = "DEFEATED"
		menu.resultTitle.TextColor3 = COLORS.CrimsonLight
		menu.resultBannerStroke.Color = COLORS.Crimson
		menu.resultBannerGrad.Color = ColorSequence.new(COLORS.CrimsonDeep:Lerp(COLORS.NavyTop, 0.55), COLORS.Inset)
		menu.resultBossPortrait.ImageColor3 = COLORS.White

		menu.resultTagPill.Visible = true
		menu.resultTagText.Text = "FREE RETRY"
		menu.resultTagText.TextColor3 = COLORS.EmeraldLight
		menu.resultTagStroke.Color = COLORS.Emerald

		menu.resultWinBody.Visible = false
		menu.resultLoseBody.Visible = true
		menu.resultLoseAccent.BackgroundColor3 = originColor
		menu.resultTipBody.RichText = true
		StatusTip.attach(menu.resultTipBody)
		menu.resultTipBody.Text = StatusEffects.richText(boss.tip)

		-- Gold, so it doesn't read as a second red LEAVE.
		menu.resultAgain.setText("RETRY")
		menu.resultAgain.setPalette(GOLD_PALETTE)
	end

	resultShows[menu] = (resultShows[menu] or 0) + 1
	menu.modal.shade.Visible = false
	menu.result.shade.Visible = true
	menu.result.panelScale.Scale = 0.92
	TweenService:Create(menu.result.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play(if shown.won then "ui_modal_open" else "ui_error")
end

function OriginBossMenu.resultOpen(menu: OriginBossMenu): boolean
	return menu.result.shade.Visible
end

function OriginBossMenu.hideResult(menu: OriginBossMenu)
	resultShows[menu] = (resultShows[menu] or 0) + 1
	menu.result.shade.Visible = false
end

return OriginBossMenu
