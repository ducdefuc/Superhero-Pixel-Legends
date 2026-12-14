--!strict
-- The ORIGIN BOSS menu (PLAY > ORIGIN BOSS, docs/ORIGIN_BOSS.md, "Getting in"):
--   • The ring: the six bosses round the origin ring (the layout of UI/OriginRing), each at its
--     origin with its wins left today under it, and beside it the rules, the time to the reset and
--     the player's six kinds of sigil. Tapping a boss opens its dossier.
--   • The dossier: the boss's portrait, name, title and origin; the NORMAL, HARD and NIGHTMARE tabs
--     (each opened by a win on the one before) with the tier's level, recommended power and the
--     squad's power; TRAIT, ULTIMATE, AT HALF HP and MORE INFO; DROPS, the boss's five pieces with
--     the tier's odds, and the one picked with its passive, the ORIGIN BONUS line and CRAFT for
--     sigils; the SQUAD (four slots of the boss's origin), WINS TODAY with the time to the reset,
--     and FIGHT.
--   • The squad picker: tapping a slot lists only the boss's origin's heroes.
--   • The result, after a fight (the server's OriginBossResult).
-- The server checks everything again (OriginBossProgress): this menu only asks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local OriginBossRules = require(ReplicatedStorage.Features.OriginBoss.OriginBossRules)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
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
	sigils: number,
	sigilsOwned: number,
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
	-- CRAFT on a piece: the server answers OriginPieceCrafted or OriginPieceRefused.
	onCraft: (gearId: string) -> (),
	onClose: () -> (),
	-- The "<" tab on the ring: back to PLAY.
	onBack: () -> (),
	-- The result's LEAVE: back to the Infinite run.
	onLeave: () -> (),
}

-- The menu's parts and what it shows; built once (create), filled in by refresh.
export type OriginBossMenu = { [string]: any }

local COLORS = SuperheroTheme.COLORS
local Z = 6
local SQUAD_SIZE = 4
local ROLE_PLACE: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }

-- On the ring's square: how far the bosses sit from its middle and how big their plates are.
local RING_RADIUS = 0.33
local NODE_SIZE = 0.18
local LINE_THICKNESS = 2

local INFO_TABS = {
	{ key = "Trait", label = "TRAIT" },
	{ key = "Ultimate", label = "ULTIMATE" },
	{ key = "Twist", label = "AT HALF HP" },
	{ key = "Info", label = "MORE INFO" },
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
local EMERALD_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.EmeraldLight,
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
}
local MUTED_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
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

-- A label whose text wraps, at most `maxSize` pixels tall, starting at the top.
local function paragraph(made: TextLabel, maxSize: number): TextLabel
	made.TextWrapped = true
	made.TextYAlignment = Enum.TextYAlignment.Top
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = made
	return made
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

local function percentText(chance: number): string
	return `{string.format("%g", math.round(chance * 1000) / 10)}%`
end

local function clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", whole // 3600, (whole % 3600) // 60, whole % 60)
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function hex(color: Color3): string
	return `#{color:ToHex()}`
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

-- A point on the ring's square at `radius` from its middle, `angle` degrees clockwise from the top.
local function onRing(angle: number, radius: number): Vector2
	local radians = math.rad(angle - 90)
	return Vector2.new(0.5 + math.cos(radians) * radius, 0.5 + math.sin(radians) * radius)
end

local function ringLine(a: Vector2, b: Vector2, color: Color3, parent: Instance)
	local offset = b - a
	local made = Instance.new("Frame")
	made.Name = "Line"
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	made.Size = UDim2.new(offset.Magnitude, 0, 0, LINE_THICKNESS)
	made.Rotation = math.deg(math.atan2(offset.Y, offset.X))
	made.BackgroundColor3 = color
	made.BackgroundTransparency = 0.35
	made.BorderSizePixel = 0
	made.ZIndex = Z
	made.Parent = parent
end

-- The player's data ------------------------------------------------------------------------------

-- Each owned hero's power, with its gear, emblem, Bond and pet (as HeroStats.teamPower counts it).
local function heroPowers(view: PlayerView): { [string]: number }
	local bonuses = EmblemStats.heroBonuses(
		view.gear,
		view.emblems,
		view.heroes,
		PetStats.equippedPassive(view.pets, view.equippedPet)
	)
	local powers: { [string]: number } = {}
	for heroId, hero in view.heroes do
		if HeroDefinitions[heroId] then
			powers[heroId] = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId])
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
	local total = 0
	for _, heroId in squad do
		total += menu.powers[heroId] or 0
	end
	return total
end

local function winsLeft(menu: OriginBossMenu, bossId: string): number
	local view: PlayerView? = menu.view
	return if view then OriginBossRules.winsLeft(view.originBoss, bossId, now()) else OriginBossConfig.WINS_PER_DAY
end

local function highest(menu: OriginBossMenu, bossId: string): number
	local view: PlayerView? = menu.view
	return if view then view.originBoss.highest[bossId] or 0 else 0
end

local function sigils(menu: OriginBossMenu, origin: string): number
	local view: PlayerView? = menu.view
	return if view then view.originBoss.sigils[origin] or 0 else 0
end

-- A piece's chance to drop on a win on tier `index` (OriginBossRules.rollDrop).
local function dropChance(boss: Boss, index: number, gearId: string): number
	local tier = OriginBossConfig.TIERS[index]
	local place = table.find(boss.items, gearId)
	if place == nil then
		return 0
	elseif place <= 3 then
		return tier.legendary / 3
	elseif place == 4 then
		return tier.mythic
	end
	return tier.secret
end

local function showToast(menu: OriginBossMenu, message: string, color: Color3?)
	menu.toastVersion += 1
	local version = menu.toastVersion
	local toast: TextLabel = menu.toast
	toast.Text = message
	toast.TextColor3 = color or COLORS.CrimsonLight
	toast.Visible = true
	task.delay(3, function()
		if menu.toastVersion == version then
			toast.Visible = false
		end
	end)
end

-- Refreshing --------------------------------------------------------------------------------------

local function refreshTimers(menu: OriginBossMenu)
	local reset = `RESETS IN {clock(RewardsConfig.secondsToNextDay(now()))}`
	menu.ringReset.Text = clock(RewardsConfig.secondsToNextDay(now()))
	menu.resetLabel.Text = reset
	for _, boss in OriginBossDefinitions.BOSSES do
		local left = winsLeft(menu, boss.id)
		local node = menu.nodes[boss.id]
		node.wins.Text = `WINS {left}/{OriginBossConfig.WINS_PER_DAY}`
		node.wins.TextColor3 = if left > 0 then COLORS.EmeraldLight else COLORS.Muted
	end
end

local function refreshRing(menu: OriginBossMenu)
	for origin, cell in menu.sigilCells do
		cell.Text = `{sigils(menu, origin)}`
	end
	refreshTimers(menu)
end

local function refreshPiece(menu: OriginBossMenu, boss: Boss)
	local gearId: string = menu.piece
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return
	end
	for index, card in menu.pieceCards do
		local chosen = boss.items[index] == gearId
		card.stroke.Thickness = if chosen then 3 else 1.5
		card.stroke.Color = if chosen then COLORS.GoldLight else (COLORS.Rarity[card.rarity] or COLORS.Steel)
	end
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	menu.pieceName.Text = string.upper(definition.name)
	menu.pieceName.TextColor3 = rarityColor
	menu.pieceKind.Text =
		`{string.upper(definition.rarity)} {string.upper(definition.slot)}  •  AT GRADE S, ON A {string.upper(
			boss.origin
		)} HERO`
	local originColor = Origins.COLORS[boss.origin]
	local passiveName, passiveText = GearStats.describePassive(gearId, 1, boss.origin)
	local abilityName, abilityText, cooldown = GearStats.describeAbility(gearId, 1)
	local lines = {}
	if passiveName then
		table.insert(lines, `<font color="{hex(COLORS.GoldLight)}">{string.upper(passiveName)}</font>: {passiveText}`)
	end
	if abilityName then
		table.insert(
			lines,
			`<font color="{hex(COLORS.CyanLight)}">{string.upper(abilityName)}</font> (EVERY {cooldown} S): {abilityText}`
		)
	end
	menu.pieceText.Text = table.concat(lines, "\n")
	menu.pieceBonus.Text = `ORIGIN BONUS: PASSIVE +25% ON {string.upper(boss.origin)} HEROES`
	menu.pieceBonus.TextColor3 = originColor

	local price = OriginBossConfig.CRAFT[definition.rarity] or 0
	local have = sigils(menu, boss.origin)
	menu.craft.setText(`CRAFT: {price} SIGILS ({have}/{price})`)
	menu.craft.setPalette(if have >= price then EMERALD_PALETTE else MUTED_PALETTE)
end

local function refreshSquad(menu: OriginBossMenu, boss: Boss)
	local squad = squadOf(menu, boss.origin)
	for index, slot in menu.slots do
		local heroId = squad[index]
		MenuKit.showArt(slot.art, heroId, true, false)
		slot.plus.Visible = heroId == nil
		if heroId then
			local hero = menu.view and menu.view.heroes[heroId]
			slot.level.Text = if hero then `LV {hero.level}` else ""
			slot.stroke.Color = Origins.COLORS[boss.origin]
		else
			slot.level.Text = ""
			slot.stroke.Color = COLORS.Steel
		end
	end
	local power = squadPower(menu, squad)
	local tier = OriginBossConfig.TIERS[menu.tier]
	menu.squadPower.Text = `SQUAD POWER {compactPower(power)}`
	local color = if power >= tier.power
		then COLORS.EmeraldLight
		elseif power >= tier.power * 0.7 then COLORS.AmberLight
		else COLORS.CrimsonLight
	menu.squadPower.TextColor3 = color
	menu.tierPower.Text = `YOUR SQUAD: {compactPower(power)} POWER`
	menu.tierPower.TextColor3 = color
end

local function refreshDossier(menu: OriginBossMenu)
	local boss = OriginBossDefinitions.byId[menu.bossId]
	if boss == nil then
		return
	end
	local originColor = Origins.COLORS[boss.origin]
	menu.portrait.Image = bossArt(boss.id, true)
	menu.portraitStroke.Color = originColor
	menu.bossName.Text = string.upper(boss.name)
	menu.bossTitle.Text = boss.title
	menu.bossTitle.TextColor3 = originColor
	menu.originIcon.Image = UiIcons.Origins[boss.origin]
	menu.originName.Text = `{string.upper(boss.origin)} ORIGIN`
	menu.originName.TextColor3 = originColor

	local open = highest(menu, boss.id) + 1
	for index, tab in menu.tierTabs do
		local tier = OriginBossConfig.TIERS[index]
		local name = string.upper(tier.name)
		if index > open then
			tab.setText(`{name} (LOCKED)`)
			tab.setPalette(MUTED_PALETTE)
		else
			tab.setText(name)
			tab.setPalette(if index == menu.tier then GOLD_PALETTE else TAB_OFF)
		end
	end
	local tier = OriginBossConfig.TIERS[menu.tier]
	menu.tierLine.Text = `LV {tier.level}  •  RECOMMENDED {compactPower(tier.power)} POWER`
	local key = `{boss.id}/{tier.name}`
	local firstPaid = menu.view and menu.view.originBoss.firstPaid[key]
	menu.tierPay.Text = `A WIN: +{tier.gems} GEMS  +{tier.ore} ORE  +{tier.sigils} SIGIL{if tier.sigils == 1
		then ""
		else "S"}` .. (if firstPaid then "" else `  •  FIRST WIN +{tier.first} GEMS`)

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
		heading = "HOW TO WIN"
		body =
			`{boss.tip}\n\nAfter 75 s of fighting, FURY: he hits harder and faster every 10 s. Bosses can't be stunned. A loss uses no win.`
	end
	menu.infoHeading.Text = heading
	menu.infoBody.Text = body

	menu.dropsHeader.Text = `DROPS ON {string.upper(tier.name)}`
	menu.sigilIcon.Image = UiIcons.OriginSigils[boss.origin]
	local owned = sigils(menu, boss.origin)
	menu.sigilCount.Text = `{owned} {string.upper(boss.origin)} SIGIL{if owned == 1 then "" else "S"}`
	menu.sigilCount.TextColor3 = originColor
	for index, card in menu.pieceCards do
		local gearId = boss.items[index]
		local definition = GearDefinitions[gearId]
		card.rarity = if definition then definition.rarity else "Legendary"
		MenuKit.showGear(card.icon, gearId)
		card.plate.BackgroundColor3 = COLORS.Rarity[card.rarity] or COLORS.Steel
		local chance = dropChance(boss, menu.tier, gearId)
		card.odds.Text = if chance > 0 then percentText(chance) else "--"
		card.odds.TextColor3 = if chance > 0 then COLORS.OffWhite else COLORS.Muted
	end
	if table.find(boss.items, menu.piece) == nil then
		menu.piece = boss.items[1]
	end
	refreshPiece(menu, boss)
	refreshSquad(menu, boss)

	local left = winsLeft(menu, boss.id)
	menu.winsLabel.Text = `WINS TODAY {OriginBossConfig.WINS_PER_DAY - left}/{OriginBossConfig.WINS_PER_DAY}`
	menu.winsLabel.TextColor3 = if left > 0 then COLORS.OffWhite else COLORS.CrimsonLight
	menu.fight.setText(if left > 0 then "FIGHT" else "NO WINS LEFT")
	menu.fight.setPalette(if left > 0 then FIGHT_PALETTE else MUTED_PALETTE)
	refreshTimers(menu)
end

local function refresh(menu: OriginBossMenu)
	local view: PlayerView? = menu.view
	menu.powers = if view then heroPowers(view) else {}
	refreshRing(menu)
	if menu.bossId then
		refreshDossier(menu)
	end
end

local function showRing(menu: OriginBossMenu)
	menu.bossId = nil
	menu.pickerShade.Visible = false
	menu.ringPage.Visible = true
	menu.dossierPage.Visible = false
	menu.modal.titleLabel.Text = "ORIGIN BOSS"
	refreshRing(menu)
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

local function openPicker(menu: OriginBossMenu, slot: number)
	local boss = OriginBossDefinitions.byId[menu.bossId]
	if boss == nil then
		return
	end
	local origin = boss.origin
	local squad = squadOf(menu, origin)
	local target = math.min(slot, #squad + 1)
	local list: ScrollingFrame = menu.pickerList
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local ids = heroesOf(menu, origin)
	menu.pickerTitle.Text = `SLOT {target}: PICK A {string.upper(origin)} HERO`
	menu.pickerEmpty.Visible = #ids == 0
	menu.pickerEmpty.Text = `YOU HAVE NO {string.upper(origin)} HEROES. SUMMON SOME FIRST!`
	menu.pickerRemove.root.Visible = target <= #squad
	for order, heroId in ids do
		local definition = HeroDefinitions[heroId]
		local tile = Instance.new("TextButton")
		tile.Name = heroId
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.BackgroundColor3 = COLORS.Inset
		tile.BorderSizePixel = 0
		tile.LayoutOrder = order
		tile.ZIndex = Z + 1
		tile.Parent = list
		SuperheroTheme.corner(tile, 3)
		local at = table.find(squad, heroId)
		SuperheroTheme.stroke(
			tile,
			if at == target then COLORS.GoldLight elseif at then Origins.COLORS[origin] else COLORS.Steel,
			if at then 2.5 else 1.5
		)
		local art = MenuKit.portrait("Art", UDim2.fromScale(0.1, 0.04), UDim2.fromScale(0.8, 0.58), tile, false)
		art.ZIndex = Z + 2
		MenuKit.showArt(art, heroId, true, false)
		local name = label(
			"Name",
			string.upper(definition.name),
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.63),
			UDim2.fromScale(0.92, 0.15),
			tile
		)
		name.ZIndex = Z + 2
		local hero = menu.view and menu.view.heroes[heroId]
		local power = label(
			"Power",
			`{compactPower(menu.powers[heroId] or 0)} PWR  LV {if hero then hero.level else 1}`,
			COLORS.GoldLight,
			UDim2.fromScale(0.04, 0.8),
			UDim2.fromScale(0.92, 0.14),
			tile
		)
		power.ZIndex = Z + 2
		if at then
			local mark = label(
				"InSquad",
				`#{at}`,
				COLORS.White,
				UDim2.fromScale(0.03, 0.03),
				UDim2.fromScale(0.3, 0.14),
				tile,
				Enum.TextXAlignment.Left,
				2
			)
			mark.ZIndex = Z + 3
		end
		tile.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			place(menu, origin, target, heroId)
			closePicker(menu)
			refreshDossier(menu)
		end)
	end
	menu.pickerSlot = target
	menu.pickerShade.Visible = true
end

-- Building the pages ------------------------------------------------------------------------------

local function buildRingPage(menu: OriginBossMenu, content: Frame)
	local page = Instance.new("Frame")
	page.Name = "RingPage"
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.ZIndex = Z
	page.Parent = content
	menu.ringPage = page

	local area = Instance.new("Frame")
	area.Name = "Ring"
	area.BackgroundTransparency = 1
	area.AnchorPoint = Vector2.new(0.5, 0.5)
	area.Position = UDim2.fromScale(0.28, 0.5)
	area.Size = UDim2.fromScale(0.54, 1)
	area.ZIndex = Z
	area.Parent = page
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.DominantAxis = Enum.DominantAxis.Height
	square.Parent = area

	-- The ring's lines, each origin to the one it beats, under the plates.
	local places: { [Origin]: Vector2 } = {}
	for index, origin in Origins.RING do
		places[origin] = onRing((index - 1) * 360 / #Origins.RING, RING_RADIUS)
	end
	for _, origin in Origins.RING do
		ringLine(places[origin], places[Origins.beats(origin)], COLORS.Steel, area)
	end

	-- The middle: the time to the reset, short enough to fit between the side bosses' names.
	local middle =
		label("Middle", "WINS RESET IN", COLORS.Muted, UDim2.fromScale(0.38, 0.47), UDim2.fromScale(0.24, 0.035), area)
	middle.ZIndex = Z + 1
	menu.ringReset =
		label("Reset", "", COLORS.GoldLight, UDim2.fromScale(0.38, 0.505), UDim2.fromScale(0.24, 0.05), area, nil, 2)

	menu.nodes = {}
	for _, boss in OriginBossDefinitions.BOSSES do
		local at = places[boss.origin]
		local color = Origins.COLORS[boss.origin]
		local plate = Instance.new("TextButton")
		plate.Name = boss.id
		plate.Text = ""
		plate.AutoButtonColor = false
		plate.AnchorPoint = Vector2.new(0.5, 0.5)
		plate.Position = UDim2.fromScale(at.X, at.Y)
		plate.Size = UDim2.fromScale(NODE_SIZE, NODE_SIZE)
		plate.BackgroundColor3 = COLORS.Inset
		plate.BorderSizePixel = 0
		plate.ZIndex = Z + 1
		plate.Parent = area
		SuperheroTheme.corner(plate, 4)
		SuperheroTheme.stroke(plate, color, 2.5)
		SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)

		local art = SuperheroTheme.icon(
			"Art",
			bossArt(boss.id, false),
			UDim2.fromScale(0.5, 0.5),
			UDim2.fromScale(0.9, 0.9),
			plate,
			true
		)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.ZIndex = Z + 2
		local badge = SuperheroTheme.icon(
			"Origin",
			UiIcons.Origins[boss.origin],
			UDim2.fromScale(-0.12, -0.12),
			UDim2.fromScale(0.36, 0.36),
			plate,
			true
		)
		badge.ZIndex = Z + 3

		local below = at.Y + NODE_SIZE / 2
		local name = label(
			"Name",
			string.upper(boss.name),
			COLORS.OffWhite,
			UDim2.fromScale(at.X - 0.16, below + 0.005),
			UDim2.fromScale(0.32, 0.042),
			area
		)
		name.ZIndex = Z + 2
		local wins = label(
			"Wins",
			"",
			COLORS.EmeraldLight,
			UDim2.fromScale(at.X - 0.12, below + 0.047),
			UDim2.fromScale(0.24, 0.034),
			area
		)
		wins.ZIndex = Z + 2

		plate.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			showDossier(menu, boss.id)
		end)
		menu.nodes[boss.id] = { plate = plate, wins = wins }
	end

	-- Beside the ring: the rules and the sigils.
	local side = box("Side", UDim2.fromScale(0.57, 0.03), UDim2.fromScale(0.42, 0.94), page, COLORS.Inset)
	side.BackgroundTransparency = 0.25
	SuperheroTheme.stroke(side, COLORS.SteelDeep, 1.5)
	label(
		"Heading",
		"SIX BOSSES: TAP ONE TO FIGHT",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.9, 0.08),
		side,
		nil,
		2
	)
	local rules = label(
		"Rules",
		table.concat({
			"• A squad of 1 to 4 heroes of the boss's origin.",
			`• {OriginBossConfig.WINS_PER_DAY} wins a day per boss. A loss uses none.`,
			"• Wins pay gems, ore, SIGILS and maybe a piece.",
			"• NORMAL opens HARD, HARD opens NIGHTMARE.",
			"• Its pieces: +25% on its origin's heroes.",
		}, "\n"),
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.13),
		UDim2.fromScale(0.9, 0.44),
		side,
		Enum.TextXAlignment.Left,
		1.2
	)
	paragraph(rules, 22)
	rules.TextScaled = true

	label(
		"SigilsHeading",
		"YOUR SIGILS (CRAFT A BOSS'S PIECES)",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.6),
		UDim2.fromScale(0.9, 0.06),
		side
	)
	menu.sigilCells = {}
	for index, origin in Origins.RING do
		local column = (index - 1) % 3
		local row = (index - 1) // 3
		local cell = box(
			origin,
			UDim2.fromScale(0.05 + column * 0.305, 0.68 + row * 0.155),
			UDim2.fromScale(0.28, 0.135),
			side,
			COLORS.Track
		)
		SuperheroTheme.stroke(cell, Origins.COLORS[origin], 1.2)
		local icon = SuperheroTheme.icon(
			"Sigil",
			UiIcons.OriginSigils[origin],
			UDim2.fromScale(0.04, 0.125),
			UDim2.fromScale(0.75, 0.75),
			cell,
			true
		)
		icon.ZIndex = Z + 1
		label(
			"Origin",
			string.upper(origin),
			Origins.COLORS[origin],
			UDim2.fromScale(0.5, 0.1),
			UDim2.fromScale(0.47, 0.34),
			cell,
			Enum.TextXAlignment.Left
		)
		menu.sigilCells[origin] = label(
			"Count",
			"0",
			COLORS.White,
			UDim2.fromScale(0.5, 0.46),
			UDim2.fromScale(0.47, 0.44),
			cell,
			Enum.TextXAlignment.Left,
			2
		)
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

	-- Left: the boss.
	local frame = box("Portrait", UDim2.fromScale(0.005, 0.02), UDim2.fromScale(0.26, 0.55), page, COLORS.Track)
	SuperheroTheme.gradient(frame, COLORS.PlateTop, COLORS.Track, 90)
	menu.portraitStroke = SuperheroTheme.stroke(frame, COLORS.Steel, 2.5)
	local portrait =
		SuperheroTheme.icon("Art", "", UDim2.fromScale(0.06, 0.05), UDim2.fromScale(0.88, 0.9), frame, false)
	portrait.ZIndex = Z + 1
	menu.portrait = portrait
	menu.bossName =
		label("Name", "", COLORS.White, UDim2.fromScale(0.005, 0.585), UDim2.fromScale(0.26, 0.065), page, nil, 2)
	menu.bossTitle =
		label("Title", "", COLORS.OffWhite, UDim2.fromScale(0.005, 0.655), UDim2.fromScale(0.26, 0.04), page)
	local originIcon =
		SuperheroTheme.icon("OriginIcon", "", UDim2.fromScale(0.04, 0.7), UDim2.fromScale(0.05, 0.05), page, true)
	originIcon.ZIndex = Z + 1
	menu.originIcon = originIcon
	menu.originName = label(
		"OriginName",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.09, 0.705),
		UDim2.fromScale(0.16, 0.04),
		page,
		Enum.TextXAlignment.Left
	)

	-- Middle: the tiers and the moves.
	menu.tierTabs = {}
	for index in OriginBossConfig.TIERS do
		local tab = button(
			"Tier" .. index,
			"",
			UDim2.fromScale(0.28 + (index - 1) * 0.118, 0.02),
			UDim2.fromScale(0.112, 0.08),
			page,
			TAB_OFF
		)
		tab.root.Activated:Connect(function()
			if index > highest(menu, menu.bossId) + 1 then
				SoundPlayer.play("ui_error")
				local before = OriginBossConfig.TIERS[index - 1]
				showToast(
					menu,
					`WIN ON {string.upper(before.name)} TO OPEN {string.upper(OriginBossConfig.TIERS[index].name)}`
				)
				return
			end
			SoundPlayer.play("ui_click")
			menu.tier = index
			refreshDossier(menu)
		end)
		menu.tierTabs[index] = tab
	end
	local tierBox = box("Tier", UDim2.fromScale(0.28, 0.115), UDim2.fromScale(0.348, 0.135), page)
	SuperheroTheme.stroke(tierBox, COLORS.SteelDeep, 1.2)
	menu.tierLine =
		label("Line", "", COLORS.GoldLight, UDim2.fromScale(0.03, 0.06), UDim2.fromScale(0.94, 0.28), tierBox)
	menu.tierPower =
		label("Squad", "", COLORS.EmeraldLight, UDim2.fromScale(0.03, 0.37), UDim2.fromScale(0.94, 0.26), tierBox)
	menu.tierPay = label("Pay", "", COLORS.Muted, UDim2.fromScale(0.03, 0.68), UDim2.fromScale(0.94, 0.24), tierBox)

	menu.infoTabs = {}
	for index, info in INFO_TABS do
		local tab = button(
			info.key,
			info.label,
			UDim2.fromScale(0.28 + (index - 1) * 0.0875, 0.265),
			UDim2.fromScale(0.0835, 0.07),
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
	local infoBox = box("Info", UDim2.fromScale(0.28, 0.345), UDim2.fromScale(0.348, 0.345), page)
	SuperheroTheme.stroke(infoBox, COLORS.SteelDeep, 1.2)
	menu.infoHeading = label(
		"Heading",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.04),
		UDim2.fromScale(0.92, 0.15),
		infoBox,
		Enum.TextXAlignment.Left,
		2
	)
	menu.infoBody = paragraph(
		label(
			"Body",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.22),
			UDim2.fromScale(0.92, 0.74),
			infoBox,
			Enum.TextXAlignment.Left,
			1
		),
		20
	)

	-- Right: the drops.
	menu.dropsHeader = label(
		"Drops",
		"DROPS",
		COLORS.GoldLight,
		UDim2.fromScale(0.645, 0.02),
		UDim2.fromScale(0.16, 0.055),
		page,
		Enum.TextXAlignment.Left,
		2
	)
	local sigilIcon =
		SuperheroTheme.icon("SigilIcon", "", UDim2.fromScale(0.81, 0.015), UDim2.fromScale(0.035, 0.065), page, true)
	sigilIcon.ZIndex = Z + 1
	menu.sigilIcon = sigilIcon
	menu.sigilCount = label(
		"Sigils",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.845, 0.025),
		UDim2.fromScale(0.15, 0.045),
		page,
		Enum.TextXAlignment.Left
	)
	menu.pieceCards = {}
	for index = 1, 5 do
		local x = 0.645 + (index - 1) * 0.0705
		local plate = Instance.new("TextButton")
		plate.Name = "Piece" .. index
		plate.Text = ""
		plate.AutoButtonColor = false
		plate.BackgroundColor3 = COLORS.Steel
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromScale(x, 0.09)
		plate.Size = UDim2.fromScale(0.064, 0.125)
		plate.ZIndex = Z + 1
		plate.Parent = page
		SuperheroTheme.corner(plate, 3)
		SuperheroTheme.gradient(plate, COLORS.White, COLORS.Inset, 90)
		local stroke = SuperheroTheme.stroke(plate, COLORS.Steel, 1.5)
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromScale(0.08, 0.08)
		icon.Size = UDim2.fromScale(0.84, 0.84)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ResampleMode = Enum.ResamplerMode.Pixelated
		icon.ZIndex = Z + 2
		icon.Parent = plate
		local odds = label("Odds", "", COLORS.OffWhite, UDim2.fromScale(x, 0.22), UDim2.fromScale(0.064, 0.04), page)
		local card = { plate = plate, stroke = stroke, icon = icon, odds = odds, rarity = "Legendary" }
		plate.Activated:Connect(function()
			local boss = OriginBossDefinitions.byId[menu.bossId]
			if boss then
				SoundPlayer.play("ui_click")
				menu.piece = boss.items[index]
				refreshPiece(menu, boss)
			end
		end)
		menu.pieceCards[index] = card
	end
	local pieceBox = box("Piece", UDim2.fromScale(0.645, 0.275), UDim2.fromScale(0.35, 0.415), page)
	SuperheroTheme.stroke(pieceBox, COLORS.SteelDeep, 1.2)
	menu.pieceName = label(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.03),
		UDim2.fromScale(0.92, 0.11),
		pieceBox,
		Enum.TextXAlignment.Left,
		2
	)
	menu.pieceKind = label(
		"Kind",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.145),
		UDim2.fromScale(0.92, 0.07),
		pieceBox,
		Enum.TextXAlignment.Left
	)
	local pieceText = paragraph(
		label(
			"Text",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.23),
			UDim2.fromScale(0.92, 0.5),
			pieceBox,
			Enum.TextXAlignment.Left,
			1
		),
		16
	)
	pieceText.RichText = true
	menu.pieceText = pieceText
	menu.pieceBonus = paragraph(
		label(
			"Bonus",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.74),
			UDim2.fromScale(0.92, 0.065),
			pieceBox,
			Enum.TextXAlignment.Left
		),
		14
	)
	menu.craft =
		button("Craft", "CRAFT", UDim2.fromScale(0.04, 0.815), UDim2.fromScale(0.92, 0.16), pieceBox, MUTED_PALETTE)
	menu.craft.root.Activated:Connect(function()
		local boss = OriginBossDefinitions.byId[menu.bossId]
		local definition = GearDefinitions[menu.piece]
		if boss == nil or definition == nil then
			return
		end
		local price = OriginBossConfig.CRAFT[definition.rarity] or 0
		if sigils(menu, boss.origin) < price then
			SoundPlayer.play("ui_error")
			showToast(menu, `NOT ENOUGH SIGILS: {price} {string.upper(boss.origin)} SIGILS CRAFT IT`)
			return
		end
		SoundPlayer.play("ui_click")
		menu.callbacks.onCraft(menu.piece)
	end)

	-- Bottom: the squad, the wins and FIGHT.
	menu.toast =
		label("Toast", "", COLORS.CrimsonLight, UDim2.fromScale(0.28, 0.7), UDim2.fromScale(0.715, 0.045), page, nil, 2)
	menu.toast.Visible = false
	label(
		"SquadHeading",
		"SQUAD",
		COLORS.GoldLight,
		UDim2.fromScale(0.005, 0.765),
		UDim2.fromScale(0.08, 0.05),
		page,
		Enum.TextXAlignment.Left,
		2
	)
	menu.squadPower = label(
		"SquadPower",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.09, 0.77),
		UDim2.fromScale(0.25, 0.04),
		page,
		Enum.TextXAlignment.Left
	)
	menu.slots = {}
	for index = 1, SQUAD_SIZE do
		local slot = Instance.new("TextButton")
		slot.Name = "Slot" .. index
		slot.Text = ""
		slot.AutoButtonColor = false
		slot.BackgroundColor3 = COLORS.Inset
		slot.BorderSizePixel = 0
		slot.Position = UDim2.fromScale(0.005 + (index - 1) * 0.088, 0.825)
		slot.Size = UDim2.fromScale(0.08, 0.165)
		slot.ZIndex = Z + 1
		slot.Parent = page
		SuperheroTheme.corner(slot, 3)
		local stroke = SuperheroTheme.stroke(slot, COLORS.Steel, 2)
		local art = MenuKit.portrait("Art", UDim2.fromScale(0.06, 0.04), UDim2.fromScale(0.88, 0.7), slot, false)
		art.ZIndex = Z + 2
		local plus =
			label("Plus", "+", COLORS.Muted, UDim2.fromScale(0.2, 0.15), UDim2.fromScale(0.6, 0.6), slot, nil, 2)
		plus.ZIndex = Z + 2
		local level = label("Level", "", COLORS.OffWhite, UDim2.fromScale(0.05, 0.76), UDim2.fromScale(0.9, 0.2), slot)
		level.ZIndex = Z + 2
		slot.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			openPicker(menu, index)
		end)
		menu.slots[index] = { root = slot, stroke = stroke, art = art, plus = plus, level = level }
	end
	menu.winsLabel =
		label("Wins", "", COLORS.OffWhite, UDim2.fromScale(0.37, 0.79), UDim2.fromScale(0.27, 0.075), page, nil, 2)
	menu.resetLabel = label("Reset", "", COLORS.Muted, UDim2.fromScale(0.37, 0.88), UDim2.fromScale(0.27, 0.045), page)
	menu.fight =
		button("Fight", "FIGHT", UDim2.fromScale(0.665, 0.785), UDim2.fromScale(0.33, 0.2), page, FIGHT_PALETTE)
	menu.fight.root.Activated:Connect(function()
		local boss = OriginBossDefinitions.byId[menu.bossId]
		if boss == nil then
			return
		end
		local squad = squadOf(menu, boss.origin)
		if #heroesOf(menu, boss.origin) == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, `YOU HAVE NO {string.upper(boss.origin)} HEROES`)
			return
		elseif #squad == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, "PICK 1 TO 4 HEROES")
			return
		elseif winsLeft(menu, boss.id) == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, `NO WINS LEFT TODAY  •  {menu.resetLabel.Text}`)
			return
		end
		menu.modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.callbacks.onFight(boss.id, OriginBossConfig.TIERS[menu.tier].name, table.clone(squad))
	end)
end

local function buildPicker(menu: OriginBossMenu, content: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "PickerShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.Visible = false
	shade.ZIndex = Z + 20
	shade.Parent = content
	shade.Activated:Connect(function()
		closePicker(menu)
	end)
	menu.pickerShade = shade

	local panel = Instance.new("TextButton")
	panel.Name = "Panel"
	panel.Text = ""
	panel.AutoButtonColor = false
	panel.BackgroundColor3 = COLORS.NavyBottom
	panel.BorderSizePixel = 0
	panel.Position = UDim2.fromScale(0.1, 0.04)
	panel.Size = UDim2.fromScale(0.8, 0.92)
	panel.ZIndex = Z + 1
	panel.Parent = shade
	SuperheroTheme.corner(panel, 4)
	SuperheroTheme.stroke(panel, COLORS.Gold, 2.5)

	menu.pickerTitle = label(
		"Title",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.025),
		UDim2.fromScale(0.62, 0.09),
		panel,
		Enum.TextXAlignment.Left,
		2
	)
	menu.pickerRemove =
		button("Remove", "REMOVE", UDim2.fromScale(0.66, 0.02), UDim2.fromScale(0.18, 0.1), panel, FIGHT_PALETTE)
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
	local close = button("Close", "X", UDim2.fromScale(0.86, 0.02), UDim2.fromScale(0.11, 0.1), panel, TAB_OFF)
	close.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		closePicker(menu)
	end)

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.03, 0.15)
	list.Size = UDim2.fromScale(0.94, 0.82)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = COLORS.Gold
	list.ZIndex = Z + 1
	list.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(0.15, 0.4)
	grid.CellPadding = UDim2.fromScale(0.012, 0.02)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 0.78
	aspect.Parent = grid
	menu.pickerList = list
	menu.pickerEmpty =
		label("Empty", "", COLORS.CrimsonLight, UDim2.fromScale(0.1, 0.45), UDim2.fromScale(0.8, 0.08), panel, nil, 2)
end

local function buildResult(menu: OriginBossMenu, menuLayer: Frame)
	local result = SuperheroTheme.modal({
		name = "OriginBossResult",
		title = "ORIGIN BOSS",
		parent = menuLayer,
		size = UDim2.fromScale(0.56, 0.66),
	})
	local content = result.content
	menu.resultTitle = label(
		"Ending",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.9, 0.13),
		content,
		nil,
		2.4
	)
	menu.resultLines = paragraph(
		label(
			"Lines",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.05, 0.2),
			UDim2.fromScale(0.66, 0.54),
			content,
			Enum.TextXAlignment.Left,
			1.2
		),
		24
	)
	menu.resultLines.RichText = true

	local dropCard = box("Drop", UDim2.fromScale(0.74, 0.22), UDim2.fromScale(0.21, 0.36), content, COLORS.Steel)
	SuperheroTheme.gradient(dropCard, COLORS.White, COLORS.Inset, 90)
	menu.resultDropStroke = SuperheroTheme.stroke(dropCard, COLORS.Ink, 2)
	local dropIcon = Instance.new("ImageLabel")
	dropIcon.Name = "Icon"
	dropIcon.BackgroundTransparency = 1
	dropIcon.Position = UDim2.fromScale(0.08, 0.08)
	dropIcon.Size = UDim2.fromScale(0.84, 0.84)
	dropIcon.ScaleType = Enum.ScaleType.Fit
	dropIcon.ResampleMode = Enum.ResamplerMode.Pixelated
	dropIcon.ZIndex = Z + 1
	dropIcon.Parent = dropCard
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = dropCard
	menu.resultDrop = dropCard
	menu.resultDropIcon = dropIcon

	local again =
		button("Again", "FIGHT AGAIN", UDim2.fromScale(0.06, 0.8), UDim2.fromScale(0.42, 0.15), content, FIGHT_PALETTE)
	local leave = button("Leave", "LEAVE", UDim2.fromScale(0.52, 0.8), UDim2.fromScale(0.42, 0.15), content, TAB_OFF)

	local function leaveFight()
		if not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		menu.callbacks.onLeave()
	end
	again.root.Activated:Connect(function()
		result.shade.Visible = false
		SoundPlayer.play("ui_click")
		OriginBossMenu.open(menu, menu.resultBoss, menu.resultTier)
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
	}
	local content = modal.content
	buildRingPage(menu, content)
	buildDossierPage(menu, content)
	buildPicker(menu, content)
	buildResult(menu, menuLayer)

	local function closeMenu()
		if not modal.shade.Visible then
			return
		end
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
			if menu.pickerShade.Visible then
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

function OriginBossMenu.crafted(menu: OriginBossMenu, gearId: string, quality: number)
	local definition = GearDefinitions[gearId]
	SoundPlayer.play("prog_craft", { force = true })
	if menu.bossId then
		showToast(
			menu,
			`CRAFTED {if definition then string.upper(definition.name) else gearId} (GRADE {GearStats.grade(quality)}): IN YOUR BAG`,
			COLORS.EmeraldLight
		)
	end
end

function OriginBossMenu.craftRefused(menu: OriginBossMenu, reason: string)
	SoundPlayer.play("ui_error")
	if menu.bossId then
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
	local tierName = string.upper(shown.tier)
	local originName = string.upper(boss.origin)
	local lines: { string } = {}
	local gold = hex(COLORS.GoldLight)
	if shown.won then
		menu.resultTitle.Text = `{string.upper(boss.name)} FALLS!`
		menu.resultTitle.TextColor3 = COLORS.GoldLight
		table.insert(lines, `{tierName} WON IN {math.round(shown.seconds)} S`)
	else
		menu.resultTitle.Text = "DEFEATED"
		menu.resultTitle.TextColor3 = COLORS.CrimsonLight
		table.insert(lines, `YOUR SQUAD FELL ON {tierName}. A LOSS USES NO WIN.`)
		table.insert(lines, `<font color="{gold}">TIP:</font> {boss.tip}`)
	end
	if shown.paid then
		table.insert(
			lines,
			`<font color="{gold}">+{SuperheroTheme.withCommas(shown.gems)} GEMS  +{shown.ore} ORE  +{shown.sigils} {originName} SIGIL{if shown.sigils
					== 1
				then ""
				else "S"}</font> (YOU HAVE {shown.sigilsOwned})`
		)
		if shown.first then
			table.insert(
				lines,
				`<font color="{gold}">FIRST {tierName} WIN: +{SuperheroTheme.withCommas(shown.firstGems)} GEMS</font>`
			)
			local index = OriginBossRules.tierIndex(shown.tier)
			local nextTier = if index then OriginBossConfig.TIERS[index + 1] else nil
			if nextTier then
				table.insert(lines, `{string.upper(nextTier.name)} IS OPEN!`)
			end
		end
		local drop = shown.drop
		if drop then
			local definition = GearDefinitions[drop.gearId]
			local name = if definition then string.upper(definition.name) else drop.gearId
			if shown.soldGems > 0 then
				local why = if shown.autoSold then "AUTO SELL" else "BAG FULL"
				table.insert(lines, `{name} SOLD ({why}): +{SuperheroTheme.withCommas(shown.soldGems)} GEMS`)
			else
				table.insert(lines, `DROP: {name} (GRADE {GearStats.grade(drop.quality)})`)
			end
		else
			table.insert(lines, "NO PIECE THIS TIME")
		end
	elseif shown.won then
		table.insert(lines, "NO WINS LEFT TODAY: THIS WIN PAID NOTHING")
	end
	table.insert(lines, `WINS LEFT TODAY: {shown.winsLeft}/{OriginBossConfig.WINS_PER_DAY}`)
	menu.resultLines.Text = table.concat(lines, "\n")

	local drop = shown.drop
	menu.resultDrop.Visible = drop ~= nil
	if drop then
		local definition = GearDefinitions[drop.gearId]
		local rarity = if definition then definition.rarity else "Legendary"
		MenuKit.showGear(menu.resultDropIcon, drop.gearId)
		menu.resultDrop.BackgroundColor3 = COLORS.Rarity[rarity] or COLORS.Steel
		menu.resultDropStroke.Color = COLORS.Rarity[rarity] or COLORS.Ink
	end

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
	menu.result.shade.Visible = false
end

return OriginBossMenu
