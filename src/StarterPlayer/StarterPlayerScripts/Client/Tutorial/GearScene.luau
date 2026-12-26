--!strict
-- What follows the first mission's fight, staged in Dr Demise's arena: VICTORY with the four heroes
-- levelling up, the starter weapon and armor dropping in, choosing who wears them, and both flying
-- into their slots while the numbers climb. The server decides everything; the numbers shown before
-- the tap are the pieces' own (their rolls come from their quality, GearRolls.roll).
-- Drawn every frame like the entrance (OpeningFilm), on StageArt's 960 x 540 stage.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = ReplicatedStorage.Features
local Config = require(Features.Tutorial.TutorialConfig)
local EmblemStats = require(Features.Emblems.EmblemStats)
local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearStats = require(Features.Gear.GearStats)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local HeroStats = require(Features.Heroes.HeroStats)
local Icons = require(Features.UI.UiIcons)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Sheets = require(Features.Sprites.SpriteSheets)
local Client = script.Parent.Parent
local Kit = require(Client.UI.MenuKit)
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local Art = require(script.Parent.StageArt)

local C = Theme.COLORS
local put, plain, picture = Art.put, Art.plain, Art.picture
local words, layer, band = Art.words, Art.layer, Art.band
local ramp, out, flashAt = Art.ramp, Art.out, Art.flashAt
local center = Vector2.new(0.5, 0.5)
local arena = Sheets.backgrounds[Config.BOSS_MAP]

type View = PlayerDataTypes.PlayerView
type Phase = "Win" | "Drop" | "Choose" | "Wear"

-- Seconds. WIN and DROP go on by themselves, or at a tap once they've shown what they're for.
local WIN, DROP = 4.1, 2.4
-- The heroes level up one after another, then the whole team at once as its power climbs.
local XP_AT, XP_TIME, XP_EVERY = 0.55, 0.42, 0.3
local POWER_AT, POWER_TIME = 2.3, 0.65
-- A hero crouches this long before the level sends them up, and is in the air this long.
local CROUCH, LEAP = 0.14, 0.46
-- The first piece hits the ground, and later its slot; the second follows this much later.
local LAND_AT, LAND_EVERY = 0.32, 0.36
local FLY, FLY_EVERY = 0.4, 0.5
local COUNT_TIME = 1.1
local WEAR = 3.2
local FADE = 0.25

-- Where the big hero stands and their gear slots, on the stage.
local HERO_X, HERO_FEET, HERO_TALL = -300, 118, 262
local SLOT_X = -118
local SLOTS = { { "Weapon", -146 }, { "Armor", -36 }, { "Accessory", 74 } }
local CARD_X, CARD_Y, CARD_W, CARD_H = 206, -62, 430, 268

-- The two pieces in the order they come: where each lands, its slot and its line on the card.
type Piece = { gearId: string, slot: string, dropX: number, slotY: number, cardY: number }
local PIECES: { Piece } = {
	{ gearId = Config.WEAPON, slot = "Weapon", dropX = -150, slotY = -146, cardY = -92 },
	{ gearId = Config.ARMOR, slot = "Armor", dropX = 150, slotY = -36, cardY = -22 },
}
local CARD_ICON_X, CARD_ICON = -166, 66
local tint = C.Rarity[GearDefinitions[Config.WEAPON].rarity]

local GearScene = {}

export type Scene = {
	-- The server took the choice: the gear goes on, then `onDone`.
	worn: () -> (),
	refused: () -> (),
}

local function copyWith(view: View, id: string?, level: number?): View
	local copy = table.clone(view)
	if id then
		copy.gear = table.clone(view.gear)
		for index, piece in PIECES do
			table.insert(
				copy.gear,
				{ id = -index, gearId = piece.gearId, quality = Config.QUALITY, hero = id, level = 0 } :: any
			)
		end
	end
	if level then
		copy.heroes = table.clone(view.heroes)
		for _, each in view.team do
			local hero = table.clone(view.heroes[each])
			hero.level = level
			copy.heroes[each] = hero
		end
	end
	return copy
end

local function bonuses(view: View): { [string]: any }
	return EmblemStats.heroBonuses(view.gear, view.emblems, view.heroes)
end

local function teamPower(view: View): number
	return HeroStats.teamPower(view.team, view.heroes, bonuses(view))
end

type Numbers = { hp: number, attack: number, power: number }

local function heroNumbers(view: View, id: string): Numbers
	local hero = view.heroes[id]
	local bonus = bonuses(view)[id]
	local ascended = hero.ascended == true
	local sheet = HeroStats.sheet(id, hero.level, hero.grade, bonus, ascended)
	return {
		hp = sheet.maxHp,
		attack = sheet.attack,
		power = HeroStats.power(id, hero.level, hero.grade, bonus, ascended),
	}
end

-- Pieces of light thrown out of a spot. `draw` takes the seconds since.
local function sparks(
	parent: Instance,
	count: number,
	reach: number,
	z: number,
	colors: { Color3 }?
): (number, number, number) -> ()
	local palette = colors or { tint, C.GoldLight, C.White, C.PurpleLight }
	local bits = {}
	for index = 1, count do
		bits[index] = plain(parent, "Spark" .. index, palette[index % #palette + 1], z)
		bits[index].Visible = false
	end
	return function(age: number, x: number, y: number)
		local p = age / 0.6
		for index, bit in bits do
			bit.Visible = p >= 0 and p < 1
			if bit.Visible then
				local angle = index / count * math.pi * 2 + index % 3 * 0.2
				local far = out(p) * reach * (0.6 + index * 7 % 10 / 20)
				local side = (4 + index % 3 * 3) * (1 - p)
				put(bit, x + math.cos(angle) * far, y + math.sin(angle) * far + 60 * p * p, side, side)
			end
		end
	end
end

-- A column of light that shoots up from the floor behind a hero, and streaks that rise in it.
-- `draw` takes the seconds since, and how strong it is.
local function pillar(parent: Instance, name: string, z: number): (number, number, number) -> ()
	local beams = {}
	for index, color in { C.Emerald, C.GoldLight, C.White } do
		local beam = plain(parent, name .. "Beam" .. index, color, z)
		beam.AnchorPoint = Vector2.new(0.5, 1)
		beam.Visible = false
		local soft = Instance.new("UIGradient")
		soft.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.25),
			NumberSequenceKeypoint.new(0.7, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		soft.Parent = beam
		beams[index] = beam
	end
	local streaks = {}
	for index = 1, 8 do
		streaks[index] = plain(parent, name .. "Streak" .. index, if index % 2 == 0 then C.GoldLight else C.White, z)
		streaks[index].Visible = false
	end
	return function(age: number, x: number, feet: number)
		local lit = age >= 0 and age < 0.6
		for index, beam in beams do
			beam.Visible = lit
			if lit then
				local wide = (170 - 50 * index) * (1 - ramp(age, 0.1, 0.5)) ^ 1.5
				put(beam, x, feet, wide, 420 * out(ramp(age, 0, 0.12)))
				beam.BackgroundTransparency = 0.35 + 0.65 * ramp(age, 0.15, 0.45)
			end
		end
		for index, streak in streaks do
			local p = ramp(age, index * 0.045, 0.55)
			streak.Visible = p > 0 and p < 1
			if streak.Visible then
				local side = (index * 5 % 8 - 3.5) * 17
				put(streak, x + side, feet - 210 * out(p), 5, 34 * (1 - p) + 4)
			end
		end
	end
end

local function comma(value: number): string
	return Theme.withCommas(math.round(value))
end

-- Every picture the scene shows besides the fight's own.
function GearScene.images(): { string }
	local images = { arena.image, Icons.SummonGalaxy, Icons.ShockwaveRing }
	for _, piece in PIECES do
		table.insert(images, Sheets.gear[piece.gearId].image)
	end
	return images
end

-- `send` asks the server for the wearer;
-- `onDone` runs once the gear is on and the scene has gone black.
function GearScene.play(
	gui: ScreenGui,
	view: View,
	shake: boolean,
	flashes: boolean,
	send: (string) -> (),
	onDone: () -> ()
): Scene
	local stage = Art.stage(gui, "GearScene", 40)
	local root, screen = stage.root, stage.screen
	local map = picture(screen, "Arena", arena.image, 1)
	map.Visible = true
	local shade = plain(screen, "Shade", C.Ink, 2)
	local halo = picture(screen, "Halo", Icons.SummonGalaxy, 3)
	halo.ImageColor3 = tint
	halo.ImageTransparency = 0.55

	-- What the gear does for each hero, and who gains the most power from it.
	local levelOne = copyWith(view, nil, 1)
	local base, before = teamPower(view), teamPower(levelOne)
	local gains: { [string]: { old: Numbers, new: Numbers, team: number } } = {}
	local best = view.team[1]
	for _, id in view.team do
		local with = copyWith(view, id)
		gains[id] = { old = heroNumbers(view, id), new = heroNumbers(with, id), team = teamPower(with) }
		if gains[id].team > gains[best].team then
			best = id
		end
	end

	-- VICTORY: the team on the arena floor.
	local win = layer(screen, "Win", 5)
	local winBand = band(win, "Band", C.Gold, 1)
	local title, titleZoom = words(win, "Title", "VICTORY!", C.White, 5, 4)
	Theme.gradient(title, C.White, C.GoldLight)
	title.Rotation = -3
	local team = {}
	for slot, id in view.team do
		local sheet = Sheets.heroes[id]
		local x = (2.5 - slot) * 212
		local color = C.Rarity[HeroDefinitions[id].rarity] or C.Gold
		local shadow = plain(win, "Shadow" .. slot, Color3.new(), 5)
		shadow.BackgroundTransparency = 0.5
		Theme.corner(shadow, 60)
		put(shadow, x - 6, 96, 104, 14)
		local ring = picture(win, "Ring" .. slot, Icons.ShockwaveRing, 6)
		ring.ImageColor3 = C.EmeraldLight
		local name = words(win, "Name" .. slot, string.upper(HeroDefinitions[id].name), C.White, 2, 9)
		put(name, x, 124, 196, 20)
		name.TextColor3 = color:Lerp(C.White, 0.45)
		local level, levelZoom = words(win, "Level" .. slot, "LV 1", C.White, 2, 9)
		put(level, x - 72, 150, 52, 20)
		local more = heroNumbers(view, id).power - heroNumbers(levelOne, id).power
		local gain, gainZoom = words(win, "HeroGain" .. slot, `+{comma(more)} POWER`, C.GoldLight, 2, 12)
		local track = plain(win, "Track" .. slot, C.Track, 8)
		put(track, x + 28, 150, 134, 16)
		Theme.stroke(track, C.Ink, 3)
		local fill = plain(track, "Fill", C.White, 9)
		fill.AnchorPoint = Vector2.zero
		fill.Position = UDim2.new()
		Theme.gradient(fill, C.EmeraldLight, C.Emerald)
		local up, upZoom = words(win, "Up" .. slot, "LEVEL UP!", C.White, 3, 12)
		Theme.gradient(up, C.White, C.GoldLight)
		team[slot] = {
			x = x,
			sheet = sheet,
			actor = Art.actor(win, "Hero" .. slot, sheet, false, 7),
			glow = Art.actor(win, "Glow" .. slot, sheet, false, 10),
			ring = ring,
			level = level,
			levelZoom = levelZoom,
			gain = gain,
			gainZoom = gainZoom,
			pillar = pillar(win, "Pillar" .. slot, 6),
			sparks = sparks(win, 22, 150, 11, { C.EmeraldLight, C.GoldLight, C.White, C.Gold }),
			reached = view.heroes[id].level,
			fill = fill,
			up = up,
			upZoom = upZoom,
			at = XP_AT + (slot - 1) * XP_EVERY + XP_TIME,
		}
	end
	local winPower, winPowerZoom = words(win, "Power", "", C.White, 3, 9)
	put(winPower, 0, 196, 460, 38)
	local winGain, winGainZoom = words(win, "Gain", "", C.EmeraldLight, 3, 9)
	put(winGain, 0, 236, 300, 40)
	local winSparks = sparks(win, 34, 430, 8, { C.GoldLight, C.White, C.EmeraldLight, C.Gold })

	-- The pieces themselves: they drop in, wait on the card, then fly to their slots.
	local dim = plain(screen, "Dim", C.Ink, 6)
	local items = {}
	for index, piece in PIECES do
		local definition = GearDefinitions[piece.gearId]
		local glow = picture(screen, piece.slot .. "Halo", Icons.SummonGalaxy, 12)
		glow.ImageColor3 = tint
		local art = picture(screen, piece.slot .. "Art", "", 30)
		Kit.showGear(art, piece.gearId)
		local ring = picture(screen, piece.slot .. "Ring", Icons.ShockwaveRing, 31)
		local name, nameZoom = words(screen, piece.slot .. "Drop", string.upper(definition.name), C.PurpleLight, 3, 33)
		items[index] = {
			piece = piece,
			definition = definition,
			halo = glow,
			art = art,
			ring = ring,
			name = name,
			nameZoom = nameZoom,
			sparks = sparks(screen, 26, 260, 32),
			land = LAND_AT + (index - 1) * LAND_EVERY,
			fly = (index - 1) * FLY_EVERY,
		}
	end
	local lastLand = items[#items].land
	local newGear, newGearZoom = words(screen, "NewGear", "NEW GEAR!", C.White, 5, 33)
	Theme.gradient(newGear, C.White, C.PurpleLight)

	-- Choosing: the hero with their slots on the left, what the gear gives on the right.
	local choose = layer(screen, "Choose", 13)
	local header = words(choose, "Header", "WHO GETS THE GEAR?", C.GoldLight, 4, 4)
	put(header, 0, -232, 640, 40)
	local floor = picture(choose, "Floor", Icons.ShockwaveRing, 2)
	floor.Visible = true
	local bigShadow = plain(choose, "Shadow", Color3.new(), 3)
	bigShadow.BackgroundTransparency = 0.45
	Theme.corner(bigShadow, 80)
	local heroName = words(choose, "HeroName", "", C.White, 3, 6)
	put(heroName, HERO_X, 142, 300, 26)

	local slots: { [string]: { frame: Frame, edge: UIStroke, plus: TextLabel } } = {}
	for _, spec in SLOTS do
		local name, y = spec[1] :: string, spec[2] :: number
		local mine = name ~= "Accessory"
		local slot = plain(choose, name .. "Slot", C.Track, 5)
		put(slot, SLOT_X, y, 88, 88)
		local edge = Theme.stroke(slot, if mine then C.GoldLight else C.SteelDeep, if mine then 4 else 3)
		local plus = words(slot, "Plus", "+", if mine then C.GoldLight else C.Slate, 2, 6)
		plus.Position = UDim2.fromScale(0.5, 0.42)
		plus.Size = UDim2.fromScale(0.6, 0.6)
		local label = words(slot, "SlotName", string.upper(name), if mine then C.White else C.Muted, 2, 40)
		label.Position = UDim2.fromScale(0.5, 0.87)
		label.Size = UDim2.fromScale(0.94, 0.19)
		if mine then
			slots[name] = { frame = slot, edge = edge, plus = plus }
		end
	end

	local card = plain(choose, "Card", C.White, 4)
	put(card, CARD_X, CARD_Y, CARD_W, CARD_H)
	Theme.gradient(card, tint:Lerp(C.Ink, 0.66), C.NavyBottom)
	Theme.stroke(card, tint, 4)
	for _, item in items do
		local piece, definition = item.piece, item.definition
		local tile = plain(card, piece.slot .. "Tile", C.Track, 5)
		put(tile, CARD_ICON_X, piece.cardY, CARD_ICON, CARD_ICON)
		Theme.stroke(tile, tint, 2)
		-- Its shape stays on the card once it has flown to the slot.
		local ghost = picture(card, piece.slot .. "Ghost", "", 6)
		Kit.showGear(ghost, piece.gearId)
		ghost.Visible = true
		ghost.ImageColor3 = C.Ink
		ghost.ImageTransparency = 0.35
		put(ghost, CARD_ICON_X, piece.cardY, CARD_ICON - 6, CARD_ICON - 6)
		local function line(name: string, value: string, color: Color3, y: number, h: number)
			local text = words(card, piece.slot .. name, value, color, 2, 6)
			text.TextXAlignment = Enum.TextXAlignment.Left
			put(text, 40, piece.cardY + y, 312, h)
		end
		line("Name", string.upper(definition.name), C.White, -21, 22)
		line("Kind", `{string.upper(definition.rarity)} {string.upper(piece.slot)}`, tint:Lerp(C.White, 0.3), 2, 16)
		line("Stat", GearStats.describe(piece.gearId, Config.QUALITY, 0)[1], C.EmeraldLight, 23, 18)
	end
	local rule = plain(card, "Rule", tint, 5)
	put(rule, 0, 20, CARD_W - 40, 3)
	-- Before > after.
	local function row(name: string, y: number)
		local what = words(card, name, name, C.Muted, 2, 6)
		what.TextXAlignment = Enum.TextXAlignment.Left
		put(what, -142, y, 100, 22)
		local old = words(card, name .. "Old", "", C.OffWhite, 2, 6)
		put(old, -34, y, 96, 24)
		local arrow = words(card, name .. "Arrow", ">", C.EmeraldLight, 2, 6)
		put(arrow, 34, y, 24, 22)
		local new, zoom = words(card, name .. "New", "", C.EmeraldLight, 3, 6)
		put(new, 124, y, 140, 30)
		return { old = old, new = new, zoom = zoom }
	end
	local rows = {
		{ key = "attack", row = row("ATTACK", 44) },
		{ key = "hp", row = row("MAX HP", 77) },
		{ key = "power", row = row("POWER", 110) },
	}
	-- The numbers `climb` of the way (0 to 1) from the old to the new.
	local function showNumbers(id: string, climb: number)
		local old, new = gains[id].old :: any, gains[id].new :: any
		for _, each in rows do
			local from, to = old[each.key], new[each.key]
			each.row.old.Text = comma(from)
			each.row.new.Text = comma(from + (to - from) * climb)
		end
	end

	local equip = Theme.arcadeButton({
		name = "Equip",
		text = "EQUIP",
		position = UDim2.new(0.5, CARD_X, 0.5, 118),
		size = UDim2.fromOffset(330, 76),
		anchor = center,
		palette = Theme.BUTTONS.Green,
		parent = choose,
		zIndex = 8,
	})
	local equipZoom = Instance.new("UIScale")
	equipZoom.Parent = equip.root
	local stamp, stampZoom = words(choose, "Equipped", "EQUIPPED!", C.White, 5, 12)
	Theme.gradient(stamp, C.White, C.EmeraldLight)
	put(stamp, CARD_X, 112, 380, 60)
	stamp.Rotation = -4
	local teamLine = words(choose, "TeamPower", "", C.GoldLight, 3, 9)
	put(teamLine, 0, 214, 620, 40)

	-- The four to choose from.
	local picks: { { id: string, button: TextButton, edge: UIStroke } } = {}
	local chosen = best
	local big: any, bigGlow: any
	local chosenAt = 0
	local phase: Phase = "Win"
	local phaseAt = os.clock()
	local locked, wearing = false, false
	local function choosePick(id: string)
		chosen, chosenAt = id, os.clock()
		if big then
			big.label:Destroy()
			bigGlow.label:Destroy()
		end
		big = Art.actor(choose, "BigHero", Sheets.heroes[id], false, 4)
		bigGlow = Art.actor(choose, "BigGlow", Sheets.heroes[id], false, 5)
		heroName.Text = string.upper(HeroDefinitions[id].name)
		local color = C.Rarity[HeroDefinitions[id].rarity] or C.Gold
		heroName.TextColor3 = color:Lerp(C.White, 0.45)
		floor.ImageColor3 = color
		showNumbers(id, 1)
		for _, pick in picks do
			pick.edge.Color = if pick.id == id then C.GoldLight else C.SteelDeep
			pick.edge.Thickness = if pick.id == id then 5 else 3
			pick.button.BackgroundColor3 = if pick.id == id then C.PlateTop else C.NavyBottom
		end
	end
	for slot, id in view.team do
		local button = Instance.new("TextButton")
		button.Name = "Pick" .. slot
		button.Text = ""
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		button.AnchorPoint = center
		button.ZIndex = 8
		button.Parent = choose
		put(button, (2.5 - slot) * 104, 212, 90, 76)
		local edge = Theme.stroke(button, C.SteelDeep, 3)
		local face = Kit.portrait("Portrait", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.94, 0.94), button, false)
		face.AnchorPoint = center
		face.ZIndex = 9
		Kit.showArt(face, id, true, false)
		if id == best then
			local tag = words(button, "Best", "BEST", C.GoldLight, 2, 11)
			tag.Position = UDim2.fromScale(0.5, 0)
			tag.Size = UDim2.fromScale(0.72, 0.3)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = C.CrimsonDeep
			tag.TextColor3 = C.White
		end
		table.insert(picks, { id = id, button = button, edge = edge })
		button.Activated:Connect(function()
			if phase == "Choose" and not locked and chosen ~= id then
				Sound.play("ui_click")
				choosePick(id)
			end
		end)
	end
	choosePick(best)

	local bang = plain(screen, "Flash", C.White, 50)

	local played: { [string]: boolean } = {}
	-- Once per scene, when `t` gets there.
	local function cue(key: string, due: boolean, id: string, pitch: number?, volume: number?)
		if due and not played[key] then
			played[key] = true
			Sound.play(id, { pitch = pitch, volume = volume, force = true })
		end
	end
	local function go(to: Phase)
		phase, phaseAt = to, os.clock()
	end

	root.Activated:Connect(function()
		local t = os.clock() - phaseAt
		if phase == "Win" and t > POWER_AT + POWER_TIME then
			go("Drop")
		elseif phase == "Drop" and t > lastLand + 0.4 then
			go("Choose")
		end
	end)
	equip.root.Activated:Connect(function()
		if phase == "Choose" and not locked then
			locked = true
			Sound.play("ui_click")
			send(chosen)
		end
	end)

	local function drawWin(t: number)
		local slam = ramp(t, 0.08, 0.16)
		put(winBand, 0, -196, 1500, 92 * out(ramp(t, 0, 0.14)))
		put(title, 0, -198, 560, 76)
		title.Visible = slam > 0
		titleZoom.Scale = 1 + 1.2 * (1 - out(slam)) + 0.03 * math.sin(t * 4)
		cue("slam", t >= 0.1, "prog_banner_slam")
		-- The whole team goes up together once more as the power climbs.
		local all = t - POWER_AT
		for slot, hero in team do
			local since = t - hero.at
			local risen = since >= 0
			hero.fill.Size = UDim2.fromScale(ramp(t, hero.at - XP_TIME, XP_TIME) ^ 2, 1)
			hero.fill.BackgroundColor3 = if risen then C.GoldLight else C.White
			hero.level.Text = if risen then `LV {hero.reached}` else `LV {math.max(1, hero.reached - 1)}`
			hero.level.TextColor3 = if risen then C.GoldLight else C.White
			hero.levelZoom.Scale = 1 + 1.1 * flashAt(t, hero.at, 0.35)
			-- One rising run of notes across the team.
			cue("level" .. slot, risen, "prog_level_up", 0.84 + slot * 0.12, 0.75)
			cue("pop" .. slot, risen, "reveal_star_pop", 0.8 + slot * 0.15, 0.8)

			-- Down into a crouch, then up stretched tall in their attack pose, and a squash on landing.
			local jump = if all >= -CROUCH then all else since
			local high = if all >= -CROUCH then 34 else 52
			local up = if jump >= 0 and jump < LEAP then math.sin(jump / LEAP * math.pi) else 0
			local down = math.max(if jump < 0 then ramp(jump, -CROUCH, CROUCH) else 0, flashAt(jump, LEAP, 0.2))
			local wide, tall = 1 + 0.16 * down - 0.1 * up, 1 - 0.18 * down + 0.14 * up
			local grown = 172 * (1 + 0.16 * flashAt(jump, 0, 0.4))
			local idle = hero.sheet.idle
			local frame = if jump >= 0 and jump < LEAP + 0.12
				then hero.sheet.attack
				else idle[(t * 2.6 + slot * 0.7) // 1 % #idle + 1]
			local lit = math.max(flashAt(t, hero.at, 0.55), flashAt(t, POWER_AT, 0.55))
			for _, each in { hero.actor, hero.glow } do
				each.pose(frame)
				each.stand(hero.x, 98 - high * up, grown)
				local size = each.label.Size
				each.label.Size = UDim2.fromOffset(size.X.Offset * wide, size.Y.Offset * tall)
			end
			hero.actor.label.Visible = true
			hero.glow.label.Visible = lit > 0.02
			hero.glow.label.ImageColor3 = if all >= 0 then C.GoldLight else C.EmeraldLight
			hero.glow.label.ImageTransparency = 1 - 0.85 * lit

			hero.pillar(if all >= 0 then all else since, hero.x, 100)
			hero.sparks(since, hero.x, 10)
			local wave = ramp(t, if all >= 0 then POWER_AT else hero.at, 0.5)
			hero.ring.Visible = wave > 0 and wave < 1
			hero.ring.ImageColor3 = if all >= 0 then C.GoldLight else C.EmeraldLight
			put(hero.ring, hero.x, 92, 80 + 280 * out(wave), 28 + 90 * out(wave))
			hero.ring.ImageTransparency = wave

			-- LEVEL UP! slams on too big, rocks and settles; the hero's own gain pops in under it.
			local show = ramp(since, 0, 0.13)
			hero.up.Visible = show > 0
			hero.upZoom.Scale = 1 + 1.3 * (1 - out(show)) + 0.18 * flashAt(t, POWER_AT, 0.3)
			hero.up.Rotation = if risen then 9 * math.sin(since * 26) * math.max(0, 1 - since / 0.45) else 0
			put(hero.up, hero.x, -120 + 3 * math.sin(t * 5 + slot), 208, 42)
			local popped = ramp(since, 0.16, 0.16)
			hero.gain.Visible = popped > 0
			hero.gainZoom.Scale = 0.4 + 0.6 * out(popped) + 0.4 * flashAt(since, 0.3, 0.2)
			put(hero.gain, hero.x, -86, 200, 27)
		end
		local climb = out(ramp(t, POWER_AT, POWER_TIME))
		local counting = all >= 0 and all < POWER_TIME
		winPower.Text = `TEAM POWER  {comma(before + (base - before) * climb)}`
		winPower.TextColor3 = if all >= 0 then C.GoldLight else C.White
		winPowerZoom.Scale = 1
			+ (if counting then 0.12 + 0.05 * math.sin(all * 50) else 0)
			+ 0.4 * flashAt(t, POWER_AT + POWER_TIME, 0.3)
		winGain.Visible = all >= POWER_TIME
		winGain.Text = `+{comma(base - before)}`
		winGainZoom.Scale = 1 + 1.4 * flashAt(t, POWER_AT + POWER_TIME, 0.28)
		winSparks(all, 0, 60)
		cue("power", all >= 0, "prog_power_up", 1, 0.9)
		cue("burst", all >= 0, "summon_burst_legendary", 1.1, 0.6)
		cue("total", all >= POWER_TIME, "reveal_star_pop", 1.5, 0.9)
	end

	local function setArt(art: ImageLabel, x: number, y: number, size: number, turn: number)
		art.Visible = true
		put(art, x, y, size, size)
		art.Rotation = turn
	end

	-- A ring of light going out from where a piece hits.
	local function hitRing(ring: ImageLabel, age: number, x: number, y: number, size: number, reach: number)
		local wave = ramp(age, 0, 0.5)
		ring.Visible = wave > 0 and wave < 1
		put(ring, x, y, size + reach * out(wave), size + reach * out(wave))
		ring.ImageTransparency = wave
	end

	-- How hard the pieces' hits still shake or flash: `when` says each one's moment.
	local function hits(t: number, length: number, when: (any) -> number): number
		local most = 0
		for _, item in items do
			most = math.max(most, flashAt(t, when(item), length))
		end
		return most
	end
	local function landing(item: any): number
		return item.land
	end
	local function wearingAt(item: any): number
		return item.fly + FLY
	end

	local function draw()
		local now = os.clock()
		local t = now - phaseAt
		if phase == "Win" and t >= WIN then
			go("Drop")
			t = 0
		elseif phase == "Drop" and t >= DROP then
			go("Choose")
			t = 0
		end
		local w, h = stage.fit()

		local jolt = 0
		if shake then
			if phase == "Win" then
				jolt = 7 * flashAt(t, 0.12, 0.3) + 12 * flashAt(t, POWER_AT, 0.45)
				for _, hero in team do
					jolt += 6 * flashAt(t, hero.at, 0.22)
				end
			elseif phase == "Drop" then
				jolt = 13 * hits(t, 0.4, landing)
			elseif phase == "Wear" then
				jolt = 11 * hits(t, 0.4, wearingAt)
			end
		end
		local jx, jy = math.sin(now * 91) * jolt, math.cos(now * 77) * jolt
		screen.Position = UDim2.new(0.5, jx, 0.5, jy)

		local wide = math.max(w, h * 16 / 9) * 1.12
		put(map, 0, -14, wide, wide * 9 / 16)
		put(shade, 0, 0, w + 60, h + 60)
		local choosing = phase == "Choose" or phase == "Wear"
		shade.BackgroundTransparency = if choosing then 0.28 else 0.55
		-- Purple light behind the big hero.
		halo.Visible = choosing
		halo.Rotation = now * 9
		put(halo, HERO_X, -10, 520, 520)

		win.Visible = not choosing
		if phase == "Win" then
			drawWin(t)
		else
			winBand.Visible, title.Visible = false, false
			for _, hero in team do
				hero.up.Visible = false
				hero.glow.label.Visible = false
				hero.ring.Visible = false
				hero.gain.Visible = false
				hero.pillar(-1, 0, 0)
				hero.sparks(-1, 0, 0)
			end
			winSparks(-1, 0, 0)
		end
		dim.Visible = phase == "Drop"
		put(dim, 0, 0, w + 60, h + 60)
		dim.BackgroundTransparency = 1 - 0.72 * ramp(t, 0, 0.15)

		-- The drop.
		local dropping = phase == "Drop"
		newGear.Visible = dropping and t >= LAND_AT + 0.1
		for index, item in items do
			local since = t - item.land
			local x = item.piece.dropX
			local landed = dropping and since >= 0
			item.halo.Visible = landed
			item.name.Visible = dropping and since >= 0.2
			item.ring.Visible = false
			item.sparks(if dropping then since else -1, x, -10)
			if dropping then
				local fall = ramp(t, item.land - LAND_AT, LAND_AT)
				local squash = flashAt(t, item.land, 0.22)
				setArt(item.art, x, -10 - (1 - fall * fall) * 460, 196 + 56 * squash, (1 - fall) * -40)
				local open = out(ramp(since, 0, 0.35))
				put(item.halo, x, -10, 420 * open, 420 * open)
				item.halo.Rotation = now * 50 * (if index == 1 then 1 else -1)
				item.halo.ImageTransparency = 0.15
				item.ring.ImageColor3 = C.PurpleLight
				hitRing(item.ring, since, x, -10, 160, 620)
				put(item.name, x, 134, 280, 30)
				item.nameZoom.Scale = 0.6 + 0.4 * out(ramp(since, 0.2, 0.15))
				cue("drop" .. index, since >= 0, "summon_burst_legendary", 0.9 + index * 0.12)
			end
		end
		if dropping then
			put(newGear, 0, -176, 520, 72)
			newGearZoom.Scale = 1 + 1.2 * (1 - out(ramp(t, LAND_AT + 0.1, 0.14)))
		end

		choose.Visible = choosing
		if choosing then
			local wear = phase == "Wear"
			-- Seconds since the latest piece went on, and since the first did.
			local first = if wear then t - FLY else -1
			local since = -1
			for _, item in items do
				if wear and t >= wearingAt(item) then
					since = t - wearingAt(item)
				end
			end
			local hit = since >= 0
			local idle = Sheets.heroes[chosen].idle
			local pose = if hit and since < 0.7
				then Sheets.heroes[chosen].attack
				else idle[(now * 2.6) // 1 % #idle + 1]
			local arrive = out(ramp(now, chosenAt, 0.18))
			local hop = if hit and since < 0.42 then math.sin(since / 0.42 * math.pi) * 24 else 0
			local x = HERO_X - 40 * (1 - arrive)
			big.label.Visible = true
			big.pose(pose)
			big.stand(x, HERO_FEET - hop, HERO_TALL)
			local lit = if wear then hits(t, 0.6, wearingAt) else 0
			bigGlow.label.Visible = lit > 0.02
			bigGlow.pose(pose)
			bigGlow.stand(x, HERO_FEET - hop, HERO_TALL)
			bigGlow.label.ImageColor3 = C.PurpleLight
			bigGlow.label.ImageTransparency = 1 - 0.85 * lit
			put(floor, HERO_X, HERO_FEET - 4, 270 + 8 * math.sin(now * 3), 72)
			floor.ImageTransparency = 0.5
			put(bigShadow, HERO_X, HERO_FEET - 3, 170, 24)

			-- The empty slots call for their pieces, and take their color once they hold them.
			local beat = 0.5 + 0.5 * math.sin(now * 6)
			for index, item in items do
				local piece = item.piece
				local slot = slots[piece.slot]
				local age = if wear then t - wearingAt(item) else -1
				local on = age >= 0
				slot.edge.Color = if on then tint else C.Gold:Lerp(C.White, beat)
				slot.edge.Thickness = if on then 5 else 3 + 3 * beat
				slot.plus.Visible = not on
				slot.frame.BackgroundColor3 = if on
					then tint:Lerp(C.Ink, 0.6)
					else C.Gold:Lerp(C.Ink, 0.8 - 0.15 * beat)
				local bump = if on then flashAt(age, 0, 0.25) else 0
				put(slot.frame, SLOT_X, piece.slotY, 88 + 22 * bump, 88 + 22 * bump)
				item.sparks(age, SLOT_X, piece.slotY)
				item.ring.ImageColor3 = C.White
				hitRing(item.ring, age, SLOT_X, piece.slotY, 90, 420)

				-- The card's own picture of the piece, on the stage.
				local homeX, homeY = CARD_X + CARD_ICON_X, CARD_Y + piece.cardY
				if wear then
					local fly = ramp(t, item.fly, FLY)
					local eased = fly * fly
					local arc = math.sin(fly * math.pi)
					setArt(
						item.art,
						homeX + (SLOT_X - homeX) * eased,
						homeY + (piece.slotY - 7 - homeY) * eased - arc * 60,
						CARD_ICON - 6 + 50 * arc + 26 * bump,
						-18 * arc
					)
					cue("fly" .. index, t >= item.fly, "ui_drag_lift")
					cue("equip" .. index, on, "prog_equip", 0.92 + index * 0.08)
				else
					-- From where it landed onto the card.
					local from = if played["drop" .. index] then 1 - out(ramp(t, 0, 0.3)) else 0
					setArt(
						item.art,
						homeX + (piece.dropX - homeX) * from,
						homeY + (-10 - homeY) * from + 2 * math.sin(now * 3 + index),
						CARD_ICON - 6 + (196 - CARD_ICON) * from,
						0
					)
				end
			end
			cue("rise", first >= 0.12, "prog_power_up")

			-- The numbers climb from the old to the new as the gear goes on.
			if wear then
				local climb = out(ramp(first, 0.12, COUNT_TIME))
				showNumbers(chosen, climb)
				local thump = 1 + 0.35 * flashAt(first, 0.12 + COUNT_TIME, 0.3)
				for _, each in rows do
					each.row.zoom.Scale = thump
				end
				local more = gains[chosen].team - base
				teamLine.Text = `TEAM POWER  {comma(base + more * climb)}  (+{comma(more * climb)})`
			end
			header.Text = if wear then "POWER UP!" elseif locked then "EQUIPPING..." else header.Text
			teamLine.Visible = hit
			for _, pick in picks do
				pick.button.Visible = not hit
			end
			equip.root.Visible = phase == "Choose"
			equipZoom.Scale = 1 + 0.035 * math.sin(now * 5)
			local stamped = first - FLY_EVERY
			stamp.Visible = stamped >= 0
			stampZoom.Scale = 1 + 1.1 * (1 - out(ramp(stamped, 0, 0.14)))
		end

		local burst = 0
		if flashes then
			burst = if phase == "Drop"
				then 0.5 * hits(t, 0.3, landing)
				elseif phase == "Wear" then 0.35 * hits(t, 0.3, wearingAt)
				elseif phase == "Win" then math.max(0.4 * flashAt(t, 0.1, 0.2), 0.45 * flashAt(t, POWER_AT, 0.3))
				else 0
		end
		-- In from the fight and out to Infinite through black.
		local black = if phase == "Win"
			then 1 - ramp(t, 0, 0.12)
			elseif phase == "Wear" then ramp(t, WEAR - FADE, FADE)
			else 0
		put(bang, 0, 0, w + 80, h + 80)
		bang.BackgroundColor3 = if black > 0 then Color3.new() else C.White
		bang.BackgroundTransparency = 1 - math.max(burst, black)
	end

	task.spawn(function()
		while gui.Parent and root.Parent do
			draw()
			if phase == "Wear" and os.clock() - phaseAt >= WEAR then
				break
			end
			RunService.PreRender:Wait()
		end
		if gui.Parent and root.Parent then
			onDone()
		end
	end)

	return {
		worn = function()
			if not wearing then
				wearing = true
				locked = true
				go("Wear")
			end
		end,
		refused = function()
			if not wearing then
				locked = false
				header.Text = "CHECK YOUR BAG AND TRY AGAIN"
				if phase ~= "Choose" then
					go("Choose")
				end
			end
		end,
	}
end

-- The next goal, slammed over the first Infinite wave for `seconds`; the fight goes on under it.
function GearScene.goal(gui: ScreenGui, seconds: number, onDone: () -> ())
	local screen = plain(gui, "Goal", C.Ink, 5)
	screen.BackgroundTransparency = 1
	screen.Position = UDim2.fromScale(0.5, 0.5)
	local fit = Instance.new("UIScale")
	fit.Parent = screen
	local strip = band(screen, "Band", C.Cobalt, 1)
	local line, zoom = words(screen, "Goal", `BEAT WAVE {Config.WAVE}!`, C.White, 5, 4)
	Theme.gradient(line, C.White, C.GoldLight)
	line.Rotation = -3
	local prize = words(screen, "Prize", `{Theme.withCommas(Config.REWARD_GEMS)} GEMS`, C.CyanLight, 3, 4)
	prize.Rotation = -3
	local gem = picture(screen, "Gem", Icons.Gem, 4)
	gem.ScaleType = Enum.ScaleType.Fit
	gem.ResampleMode = Enum.ResamplerMode.Pixelated
	gem.Visible = true
	local start = os.clock()
	Sound.play("prog_banner_slam")
	task.spawn(function()
		while gui.Parent and screen.Parent do
			local t = os.clock() - start
			if t >= seconds then
				break
			end
			local size = gui.AbsoluteSize
			local scale = math.max(0.01, math.min(size.X / 960, size.Y / 540))
			fit.Scale = scale
			screen.Size = UDim2.fromOffset(size.X / scale, size.Y / scale)
			local open = out(ramp(t, 0, 0.16)) * (1 - ramp(t, seconds - 0.2, 0.2))
			put(strip, 0, -76, size.X / scale + 160, 128 * open)
			local shown = open > 0.6
			line.Visible, prize.Visible, gem.Visible = shown, shown, shown
			put(line, 0, -98, 520, 62)
			zoom.Scale = 1 + 0.9 * (1 - out(ramp(t, 0.1, 0.16)))
			put(prize, 20, -46, 250, 30)
			put(gem, -128, -39, 38, 38)
			RunService.PreRender:Wait()
		end
		if gui.Parent and screen.Parent then
			onDone()
		end
	end)
end

return GearScene
