--!strict
-- The same duel plays for both viewers, with their own team on the left.
-- The underlying Infinite view stays mounted and frozen the entire time.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local F = RS.Features
local Config = require(F.Battle.DuelConfig)
local BattleConfig = require(F.Battle.BattleConfig)
local StatusEffects = require(F.Battle.StatusEffects)
local Stats = require(F.Heroes.HeroStats)
local Heroes = require(F.Heroes.HeroDefinitions)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local Sheets = require(F.Sprites.SpriteSheets)
local Skins = require(F.Skins.Skins)
local Art = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local Client = script.Parent.Parent
local ClientSettings = require(Client.More.ClientSettings)
local Sound = require(Client.Audio.SoundPlayer)
local ResultKit = require(Client.UI.ResultKit)
local Theme = require(Client.UI.SuperheroTheme)
local Kit = require(Client.UI.MenuKit)
local Battle = Client.Battle
local AssetLoader = require(Client.UI.AssetLoader)
local BattleArt = require(Battle.BattleArt)
local Fighter = require(Battle.FighterView)
local FighterScene = require(Battle.FighterScene)
local CardMeters = require(Battle.CardMeters)
local CutIn = require(Battle.CutIn)
local Fx = require(Battle.Effects)
local SceneClock = require(Battle.SceneClock)
local MirrorLayer = require(Battle.MirrorLayer)
local UltimateCatalog = require(Battle.UltimateCatalog)
local HeroLeap = require(Battle.HeroLeap)
local GroundSmash = require(Battle.GroundSmash)
local BoulderCrash = require(Battle.BoulderCrash)
local ShieldCharge = require(Battle.ShieldCharge)
local TendrilEruption = require(Battle.TendrilEruption)
local FeralLunge = require(Battle.FeralLunge)
local QuantumQuake = require(Battle.QuantumQuake)
local TitaniumHaymaker = require(Battle.TitaniumHaymaker)

local SCENES = UltimateCatalog.SCENES
local ULTIMATE_WORDS = UltimateCatalog.WORDS
local DetonatorPunch = UltimateCatalog.DetonatorPunch
local LimboStep = UltimateCatalog.LimboStep
local AcidMire = UltimateCatalog.AcidMire
local TankGround = UltimateCatalog.TankGround
local Bounty = UltimateCatalog.Bounty
local ObsidianEruption = UltimateCatalog.ObsidianEruption
local FrozenMoment = UltimateCatalog.FrozenMoment
local FighterEffects = UltimateCatalog.FighterEffects
local WinterProtocol = UltimateCatalog.WinterProtocol
local RainCheck = UltimateCatalog.RainCheck
local SnowedIn = UltimateCatalog.SnowedIn
local Wingmen = UltimateCatalog.Wingmen
local DailyDose = UltimateCatalog.LASTING.Dose

local Remote = RS.Remotes:WaitForChild("Challenge") :: RemoteEvent
local at = UDim2.fromScale
local C, P = Theme.COLORS, Theme.PALETTES
local mint = Color3.fromRGB(102, 255, 170)
local coral = Color3.fromRGB(255, 98, 118)
local CENTER = Vector2.new(0.5, 0.5)
local BOTTOM = Vector2.new(0.5, 1)

-- Ultimate playback timings at 1x (as BattleView's): SceneClock plays them at the fight's speed.
local ULTIMATE_EFFECT_SCALE = 2.5
local ULTIMATE_IMPACT_TIME = 0.55
local ULTIMATE_POSE_TIME = 0.6
local ERUPTION_POSE_TIME = 1.2
local CUT_IN_POSE_EXTRA = 0.3
local CHARGE_OVERLAP = 0.7
local HAYMAKER_GAP = 0.5
local LUNGE_GAP = 0.92
local BEAM_TIME = 0.22
local SCENE_TIMEOUT = 3
local RADIANT_DOME_TRANSPARENCY = 0.47
local ARROW_SCALE = 1.5
local ARROW_FALL_TIME = 0.3
local ARROW_SPREAD_TIME = 0.5
local SHAKE_TIME = 0.6
local SHAKE_SIZE = 0.024
local SHAKE_STEPS = 14
local ZOOM = 1.12
local ZOOM_IN_TIME = 0.07
local ZOOM_HOLD_TIME = 0.25
local ZOOM_OUT_TIME = 0.45
local WHITE_FLASH_TIME = 0.12
local COLOR_FLASH_DELAY = 0.08
local COLOR_FLASH_TIME = 0.4
local DIM_DARKNESS = 0.55
local DIM_HOLD_TIME = 0.45
local DIM_FADE_TIME = 0.4
local SECOND_RING_DELAY = 0.08
local STATUS_WAIT_LIMIT = 4
-- A normal attack at 1x: its pose, its shot's flight, its hit, and how long that stops the target (seconds).
local ATTACK_POSE_TIME = 0.25
local SHOT_TIME = 0.12
local SHOT_HIT_TIME = 0.18
local STRIKE_TIME = 0.21
local HIT_STOP_TIME = 0.045
local CRIT_STOP_TIME = 0.075
local MIN_HIT_STOP = 0.03

-- The words over a hit whose origin counters the target's, or the other way round (as in BattleView; only
-- the arena has origins on).
local STRONG_COLOR = Color3.fromRGB(255, 96, 64)
local WEAK_COLOR = Color3.fromRGB(150, 160, 190)
local MATCHUP_WORD_LIFT = 0.045

-- How the plates behind the two teams look: their colors from top to bottom and their 9-slice frame.
export type PlateStyle = { top: Color3, bottom: Color3, slice: string }

-- What an arena fight's stage has of its own (Client/Arena/ArenaFight). Without one it's a challenge.
export type Look = {
	-- The other side's name, the words of the opening banner, and how long the fight lasts at most.
	rival: string,
	banner: string,
	bannerLine: string,
	seconds: number,
	-- The map (SpriteSheets.backgrounds), and the plates of the two teams and the clock.
	map: string,
	plates: PlateStyle,
	-- AUTO under the clock: whether it's on, and its button.
	auto: boolean,
	onAuto: (on: boolean) -> (),
	-- SPEED above it: how many times as fast the fight goes (BattleConfig.SPEEDS), and a tap for the next one. The server
	-- answers with setSpeed.
	speed: number,
	onSpeed: () -> (),
	-- A tap on one of your heroes' cards, once its ultimate is charged and AUTO is off.
	onUltimate: (fighterId: number) -> (),
}

type FighterView = Fighter.FighterView
type EffectArt = Fighter.EffectArt
type LeapKind =
	"RageSmash"
	| "BoulderCrash"
	| "ShieldCharge"
	| "TendrilEruption"
	| "FeralLunge"
	| "QuantumQuake"
	| "TitaniumHaymaker"
	| "Scene"

type Leap = {
	hero: FighterView,
	kind: LeapKind,
	sceneKind: string?,
	hand: string?,
	mirror: FighterView?,
	targets: { FighterView },
	hits: { () -> () },
	hitTargets: { FighterView },
	hitSuits: { [number]: string },
	hitPasses: { [number]: number },
	hitDamage: { [number]: number }?,
	hitFrom: { [number]: number }?,
	returnHeals: { [number]: FighterScene.ReturnHeal }?,
	marked: { [number]: boolean }?,
	heals: { () -> () },
	revivals: { [number]: number }?,
}

type TeamVisuals = {
	teamShield: boolean,
	shieldArt: EffectArt?,
	shieldTransparency: number?,
	shieldBrace: boolean,
	shieldHidden: boolean,
	braceGlint: EffectArt?,
	teamBoost: boolean,
	boostArt: EffectArt?,
	boostMeter: EffectArt?,
	boostGlint: EffectArt?,
	teamDodge: boolean,
	winkArt: EffectArt?,
	teamHaste: boolean,
	receiverArt: { EffectArt }?,
	shellArt: EffectArt?,
	shardArt: { EffectArt }?,
}

local Duel = {}

local function newTeamVisuals(): TeamVisuals
	return {
		teamShield = false,
		shieldArt = nil,
		shieldTransparency = nil,
		shieldBrace = false,
		shieldHidden = false,
		braceGlint = nil,
		teamBoost = false,
		boostArt = nil,
		boostMeter = nil,
		boostGlint = nil,
		teamDodge = false,
		winkArt = nil,
		teamHaste = false,
		receiverArt = nil,
		shellArt = nil,
		shardArt = nil,
	}
end

local function text(
	parent: Instance,
	name: string,
	value: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number
)
	return Theme.text(name, value, color, at(x, y), at(w, h), parent, { zIndex = 9, strokeThickness = 2 })
end

local function button(
	parent: Instance,
	name: string,
	value: string,
	palette: Theme.ButtonPalette,
	x: number,
	y: number,
	w: number,
	h: number,
	fn: () -> ()
)
	local b = Theme.arcadeButton({
		name = name,
		text = value,
		palette = palette,
		position = at(x, y),
		size = at(w, h),
		parent = parent,
		zIndex = 12,
	})
	b.root.Activated:Connect(fn)
	return b
end

local function plate(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	gold: boolean,
	style: PlateStyle?
)
	local frame = Kit.frame(name, C.White, at(x, y), at(w, h), parent)
	frame.ZIndex = 7
	local slice = if gold then Icons.Slices.Raid.Gold else Icons.Slices.Raid.Steel
	if style then
		slice = style.slice
	end
	Theme.gradient(frame, if style then style.top else C.PlateTop, if style then style.bottom else C.PlateBottom, 90)
	Theme.cardBevel(frame, slice, 7, 0.42)
	return frame
end

local function meter(parent: Frame, color: Color3, y: number, height: number)
	return Theme.meter({
		name = "Health",
		position = at(0.04, y),
		size = at(0.92, height),
		parent = parent,
		fillLight = color,
		fillMain = color:Lerp(C.Ink, 0.36),
		zIndex = 8,
	})
end

local function portrait(parent: Frame, hero: any, x: number, y: number, w: number, h: number)
	local card = Kit.frame("Hero", C.White, at(x, y), at(w, h), parent)
	card.ZIndex = 8
	Theme.gradient(card, C.PlateTop, C.Ink, 90)
	local rim = Theme.cardBevel(card, Icons.Slices.Raid.Steel, 9, 0.32)
	Theme.rarityTrim(rim, Heroes[hero.defId].look)
	local image = Kit.portrait("Portrait", at(0.065, 0.055), at(0.87, 0.86), card, false)
	local art = Art.of(hero.defId, hero.ascended, hero.skin)
	image.Image = if art then art.icon.image else ""
	image.ZIndex = 8
	return card, image
end

-- Two rows leave room for both full values even on a four-hero team.
-- The front slot stays closest to the middle for each side.
local function duelCard(hud: Frame, hero: any, mine: boolean)
	local col = (hero.slot - 1) % 2
	local row = math.floor((hero.slot - 1) / 2)
	local x = if mine then 0.216 - col * 0.204 else 0.586 + col * 0.204
	local card, image = portrait(hud, hero, x, 0.819 + row * 0.088, 0.198, 0.083)
	card.Name = "Hero" .. hero.id
	image.Position = at(0.018, 0.064)
	image.Size = at(0.21, 0.872)
	local function bar(name: string, y: number, energy: boolean)
		local made = Theme.meter({
			name = name,
			parent = card,
			position = at(0.245, y),
			size = at(0.729, 0.375),
			fillLight = if energy then C.CyanLight else C.EmeraldLight,
			fillMain = if energy then C.Cyan else C.Emerald,
			text = "",
			zIndex = 10,
		})
		CardMeters.finish(made, energy)
		if made.label then
			made.label.Position = at(0.025, 0.075)
			made.label.Size = at(0.95, 0.8)
		end
		return made
	end
	local hp = bar("Hp", 0.09, false)
	local ult = bar("Energy", 0.535, true)
	CardMeters.health(hp, hero.hp, hero.maxHp)
	CardMeters.ultimate(ult, hero.energy, "Duel", true)
	return { hp = hp, ult = ult, image = image, mine = mine, card = card }
end

local function group(parent: Frame, name: string, level: number)
	local layer = Kit.frame(name, C.Ink, at(0, 0), at(1, 1), parent)
	layer.BackgroundTransparency = 1
	layer.ZIndex = level
	return layer
end

local function clock(seconds: number)
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function ultimateOf(view: FighterView)
	return Stats.ultimateOf(view.info.defId, view.info.ascended)
end

local function arena(root: Frame, data: any, forfeit: () -> (), viewportScale: Vector2, look: Look?)
	local world = group(root, "World", 1)
	local bg = Kit.portrait("Infinite", at(0.5, 0.5), at(viewportScale.X, viewportScale.Y), world, false)
	bg.AnchorPoint = CENTER
	bg.Image = Sheets.backgrounds[if look then look.map else "Infinite"].image
	bg.ScaleType = Enum.ScaleType.Stretch
	bg.ZIndex = 1

	local ground = group(world, "Ground", 2)
	local fighters = group(world, "Fighters", 3)
	local effects = group(world, "Effects", 4)
	local words = group(root, "Words", 5)
	local hud = group(root, "Score", 6)
	local cutInLayer = group(root, "CutIn", 10)

	local mirrorGround = MirrorLayer.create(ground, "MirrorGround")
	local mirrorEffects = MirrorLayer.create(effects, "MirrorEffects")

	local worldScale = Instance.new("UIScale")
	worldScale.Parent = world
	local worldFocus = Vector2.zero
	local shakeOffset = Vector2.zero
	local function placeWorld()
		world.AnchorPoint = worldFocus
		world.Position = UDim2.fromScale(worldFocus.X + shakeOffset.X, worldFocus.Y + shakeOffset.Y)
	end

	local shakeCount = 0
	local function shake(strength: number?)
		if not ClientSettings.on("screenShake") then
			return
		end
		shakeCount += 1
		local mine = shakeCount
		SceneClock.spawn(function()
			for step = 1, SHAKE_STEPS do
				if mine ~= shakeCount or not world.Parent then
					return
				end
				local size = SHAKE_SIZE * (strength or 1) * (1 - (step - 1) / SHAKE_STEPS)
				shakeOffset = Vector2.new((math.random() * 2 - 1) * size, (math.random() * 2 - 1) * size)
				placeWorld()
				SceneClock.wait(SHAKE_TIME / SHAKE_STEPS)
			end
			shakeOffset = Vector2.zero
			if world.Parent then
				placeWorld()
			end
		end)
	end

	local zoomCount = 0
	local function zoomPunch(focus: UDim2)
		zoomCount += 1
		local mine = zoomCount
		if worldScale.Scale == 1 then
			worldFocus = Vector2.new(focus.X.Scale, focus.Y.Scale)
			placeWorld()
		end
		TweenService:Create(worldScale, SceneClock.tweenInfo(ZOOM_IN_TIME, Enum.EasingStyle.Quad), { Scale = ZOOM })
			:Play()
		SceneClock.delay(ZOOM_IN_TIME + ZOOM_HOLD_TIME, function()
			if mine ~= zoomCount or not world.Parent then
				return
			end
			local info = SceneClock.tweenInfo(ZOOM_OUT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			TweenService:Create(worldScale, info, { Scale = 1 }):Play()
		end)
	end

	local views: { [number]: FighterView } = {}
	local cards: { [number]: any } = {}
	local teams = {}
	local teamState: { [boolean]: TeamVisuals } = {
		[true] = newTeamVisuals(),
		[false] = newTeamVisuals(),
	}
	local latestHp: { [number]: number } = {}
	local latestEnergy: { [number]: number } = {}
	local bubbleLeft: { [number]: number } = {}
	local popsOnHit: { [number]: boolean } = {}
	local stunned: { [number]: boolean } = {}
	local stunsOnLanding: { [number]: boolean } = {}
	local statusNow: { [number]: { [StatusEffects.Effect]: boolean } } = {}
	local statusOnHit: { [number]: { [StatusEffects.Effect]: boolean } } = {}
	local resistOnHit: { [number]: boolean } = {}
	local stunArt: Fighter.StunArt? = nil
	local pendingLeap: Leap? = nil
	-- Who a planted shield just kept safe (PlantBlock): the Miss right after it is that blocked hit.
	local shielded: number? = nil
	-- Hits of this step whose art is on its way, by target (UltimateCatalog.LANDS), and attacks that
	-- something caught, by attacker (the FighterProc's cue: ArmorHit, WrongDoor, WallBlock or CrystalHit).
	-- (`hold`: the art itself says when, UltimateCatalog.holdFor.)
	local artLands: { [number]: { source: number?, delay: number, hold: ((land: () -> ()) -> ())? } } = {}
	local caught: { [number]: string } = {}
	-- How long a finale's hits of this step wait for its art, by hero (UltimateCatalog.FINALES).
	local finales: { [number]: number } = {}
	local latestScene: { [FighterView]: {} } = {}

	local plates = if look then look.plates else nil
	for i = 1, 2 do
		local mine = i == 1
		local color = if mine then mint else coral
		local top = plate(hud, "Team", if mine then 0.045 else 0.559, 0.052, 0.396, 0.118, false, plates)
		local name = if mine then "YOU" elseif look then look.rival else "@" .. data.name
		text(top, "Name", name, C.White, 0.035, 0.092, 0.60, 0.34)
		local count = text(top, "Survivors", "", color, 0.66, 0.12, 0.30, 0.27)
		local fill = meter(top, color, 0.525, 0.34)
		local hp = text(top, "Health", "", C.White, 0.06, 0.55, 0.88, 0.26)
		local function update(stats)
			count.Text = `{stats.alive}/{stats.count} ALIVE`
			hp.Text = Kit.withCommas(math.floor(stats.hp)) .. " / " .. Kit.withCommas(math.floor(stats.total))
			fill.setValue(stats.hp / stats.total, 0.12)
		end
		teams[i] = update
	end
	local middle = plate(hud, "Versus", 0.449, 0.04, 0.102, 0.142, true, plates)
	text(middle, "VS", "VS", C.GoldLight, 0.08, 0.08, 0.84, 0.42)
	local time = text(
		middle,
		"Clock",
		clock(if look then look.seconds else Config.RoundSeconds),
		C.White,
		0.08,
		0.57,
		0.84,
		0.27
	)
	local ask = button(hud, "Concede", "FORFEIT", P.Leave, 0.434, 0.901, 0.132, 0.066, forfeit)
	-- AUTO: your charged ultimates go off by themselves, or wait for a tap on the hero's card.
	local auto = look == nil or look.auto
	-- A challenge between two players always goes at 1x.
	local speed = if look then look.speed else 1
	local paintSpeed: (() -> ())? = nil
	-- Heroes tapped whose ultimate is on its way, and when (os.clock). A tap after a second asks again.
	local asked: { [number]: number } = {}
	if look then
		local toggle: Theme.ArcadeButton
		local function paint()
			toggle.setText(if auto then "AUTO: ON" else "AUTO: OFF")
			toggle.setPalette(if auto then P.AutoOn else P.AutoOff)
		end
		toggle = button(hud, "Auto", "", P.AutoOn, 0.434, 0.826, 0.132, 0.066, function()
			auto = not auto
			table.clear(asked)
			Sound.play("ui_click")
			paint()
			look.onAuto(auto)
		end)
		paint()
		local faster = button(hud, "Speed", "", P.SpeedNormal, 0.434, 0.751, 0.132, 0.066, function()
			Sound.playSpeed(if speed >= 3 then 1 else speed + 1)
			look.onSpeed()
		end)
		local function show()
			faster.setText(`SPEED: {speed}X`)
			faster.setPalette(if speed >= 3 then P.SpeedMax elseif speed == 2 then P.SpeedFast else P.SpeedNormal)
		end
		show()
		paintSpeed = show
	else
		text(hud, "Mode", "AUTO DUEL", C.GoldLight, 0.424, 0.847, 0.152, 0.036)
	end
	local initial = { { hp = 0, total = 0, count = 0 }, { hp = 0, total = 0, count = 0 } }
	for i, hero in data.roster do
		local mine = (i <= data.split) == data.first
		local team = initial[if mine then 1 else 2]
		team.count += 1
		team.hp += hero.hp
		team.total += hero.maxHp
		if not mine then
			hero.x = BattleConfig.ARENA_WIDTH - hero.x
		end
		local view = Fighter.create(hero, fighters, false, not mine)
		views[hero.id] = view
		local made = duelCard(hud, hero, mine)
		cards[hero.id] = made
		if look then
			-- Its origin, which is what the fight turns on.
			local origin = Heroes[hero.defId].origin
			local badge = Theme.icon("Origin", Icons.Origins[origin], at(0.012, 0.02), at(0.4, 0.4), made.card, false)
			badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
			badge.ZIndex = 11
			if mine then
				local tap = Kit.blankButton("Tap", C.Ink, at(0, 0), at(1, 1), made.card)
				tap.BackgroundTransparency = 1
				tap.ZIndex = 13
				tap.Activated:Connect(function()
					local waited = os.clock() - (asked[hero.id] or -math.huge)
					if auto or waited < 1 or latestEnergy[hero.id] < BattleConfig.ENERGY_MAX then
						return
					end
					asked[hero.id] = os.clock()
					Sound.play("ui_click")
					CardMeters.ultimate(made.ult, latestEnergy[hero.id], "Requested", true)
					look.onUltimate(hero.id)
				end)
			end
		end
		latestHp[hero.id] = hero.hp
		latestEnergy[hero.id] = hero.energy
		statusNow[hero.id] = {}
	end
	for i, s in initial do
		teams[i]({ alive = s.count, count = s.count, hp = s.hp, total = s.total })
	end
	if look then
		Fx.banner(effects, look.banner, C.GoldLight, look.bannerLine, 0.34)
	else
		Fx.banner(effects, "DUEL", C.GoldLight, "YOU  VS  @" .. data.name, 0.34)
	end

	local function position(id: number, x: number): number
		return if cards[id].mine then x else BattleConfig.ARENA_WIDTH - x
	end

	local function isMine(view: FighterView): boolean
		local card = cards[view.info.id]
		return card ~= nil and card.mine == true
	end

	local function sideCenter(mine: boolean): UDim2
		local x, y, count = 0, 0, 0
		for id, view in views do
			if cards[id].mine == mine and view.alive then
				local center = Fighter.center(view)
				x += center.X.Scale
				y += center.Y.Scale
				count += 1
			end
		end
		if count == 0 then
			return UDim2.fromScale(if mine then 0.28 else 0.72, 0.55)
		end
		return UDim2.fromScale(x / count, y / count)
	end

	local function spotOf(
		view: FighterView,
		mirrored: boolean?,
		omitRoot: boolean?,
		omitBody: boolean?
	): FighterScene.Spot
		local center = Fighter.center(view)
		local feet = Fighter.feet(view)
		if mirrored then
			center = MirrorLayer.reflectPos(center)
			feet = MirrorLayer.reflectPos(feet)
		end
		return {
			center = center,
			feet = feet,
			root = if omitRoot then nil else view.root,
			boss = view.boss,
			body = if omitBody or view.held then nil else view.body,
			overhead = if omitBody or view.held then nil else view.overhead,
			flipped = mirrored,
			width = view.root.Size.X.Scale,
			height = view.height,
			role = if Heroes[view.info.defId] then Heroes[view.info.defId].role else nil,
		}
	end

	local function ultimateImpact(hero: FighterView, focus: UDim2)
		if not effects.Parent or views[hero.info.id] ~= hero then
			return
		end
		local kind = ultimateOf(hero).kind
		local color = hero.color
		zoomPunch(focus)
		shake()
		if kind ~= "LightsOut" then
			Fx.flash(effects, Color3.new(1, 1, 1), WHITE_FLASH_TIME, 0)
			SceneClock.delay(COLOR_FLASH_DELAY, function()
				if effects.Parent then
					Fx.flash(effects, color, COLOR_FLASH_TIME, 0.25)
				end
			end)
			Fx.dim(effects, DIM_DARKNESS, DIM_HOLD_TIME, DIM_FADE_TIME)
		end
		Fx.shockwave(effects, focus, Color3.new(1, 1, 1), 0)
		Fx.shockwave(effects, focus, color, SECOND_RING_DELAY)
		local word = ULTIMATE_WORDS[kind] or "POW!"
		Fx.impactWord(words, word, color, focus)
		Sound.playUltimateImpact(kind)
	end

	local function finishDeath(view: FighterView)
		local id = view.info.id
		if views[id] ~= view then
			return
		end
		Sound.play("combat_death")
		Fighter.die(view)
		local card = cards[id]
		if card then
			card.image.ImageColor3 = Color3.fromRGB(70, 70, 80)
			CardMeters.health(card.hp, 0, view.info.maxHp)
			CardMeters.ultimate(card.ult, 0, "Duel", true)
		end
	end

	local function incoming(target: FighterView, landHit: () -> ()): () -> ()
		target.incoming += 1
		return function()
			target.incoming -= 1
			if views[target.info.id] ~= target then
				return
			end
			landHit()
			if target.dying and target.incoming == 0 then
				finishDeath(target)
			end
		end
	end

	local function showStatus(view: FighterView, effect: StatusEffects.Effect)
		Fighter.setStatus(view, effect, true)
		if effect == "Shield" then
			Fighter.setShield(view, true, nil)
		end
	end

	local function showResist(view: FighterView)
		Sound.play("status_resist")
		Fx.number(effects, Fighter.center(view), "RESIST", C.GoldLight, false)
	end

	local function flushStatuses(view: FighterView)
		local id = view.info.id
		if views[id] ~= view then
			return
		end
		local waiting = statusOnHit[id]
		if waiting then
			statusOnHit[id] = nil
			local now = statusNow[id]
			for effect in waiting do
				if now and now[effect] then
					showStatus(view, effect)
				end
			end
		end
		if resistOnHit[id] then
			resistOnHit[id] = nil
			showResist(view)
		end
	end

	local function applyTeamShield(mine: boolean, active: boolean)
		local ts = teamState[mine]
		ts.teamShield = active
		for id, view in views do
			if cards[id].mine == mine then
				Fighter.setShield(
					view,
					active and not ts.shieldHidden,
					ts.shieldArt,
					ts.shieldTransparency,
					ts.shieldBrace
				)
			end
		end
	end

	local function applyTeamBoost(mine: boolean, active: boolean)
		local ts = teamState[mine]
		ts.teamBoost = active
		for id, view in views do
			if cards[id].mine == mine then
				Fighter.setBoost(view, active, ts.boostArt, ts.boostMeter)
			end
		end
	end

	local function applyTeamDodge(mine: boolean, active: boolean)
		local ts = teamState[mine]
		ts.teamDodge = active
		for id, view in views do
			if cards[id].mine == mine then
				Fighter.setDecoy(view, active)
			end
		end
	end

	local function applyTeamHaste(mine: boolean, active: boolean)
		local ts = teamState[mine]
		ts.teamHaste = active
		for id, view in views do
			if cards[id].mine == mine then
				Fighter.setReceiver(view, active, ts.receiverArt)
			end
		end
	end

	local function onHeal(id: number, hp: number, revived: boolean, x: number, restoreTime: number?)
		local view = views[id]
		if not view then
			return
		end
		local card = cards[id]
		local before = if revived then 0 else view.info.hp
		if revived then
			Sound.play("combat_revive")
			Fighter.revive(view, position(id, x), hp, restoreTime)
			Fighter.setEnergy(view, latestEnergy[id] or view.info.energy)
			for _, rosterHero in data.roster do
				if rosterHero.id == id then
					rosterHero.fallen = nil
					break
				end
			end
			card.image.ImageColor3 = C.White
			CardMeters.ultimate(card.ult, latestEnergy[id] or view.info.energy, "Duel", true)
			local ts = teamState[card.mine]
			Fighter.setShield(
				view,
				ts.teamShield and not ts.shieldHidden,
				ts.shieldArt,
				ts.shieldTransparency,
				ts.shieldBrace
			)
			Fighter.setBoost(view, ts.teamBoost, ts.boostArt, ts.boostMeter)
			Fighter.setDecoy(view, ts.teamDodge)
			Fighter.setReceiver(view, ts.teamHaste, ts.receiverArt)
		else
			Fighter.heal(view, hp, restoreTime)
		end
		CardMeters.health(card.hp, hp, view.info.maxHp, restoreTime or 0.10)
		if hp > before then
			if not revived then
				Sound.play("combat_heal")
			end
			Fx.number(effects, Fighter.center(view), `+{Kit.withCommas(hp - before)}`, mint, false)
		end
	end

	local function mirrorPulse(hero: FighterView, spots: { FighterScene.Spot }, mirrored: boolean)
		local layer = if mirrored then mirrorEffects.virtual else effects
		local h = FighterScene.holder(layer, "MirrorEcho", 0.6)
		local p = Fighter.ultimatePieces(hero)
		for _, spot in spots do
			FighterScene.pop(h, "Cross", p.cross, spot.center, 0, { time = 0.36 })
		end
	end

	local function fire(
		target: FighterView,
		from: UDim2,
		to: UDim2,
		duration: number,
		effect: EffectArt?,
		color: Color3,
		delay: number,
		landHit: () -> ()
	)
		local onArrive = incoming(target, landHit)
		SceneClock.delay(delay, function()
			if not effects.Parent or views[target.info.id] ~= target then
				return
			end
			if effect then
				Fx.imageProjectile(effects, effect.image, effect.size, from, to, duration, onArrive)
			else
				Fx.projectile(effects, from, to, color, duration, onArrive)
			end
		end)
	end

	local function ultimateHit(attacker: FighterView, target: FighterView, landHit: () -> ())
		local kind = ultimateOf(attacker).kind
		local big = Fighter.effect(attacker, ULTIMATE_EFFECT_SCALE)
		local heroMine = isMine(attacker)
		if kind == "Unibeam" then
			fire(target, Fighter.front(attacker), Fighter.center(target), BEAM_TIME, big, attacker.color, 0, function()
				landHit()
				ultimateImpact(attacker, Fighter.center(target))
				if big then
					Fx.impact(effects, big.image, big.size, Fighter.center(target), CENTER, ULTIMATE_IMPACT_TIME)
				end
			end)
		elseif kind == "ArrowRain" then
			local to = Fighter.center(target)
			local from = UDim2.fromScale(to.X.Scale + if heroMine then -0.1 else 0.1, -0.05)
			local arrow = Fighter.effect(attacker, ARROW_SCALE)
			fire(target, from, to, ARROW_FALL_TIME, arrow, attacker.color, math.random() * ARROW_SPREAD_TIME, landHit)
		elseif kind == "ThunderStorm" then
			landHit()
			if big then
				Fx.impact(effects, big.image, big.size, Fighter.feet(target), BOTTOM, ULTIMATE_IMPACT_TIME)
			end
		else
			landHit()
			if big then
				Fx.impact(effects, big.image, big.size, Fighter.center(target), CENTER, ULTIMATE_IMPACT_TIME)
			end
		end
	end

	local function queueContact(
		leap: Leap,
		target: FighterView,
		landHit: () -> (),
		suit: string?,
		pass: number?,
		amount: number?,
		from: number?
	)
		if not table.find(leap.targets, target) then
			table.insert(leap.targets, target)
		end
		table.insert(leap.hitTargets, target)
		if suit then
			leap.hitSuits[#leap.hitTargets] = suit
		end
		if pass then
			leap.hitPasses[#leap.hitTargets] = pass
		end
		if amount then
			local dealt = leap.hitDamage or {}
			dealt[#leap.hitTargets] = amount
			leap.hitDamage = dealt
		end
		if from then
			local dealers = leap.hitFrom or {}
			dealers[#leap.hitTargets] = from
			leap.hitFrom = dealers
		end
		table.insert(leap.hits, incoming(target, landHit))
	end

	local function playScene(leap: Leap)
		local hero = leap.hero
		local heroMine = isMine(hero)
		local mirrored = not heroMine
		local sceneKind = leap.sceneKind or ""
		local sceneToken = {}
		latestScene[hero] = sceneToken
		local module = SCENES[sceneKind]
		local impacted = module ~= nil and module.impactLater == true
		local function impact(focus: UDim2)
			if impacted or views[hero.info.id] ~= hero then
				return
			end
			impacted = true
			local screenFocus = if mirrored then MirrorLayer.reflectPos(focus) else focus
			ultimateImpact(hero, screenFocus)
		end
		local healed = false
		local function heal()
			if healed then
				return
			end
			healed = true
			Sound.playUltimateHeal(sceneKind)
			for _, showHeal in leap.heals do
				showHeal()
			end
		end
		local idle = Fighter.poseImage(hero, "Idle")
		local attack = Fighter.poseImage(hero, "Attack")
		local ultimatePose = Fighter.poseImage(hero, "Ultimate")
		local down = Fighter.poseImage(hero, "Down")
		local noHits = module ~= nil and module.noHits == true
		if module == nil or (#leap.hits == 0 and not noHits) or idle == nil or attack == nil or ultimatePose == nil then
			for _, landHit in leap.hits do
				landHit()
			end
			heal()
			impact(if mirrored then MirrorLayer.reflectPos(sideCenter(not heroMine)) else sideCenter(not heroMine))
			return
		end
		if mirrored then
			idle = MirrorLayer.unmirrorPose(idle)
			attack = MirrorLayer.unmirrorPose(attack)
			ultimatePose = MirrorLayer.unmirrorPose(ultimatePose)
			down = if down then MirrorLayer.unmirrorPose(down) else nil
		end
		local omitRoot = mirrored and (sceneKind == "DetonatorPunch" or sceneKind == "PowerDrain")
		local omitBody = mirrored
		local targets: { FighterView } = {}
		local spots: { FighterScene.Spot } = {}
		local hits: { FighterScene.Hit } = {}
		for index, landHit in leap.hits do
			local view = leap.hitTargets[index]
			local number = table.find(targets, view)
			if number == nil then
				table.insert(targets, view)
				table.insert(spots, spotOf(view, mirrored, omitRoot, omitBody))
				number = #targets
			end
			local landed = false
			local dealer = if leap.hitFrom then views[leap.hitFrom[index]] else nil
			table.insert(hits, {
				by = if dealer
					then {
						spot = spotOf(dealer, mirrored, omitRoot, omitBody),
						look = Fighter.look(dealer),
						strike = function()
							Fighter.attack(dealer, 0.25)
						end,
					}
					else nil,
				spot = spots[number],
				target = number,
				suit = leap.hitSuits[index],
				pass = leap.hitPasses[index],
				damage = if leap.hitDamage then leap.hitDamage[index] else nil,
				restore = if leap.returnHeals then leap.returnHeals[index] else nil,
				land = function()
					if landed then
						return
					end
					landed = true
					Sound.playUltimateHit(sceneKind, index)
					landHit()
					local id = view.info.id
					local pass = leap.hitPasses[index]
					if
						stunsOnLanding[id]
						and (sceneKind ~= "ShockChain" or index == #leap.hits)
						and (sceneKind ~= "Worldbreaker" or pass == 3)
						and (sceneKind ~= "CrimsonGaze" or pass == 3)
						and (sceneKind ~= "UnibeamOverdrive" or pass == 4)
					then
						stunsOnLanding[id] = nil
						if views[id] == view then
							Fighter.setStunned(view, true, stunArt)
						end
					end
					flushStatuses(view)
				end,
			})
		end
		local allies: { FighterScene.Spot } = {}
		local team: { FighterScene.Spot } = {}
		local enemyFront = math.huge
		local screenEnemies: { FighterScene.Spot } = {}
		for id, view in views do
			if cards[id].mine ~= heroMine and view.alive then
				local enemySpot = spotOf(view, mirrored, omitRoot, omitBody)
				if
					(leap.marked and leap.marked[id])
					or module.onScreen
					or sceneKind == "FishbowlDrones"
					or sceneKind == "PhoenixForce"
					or sceneKind == "ForceBubbles"
					or sceneKind == "FrozenMoment"
					or sceneKind == "Mimic"
					or sceneKind == "VibraniumAbsorption"
					or sceneKind == "HellfireJudgment"
					or sceneKind == "SovereignStorm"
					or sceneKind == "DreadPact"
					or sceneKind == "EdenLullaby"
					or sceneKind == "IllusionDome"
					or sceneKind == "Yggdrasil"
					or sceneKind == "DuneTitan"
				then
					table.insert(screenEnemies, enemySpot)
				end
				enemyFront = math.min(enemyFront, enemySpot.feet.X.Scale - enemySpot.width / 2)
			elseif cards[id].mine == heroMine then
				local spot = spotOf(view, mirrored, omitRoot, omitBody)
				if sceneKind == "Yggdrasil" then
					local allyAttack = Fighter.poseImage(view, "Attack")
					if allyAttack and mirrored then
						allyAttack = MirrorLayer.unmirrorPose(allyAttack)
					end
					spot.attackPose = allyAttack
				end
				local x = if leap.revivals then leap.revivals[id] else nil
				if x then
					local reviveFeet = Fighter.reviveFeet(view, position(id, x))
					if mirrored then
						reviveFeet = MirrorLayer.reflectPos(reviveFeet)
					end
					spot.feet = reviveFeet
					spot.center = spot.feet - UDim2.fromScale(0, spot.height / 2)
				end
				table.insert(team, spot)
				if view ~= hero and (view.alive or x ~= nil) then
					table.insert(allies, spot)
				end
			end
		end
		local mirrorHero = leap.mirror
		local reflected = if mirrorHero
			then Art.of(mirrorHero.info.defId, mirrorHero.info.ascended, mirrorHero.info.skin)
			else nil
		local sceneEffects = if mirrored then mirrorEffects.virtual else effects
		local sceneGround = if mirrored then mirrorGround.virtual else ground
		local heroFront = Fighter.front(hero)
		if mirrored then
			heroFront = MirrorLayer.reflectPos(heroFront)
		end
		local scene: FighterScene.Scene = {
			hand = leap.hand,
			skin = hero.info.skin,
			mirrorIcon = if reflected then Fighter.imageArt(reflected.icon, 0.96) else nil,
			mirrorColor = if mirrorHero then mirrorHero.color else nil,
			source = hero.info.id,
			waveOver = false,
			shake = shake,
			effectLayer = sceneEffects,
			groundLayer = sceneGround,
			pieces = Fighter.ultimatePieces(hero),
			color = hero.color,
			hero = spotOf(hero, mirrored, omitRoot, omitBody),
			heroFront = heroFront,
			onHero = function(atPos: Vector2): UDim2
				local feet = Fighter.feet(hero)
				if mirrored then
					feet = MirrorLayer.reflectPos(feet)
				end
				return UDim2.fromScale(
					feet.X.Scale + hero.root.Size.X.Scale * atPos.X,
					feet.Y.Scale - hero.height * atPos.Y
				)
			end,
			poses = { idle = idle, attack = attack, ultimate = ultimatePose, down = down },
			hits = hits,
			targets = spots,
			enemyFront = enemyFront,
			screenEnemies = screenEnemies,
			openingHits = ultimateOf(hero).hits or 1,
			allies = allies,
			team = team,
			home = function(): UDim2
				local feet = Fighter.feet(hero)
				return if mirrored then MirrorLayer.reflectPos(feet) else feet
			end,
			setHidden = function(hidden: boolean, flyer: FighterScene.Flyer?)
				if latestScene[hero] ~= sceneToken then
					return
				end
				if mirrored and flyer then
					local dFrame = mirrorEffects.displayOf(flyer.frame)
					local dPic = mirrorEffects.displayOf(flyer.picture)
					if dFrame and dFrame:IsA("Frame") and dPic and dPic:IsA("ImageLabel") then
						Fighter.setHidden(hero, hidden, { frame = dFrame, picture = dPic })
						return
					end
				end
				Fighter.setHidden(hero, hidden, flyer)
			end,
			fade = function(transparency: number, duration: number)
				Fighter.fade(hero, transparency, duration)
			end,
			holdPose = function(seconds: number)
				Fighter.ultimatePose(hero, seconds)
			end,
			heal = heal,
			impact = impact,
			look = function(index: number): FighterScene.Look?
				local view = targets[index]
				return if view then Fighter.look(view) else nil
			end,
			glitch = function(index: number, duration: number)
				local view = targets[index]
				if view and views[view.info.id] == view then
					Sound.play("ult_glitch_erase")
					Fighter.glitch(view, duration)
				end
			end,
			knockBack = function(index: number, distance: number?)
				local view = targets[index]
				if view and views[view.info.id] == view then
					Fighter.knockBack(view, if heroMine then 1 else -1, distance)
				end
			end,
		}
		local ok, problem = pcall(function()
			if sceneKind ~= "LimboStep" then
				Sound.playUltimateCast(sceneKind)
			end
			module.play(scene)
		end)
		if not ok then
			warn(`[Duel] {sceneKind} failed: {problem}`)
		end
		SceneClock.delay(if ok then SCENE_TIMEOUT else 0, function()
			for _, h in hits do
				h.land()
			end
			heal()
			impact(if mirrored then MirrorLayer.reflectPos(sideCenter(not heroMine)) else sideCenter(not heroMine))
			-- (`stays`: he comes back when what he became is over, not here.)
			local stays = module.stays == true and ok
			if views[hero.info.id] == hero and hero.alive and latestScene[hero] == sceneToken and not stays then
				latestScene[hero] = nil
				Fighter.setHidden(hero, false)
				Fighter.fade(hero, 0, 0.1)
			end
		end)
	end

	local function playPendingLeap()
		local leap = pendingLeap
		pendingLeap = nil
		if leap == nil then
			return
		end
		if leap.kind == "Scene" then
			playScene(leap)
			return
		end
		-- Each hit shows once, and by SCENE_TIMEOUT at the latest: an enemy felled by a hit that never
		-- shows would stand there for good (see incoming).
		for index, landHit in leap.hits do
			local landed = false
			leap.hits[index] = function()
				if not landed then
					landed = true
					landHit()
				end
			end
		end
		SceneClock.delay(SCENE_TIMEOUT, function()
			for _, landHit in leap.hits do
				landHit()
			end
		end)
		local hero = leap.hero
		local heroMine = isMine(hero)
		local mirrored = not heroMine
		local sceneEffects = if mirrored then mirrorEffects.virtual else effects
		local sceneGround = if mirrored then mirrorGround.virtual else ground
		local pieces = Fighter.ultimatePieces(hero)
		local charge = leap.kind == "ShieldCharge"
		local lunge = leap.kind == "FeralLunge"
		local haymaker = leap.kind == "TitaniumHaymaker"
		local contact: UDim2? = nil
		local clawTip: UDim2? = nil
		local farX = 0
		local function screenPos(p: UDim2): UDim2
			return if mirrored then MirrorLayer.reflectPos(p) else p
		end
		local function sceneFeet(v: FighterView): UDim2
			local f = Fighter.feet(v)
			return if mirrored then MirrorLayer.reflectPos(f) else f
		end
		local function sceneCenter(v: FighterView): UDim2
			local c = Fighter.center(v)
			return if mirrored then MirrorLayer.reflectPos(c) else c
		end
		local function sceneFront(v: FighterView): UDim2
			local fr = Fighter.front(v)
			return if mirrored then MirrorLayer.reflectPos(fr) else fr
		end
		local function land(groundAt: UDim2?)
			for _, landHit in leap.hits do
				landHit()
			end
			if views[hero.info.id] ~= hero then
				return
			end
			for _, target in leap.targets do
				local id = target.info.id
				if stunsOnLanding[id] then
					stunsOnLanding[id] = nil
					if views[id] == target then
						Fighter.setStunned(target, true)
					end
				end
				flushStatuses(target)
			end
			flushStatuses(hero)
			if groundAt then
				if leap.kind == "RageSmash" then
					GroundSmash.play(sceneGround, sceneEffects, pieces, groundAt)
				elseif leap.kind == "BoulderCrash" then
					BoulderCrash.play(sceneEffects, pieces, groundAt)
				elseif charge and contact then
					ShieldCharge.play(sceneEffects, pieces, contact, groundAt, farX)
				elseif lunge and contact then
					local tip = clawTip
					if tip and pieces.reach then
						local trail = FighterScene.stretch(sceneEffects, "ClawReach", pieces.reach, tip, contact, 1, 1)
						FighterScene.fade(trail, 0.17, 0.05)
						SceneClock.delay(0.23, trail.Destroy, trail)
					end
					FeralLunge.play(sceneEffects, pieces, contact)
				elseif haymaker and contact then
					TitaniumHaymaker.play(sceneEffects, pieces, contact, groundAt)
				end
			end
			if charge then
				for _, target in leap.targets do
					if views[target.info.id] == target then
						Fighter.knockBack(target, if heroMine then 1 else -1)
					end
				end
			end
			local focus = if contact
				then screenPos(contact)
				elseif groundAt then screenPos(groundAt)
				else sideCenter(not heroMine)
			ultimateImpact(hero, focus)
		end
		if leap.kind == "QuantumQuake" then
			local reached = table.clone(leap.targets)
			for id, view in views do
				if cards[id].mine ~= heroMine and view.alive and not table.find(reached, view) then
					table.insert(reached, view)
				end
			end
			local spots = {}
			for _, target in reached do
				table.insert(spots, sceneFeet(target))
			end
			local impacted = false
			local function impact()
				if impacted or views[hero.info.id] ~= hero then
					return
				end
				impacted = true
				ultimateImpact(hero, sideCenter(not heroMine))
			end
			local feet = sceneFeet(hero)
			local stomp = UDim2.fromScale(sceneFront(hero).X.Scale, feet.Y.Scale)
			Sound.playUltimateCast("QuantumQuake")
			QuantumQuake.play(sceneGround, sceneEffects, pieces, stomp, spots, function(index)
				Sound.playUltimateHit("QuantumQuake", index)
				local target = reached[index]
				for contact, landHit in leap.hits do
					if leap.hitTargets[contact] == target then
						landHit()
					end
				end
				local id = target.info.id
				if stunsOnLanding[id] then
					stunsOnLanding[id] = nil
					if views[id] == target then
						Fighter.setStunned(target, true)
					end
				end
				flushStatuses(target)
				impact()
			end)
			if #spots == 0 then
				impact()
			end
			return
		end
		local landPose = Fighter.poseImage(hero, "Ultimate")
		if landPose == nil or #leap.targets == 0 then
			land(nil)
			return
		end
		local x, y = 0, 0
		for _, target in leap.targets do
			local feet = sceneFeet(target)
			x += feet.X.Scale
			y += feet.Y.Scale
		end
		local count = #leap.targets
		local landing = UDim2.fromScale(x / count, y / count)
		if leap.kind == "TendrilEruption" then
			local front = leap.targets[1]
			for _, target in leap.targets do
				if sceneFeet(target).X.Scale < sceneFeet(front).X.Scale then
					front = target
				end
			end
			local feet = sceneFeet(hero)
			local start = UDim2.fromScale(sceneFront(hero).X.Scale, feet.Y.Scale)
			Sound.playUltimateCast("TendrilEruption")
			TendrilEruption.play(sceneEffects, pieces, start, sceneFeet(front), function()
				local spots = {}
				for _, target in leap.targets do
					if views[target.info.id] == target then
						table.insert(spots, sceneFeet(target))
					end
				end
				return spots
			end, function()
				land(landing)
			end)
			return
		end
		if lunge or haymaker then
			local target = leap.targets[1]
			local feet = sceneFeet(target)
			local gap = (hero.root.Size.X.Scale + target.root.Size.X.Scale)
				/ 2
				* (if lunge then LUNGE_GAP else HAYMAKER_GAP)
			local landingX = feet.X.Scale - gap
			if lunge then
				local clear = landingX
				for id, other in views do
					if other ~= target and cards[id].mine ~= heroMine and other.alive then
						local left = sceneFeet(other).X.Scale - other.root.Size.X.Scale / 2
						clear = math.min(clear, left - hero.root.Size.X.Scale * 0.65)
					end
				end
				if clear < landingX then
					landingX = clear
					clawTip = FighterScene.fromFeet(
						UDim2.fromScale(landingX, feet.Y.Scale),
						hero.height,
						Vector2.new(0.55, 0.26)
					)
				end
			end
			landing = UDim2.fromScale(landingX, feet.Y.Scale)
			contact = sceneCenter(target)
		end
		if charge then
			local front = leap.targets[1]
			for _, target in leap.targets do
				farX = math.max(farX, sceneFeet(target).X.Scale)
				if sceneFeet(target).X.Scale < sceneFeet(front).X.Scale then
					front = target
				end
			end
			local frontFeet = sceneFeet(front)
			local gap = (hero.root.Size.X.Scale + front.root.Size.X.Scale) / 2 * CHARGE_OVERLAP
			landing = UDim2.fromScale(frontFeet.X.Scale - gap, frontFeet.Y.Scale)
			local mid = sceneCenter(front)
			contact = UDim2.fromScale(frontFeet.X.Scale - front.root.Size.X.Scale * 0.3, mid.Y.Scale)
		end
		local crash = leap.kind == "BoulderCrash"
		local flyPose = (if crash or charge or lunge or haymaker then landPose else Fighter.poseImage(hero, "Attack"))
			or landPose
		local returnPose = (if crash then landPose else Fighter.poseImage(hero, "Idle")) or landPose
		local hitPose = (if haymaker then Fighter.poseImage(hero, "Attack") else nil) or landPose
		if mirrored then
			flyPose = MirrorLayer.unmirrorPose(flyPose)
			hitPose = MirrorLayer.unmirrorPose(hitPose)
			returnPose = MirrorLayer.unmirrorPose(returnPose)
		end
		Fighter.setHidden(hero, true)
		Sound.playUltimateCast(leap.kind)
		HeroLeap.play(sceneEffects, {
			style = if crash then "Drop" elseif charge or haymaker then "Charge" else "Jump",
			onFlyer = if lunge
				then function(frame: Frame, picture: ImageLabel)
					if mirrored then
						local dFrame = mirrorEffects.displayOf(frame)
						local dPic = mirrorEffects.displayOf(picture)
						if dFrame and dFrame:IsA("Frame") and dPic and dPic:IsA("ImageLabel") then
							Fighter.setHidden(hero, true, { frame = dFrame, picture = dPic })
							return
						end
					end
					Fighter.setHidden(hero, true, { frame = frame, picture = picture })
				end
				else nil,
			flyPose = flyPose,
			landPose = hitPose,
			returnPose = returnPose,
			trail = if crash then pieces.streaks elseif charge or haymaker then pieces.trail else nil,
			from = sceneFeet(hero),
			landing = landing,
			home = function()
				return sceneFeet(hero)
			end,
			onImpact = function()
				land(landing)
			end,
			onDone = function()
				Fighter.setHidden(hero, false)
			end,
		})
	end

	local function onUltimate(id: number, cutting: boolean?, copied: number?, hand: string?)
		local hero = views[id]
		if not hero then
			return
		end
		if pendingLeap then
			SceneClock.run(speed, playPendingLeap)
		end
		local heroMine = isMine(hero)
		local ts = teamState[heroMine]
		local kind = ultimateOf(hero).kind
		stunArt = nil
		if kind == "LimboStep" and not cutting then
			Fighter.ultimatePose(hero, 0.55)
			Sound.playUltimateCast(kind)
			return
		end
		if SCENES[kind] and hero.art ~= nil then
			Fighter.ultimatePose(hero, ULTIMATE_POSE_TIME)
			local pieces = Fighter.ultimatePieces(hero)
			local web = pieces.web or pieces.stuck
			if web then
				stunArt = { art = web, place = if kind == "WebBarrage" then Vector2.new(0.42, 0.82) else nil }
			end
			if kind == "TimeRift" and pieces.clock and pieces.tick then
				stunArt = { art = pieces.clock, ring = pieces.tick }
			elseif kind == "MindLock" and pieces.brain then
				stunArt = { art = pieces.brain, hover = true }
			elseif kind == "IronSphere" and pieces.weight and pieces.bootRing then
				stunArt = { art = pieces.weight, bootRing = pieces.bootRing }
			end
			if kind == "ElasticWall" then
				ts.shieldArt = pieces.rim
				ts.shieldTransparency = nil
				ts.shieldBrace = true
				ts.shieldHidden = false
				ts.braceGlint = pieces.glint
			elseif kind == "BusterBarrier" then
				ts.shieldArt = nil
				ts.shieldTransparency = nil
				ts.shieldBrace = false
				ts.shieldHidden = true
			elseif kind == "ReactorBarrier" or kind == "ShieldOfTheSeraphim" then
				ts.shieldArt = pieces.dome
				ts.shieldTransparency = if kind == "ShieldOfTheSeraphim" then 0.67 else nil
				ts.shieldBrace = false
				ts.shieldHidden = false
			elseif kind == "PulseOverdrive" then
				ts.boostArt = pieces.tile
				ts.boostMeter = pieces.meter
				ts.boostGlint = pieces.glint
			elseif kind == "Mirage" then
				ts.winkArt = pieces.wink
			elseif kind == "ForceBubbles" then
				ts.shellArt = pieces.shell
				local rims = { pieces.leftRim, pieces.rightRim, pieces.lowLeftRim, pieces.lowRightRim }
				ts.shardArt = if #rims == 4 then rims else nil
			elseif kind == "FieldOrders" then
				local arcs = { pieces.receiver1, pieces.receiver2, pieces.receiver3 }
				ts.receiverArt = if #arcs == 3 then arcs else nil
			elseif kind == "RadiantAegis" then
				ts.shieldArt = pieces.dome
				ts.shieldTransparency = RADIANT_DOME_TRANSPARENCY
				ts.shieldBrace = false
				ts.shieldHidden = false
				ts.boostArt = pieces.glyph
				ts.boostMeter = nil
			end
			pendingLeap = {
				hero = hero,
				hand = hand,
				mirror = if copied then views[copied] else nil,
				kind = "Scene",
				sceneKind = kind,
				targets = {},
				hits = {},
				hitTargets = {},
				hitSuits = {},
				hitPasses = {},
				heals = {},
			}
			return
		end
		local inPlace = kind == "TendrilEruption" or kind == "QuantumQuake"
		Fighter.ultimatePose(hero, if inPlace then ERUPTION_POSE_TIME else ULTIMATE_POSE_TIME)
		if kind == "ShieldWall" then
			ts.shieldArt = nil
			ts.shieldBrace = false
			ts.shieldHidden = false
			ultimateImpact(hero, sideCenter(heroMine))
			return
		elseif kind == "WebTrap" then
			local web = Fighter.effect(hero)
			stunArt = if web then { art = web } else nil
		elseif
			(
				kind == "RageSmash"
				or kind == "BoulderCrash"
				or kind == "ShieldCharge"
				or kind == "TendrilEruption"
				or kind == "FeralLunge"
				or kind == "QuantumQuake"
				or kind == "TitaniumHaymaker"
			) and hero.art ~= nil
		then
			pendingLeap = {
				hero = hero,
				kind = kind :: LeapKind,
				targets = {},
				hits = {},
				hitTargets = {},
				hitSuits = {},
				hitPasses = {},
				heals = {},
			}
			return
		elseif kind == "Unibeam" then
			return
		end
		ultimateImpact(hero, sideCenter(not heroMine))
	end

	local function onHit(e: any, target: FighterView)
		local targetId = target.info.id
		local card = cards[targetId]
		latestHp[targetId] = e.hp
		if e.arrives then
			-- Damage from a while ago gets here: nothing to show but the number.
			Sound.play("status_dot_tick")
			Fighter.lateLands(target)
			Fighter.takeHit(target, e.hp)
			CardMeters.health(card.hp, e.hp, target.info.maxHp, 0.10)
			Fx.number(effects, Fighter.center(target), Kit.withCommas(e.damage), Fighter.LATE_COLOR, false)
			return
		end
		-- It goes through him for now, and gets to him later (Phantom).
		local era = target.lateEra
		local function putOff()
			Fighter.putOff(target, e.late, era)
			Fx.number(effects, Fighter.center(target), `{Kit.withCommas(e.late)} LATER`, Fighter.LATE_COLOR, false)
		end
		if e.status and e.late then
			putOff()
			return
		end
		if e.status then
			local source = views[e.source]
			if e.status == "Reflect" and source and source.info.defId == "GiantBuster" and source.info.ascended then
				local art = Fighter.ultimatePieces(source)
				local flash = FighterScene.holder(effects, "ArcPlating", 0.6)
				for i = 1, 3 do
					FighterScene.pop(
						flash,
						"Arc",
						art.arc,
						Fighter.center(source),
						0.045 * (i - 1),
						{ time = 0.28, to = 1.5, rotation = i * 120 }
					)
				end
			end
			Sound.play("status_dot_tick")
			Fighter.takeHit(target, e.hp)
			CardMeters.health(card.hp, e.hp, target.info.maxHp, 0.10)
			local statusDef = StatusEffects.DEFINITIONS[e.status]
			Fx.number(
				effects,
				Fighter.center(target),
				Kit.withCommas(e.damage),
				if statusDef then statusDef.color else C.White,
				false
			)
			return
		end

		local source = views[e.source]
		local big = e.ultimate or e.crit
		local tsTarget = teamState[card.mine]

		local function landHit()
			if popsOnHit[targetId] then
				popsOnHit[targetId] = nil
				Sound.play("bubble_pop")
				Fighter.popBubble(target, tsTarget.shardArt)
			end
			if tsTarget.teamShield then
				Sound.play("hit_blocked", { volume = 0.72 })
				Fighter.pressBrace(target, tsTarget.braceGlint)
			end
			if e.late then
				putOff()
				flushStatuses(target)
				return
			end
			Fighter.takeHit(target, e.hp)
			local stop = (if e.crit then CRIT_STOP_TIME else HIT_STOP_TIME) / speed
			Fighter.hitStop(target, math.max(stop, MIN_HIT_STOP), true)
			CardMeters.health(card.hp, e.hp, target.info.maxHp, 0.10)
			if e.damage == 0 then
				Fx.number(effects, Fighter.center(target), "BLOCKED", C.CyanLight, false)
			else
				Fx.number(
					effects,
					Fighter.center(target),
					Kit.withCommas(e.damage),
					if big then C.GoldLight elseif card.mine then coral else C.White,
					big,
					e.ultimate == true
				)
				if e.matchup == "Strong" or e.matchup == "Weak" then
					local strong = e.matchup == "Strong"
					Sound.play(if strong then "hit_strong" else "hit_weak")
					Fx.number(
						effects,
						Fighter.center(target) - at(0, MATCHUP_WORD_LIFT),
						if strong then "STRONG!" else "WEAK",
						if strong then STRONG_COLOR else WEAK_COLOR,
						false
					)
				end
			end
			flushStatuses(target)
		end

		local lands = artLands[targetId]
		if lands and (lands.source or e.source) == e.source then
			-- Its art is on its way (UltimateCatalog.LANDS).
			artLands[targetId] = nil
			local show = incoming(target, function()
				Sound.play("hit_normal", { volume = 0.6 })
				landHit()
			end)
			if lands.hold then
				lands.hold(show)
			elseif lands.delay > 0 then
				task.delay(lands.delay, show)
			else
				show()
			end
			return
		end

		local wait = if e.ultimate then finales[e.source] else nil
		if wait then
			task.delay(wait, incoming(target, landHit))
			return
		end

		if e.ultimate then
			local leap = pendingLeap
			if leap and source and leap.hero == source then
				queueContact(leap, target, landHit, e.suit, e.pass, e.damage, e.from)
			elseif source then
				local ultimateData = ultimateOf(source)
				if UltimateCatalog.hitsLater(ultimateData) then
					landHit()
				else
					SceneClock.run(speed, function()
						ultimateHit(source, target, landHit)
					end)
				end
			else
				landHit()
			end
			return
		end

		local center = Fighter.center(target)
		if source and not e.pet then
			local sourceCard = cards[e.source]
			local tsSource = teamState[sourceCard.mine]
			if tsSource.teamHaste then
				Fighter.pingReceiver(source)
			end
			if tsSource.teamBoost then
				Fighter.pingBoost(source, tsSource.boostGlint)
			end
			if not e.passive then
				Fighter.attack(source, ATTACK_POSE_TIME / speed)
				local shot = source.info.ranged and Heroes[source.info.defId].attackEffect == "Projectile"
				local art = Fighter.effect(source, 1)
				Sound.playBasicAttack(source.info.defId, shot, speed)
				if art and shot then
					local flight = SHOT_TIME / speed
					Fx.imageProjectile(effects, art.image, art.size, Fighter.front(source), center, flight, function()
						if not effects.Parent then
							return
						end
						local impact = Fighter.hitEffect(source)
						if impact then
							Fx.strike(
								effects,
								impact.image,
								impact.size,
								center,
								if sourceCard.mine then 1 else -1,
								SHOT_HIT_TIME / speed
							)
						end
					end)
				elseif art then
					local direction = if sourceCard.mine then 1 else -1
					Fx.strike(effects, art.image, art.size, center, direction, STRIKE_TIME / speed)
				end
			end
		end
		landHit()
	end

	local function onHold(id: number, active: boolean)
		local view = views[id]
		if not view then
			return
		end
		if not active then
			local now = statusNow[id]
			if stunned[id] or (now and now.TimeStop) then
				return
			end
		end
		local leap = pendingLeap
		if active and leap and leap.sceneKind == "FrozenMoment" then
			Fighter.setStunned(view, true, stunArt)
			return
		end
		if active and leap and leap.kind == "QuantumQuake" and not table.find(leap.targets, view) then
			table.insert(leap.targets, view)
		elseif active and leap and leap.kind == "Scene" and not table.find(leap.targets, view) then
			table.insert(leap.targets, view)
			table.insert(leap.hitTargets, view)
			table.insert(leap.hits, function() end)
		end
		if active and leap and table.find(leap.targets, view) then
			stunsOnLanding[id] = true
		else
			stunsOnLanding[id] = nil
			Fighter.setStunned(view, active, stunArt)
		end
	end

	local function onStatus(id: number, effect: StatusEffects.Effect, active: boolean)
		local view = views[id]
		if not view then
			return
		end
		if not active then
			local waiting = statusOnHit[id]
			if waiting then
				waiting[effect] = nil
			end
			Fighter.setStatus(view, effect, false)
			if effect == "Shield" then
				Fighter.setShield(view, false, nil)
			end
			return
		end
		local leap = pendingLeap
		if leap and view.statusIcons[effect] == nil then
			if table.find(leap.targets, view) or (view == leap.hero and leap.kind ~= "Scene") then
				local index = #leap.hits
				local contact: number? = nil
				if leap.kind == "Scene" and index > 0 and leap.hitTargets[index] == view then
					local ultimate = ultimateOf(leap.mirror or leap.hero)
					for _, given in ultimate.statuses or {} do
						if
							given.effect == effect
							and (given.to == "Return" or given.to == "Finisher" or given.to == "LastPass")
						then
							contact = index
							break
						end
					end
				end
				if contact then
					local land = leap.hits[contact]
					leap.hits[contact] = function()
						land()
						if views[id] == view and view.alive and (statusNow[id] or {})[effect] then
							showStatus(view, effect)
						end
					end
					return
				end
				local waiting = statusOnHit[id]
				if waiting == nil then
					waiting = {}
					statusOnHit[id] = waiting
					task.delay(STATUS_WAIT_LIMIT, flushStatuses, view)
				end
				waiting[effect] = true
				return
			elseif leap.kind == "Scene" then
				table.insert(leap.heals, function()
					local now = statusNow[id]
					if views[id] == view and now and now[effect] then
						showStatus(view, effect)
					end
				end)
				return
			end
		end
		showStatus(view, effect)
	end

	-- What an ultimate that goes on after its cast is told when something happens to `targets`. The
	-- rival's play mirrored, on the layers under `mirrorEffects`: returns the two to draw on.
	local function laterOf(
		hero: FighterView,
		word: string,
		targets: { number },
		count: number?,
		origin: number?
	): (Frame, Frame, FighterScene.Later)
		local mirrored = not isMine(hero)
		local spots = {}
		for _, id in targets do
			local target = views[id]
			if target then
				table.insert(spots, spotOf(target, mirrored))
			end
		end
		local from = if origin then views[origin] else nil
		local pose = Fighter.poseImage(hero, "Ultimate")
		if pose and mirrored then
			pose = MirrorLayer.unmirrorPose(pose)
		end
		return if mirrored then mirrorEffects.virtual else effects,
			if mirrored then mirrorGround.virtual else ground,
			{
				source = hero.info.id,
				skin = hero.info.skin,
				stage = word,
				count = count,
				spots = spots,
				origin = if from then spotOf(from, mirrored) else nil,
				pieces = Fighter.ultimatePieces(hero),
				hero = spotOf(hero, mirrored),
				pose = pose,
				home = function(): UDim2
					local feet = Fighter.feet(hero)
					return if mirrored then MirrorLayer.reflectPos(feet) else feet
				end,
				setHidden = function(hidden: boolean, flyer: FighterScene.Flyer?)
					if views[hero.info.id] ~= hero then
						return
					end
					if mirrored and flyer then
						local frame = mirrorEffects.displayOf(flyer.frame)
						local picture = mirrorEffects.displayOf(flyer.picture)
						if frame and frame:IsA("Frame") and picture and picture:IsA("ImageLabel") then
							Fighter.setHidden(hero, hidden, { frame = frame, picture = picture })
							return
						end
					end
					Fighter.setHidden(hero, hidden, flyer)
				end,
				line = function(): { FighterScene.Spot }
					local line = {}
					for _, view in views do
						if view.alive and isMine(view) == mirrored then
							table.insert(line, spotOf(view, mirrored))
						end
					end
					return line
				end,
				team = function(): { FighterScene.Spot }
					local team = {}
					for _, view in views do
						if view.alive and isMine(view) ~= mirrored then
							table.insert(team, spotOf(view, mirrored))
						end
					end
					return team
				end,
				impact = function(focus: UDim2)
					Sound.play("ult_explosion_big")
					ultimateImpact(hero, if mirrored then MirrorLayer.reflectPos(focus) else focus)
				end,
				alive = hero.alive,
				hold = function(on: boolean)
					local held = views[targets[1]]
					if held then
						Fighter.hold(held, if on then hero else nil)
					end
				end,
				dim = function(on: boolean)
					for _, id in targets do
						local target = views[id]
						if target then
							Fighter.setDark(target, on)
						end
					end
				end,
				strike = function()
					if hero.alive then
						Fighter.attack(hero, 0.25)
					end
				end,
				shot = if from then Fighter.effect(from) else nil,
				look = function(): FighterScene.Look?
					local target = views[targets[1]]
					return if target then Fighter.look(target) else nil
				end,
			}
	end

	local function event(e: any)
		if e.kind == "PetSkill" then
			Sound.playPetSkill(e.pet)
			return
		elseif e.kind == "TeamShield" or e.kind == "TeamBoost" or e.kind == "TeamDodge" or e.kind == "TeamHaste" then
			local teamMine: boolean? = nil
			if e.id and cards[e.id] then
				teamMine = cards[e.id].mine
			elseif pendingLeap then
				teamMine = isMine(pendingLeap.hero)
			end
			local apply = if e.kind == "TeamShield"
				then applyTeamShield
				elseif e.kind == "TeamBoost" then applyTeamBoost
				elseif e.kind == "TeamDodge" then applyTeamDodge
				else applyTeamHaste
			if teamMine == nil then
				if not e.active then
					apply(true, false)
					apply(false, false)
				end
				return
			end
			local leap = pendingLeap
			if e.active and leap and leap.kind == "Scene" then
				local side = teamMine
				table.insert(leap.heals, function()
					apply(side, true)
				end)
			else
				apply(teamMine, e.active)
			end
			return
		elseif e.kind == "Limbo" then
			local hero, target = views[e.source], views[e.target]
			if hero and target and ultimateOf(hero).kind ~= "Mimic" then
				LimboStep.open(effects, Fighter.ultimatePieces(hero), target.root, target.body, target.overhead, e.held)
			end
			return
		elseif e.kind == "LimboCut" then
			local target = views[e.target]
			if target then
				LimboStep.release(target.root)
			end
			local caster = views[e.source]
			if caster and caster.alive then
				SceneClock.run(speed, function()
					onUltimate(e.source, true)
				end)
			end
			return
		elseif e.kind == "Bounty" then
			local marked = views[e.target]
			local active, paid = e.active, e.paid
			local function show()
				if marked and marked.root.Parent then
					Bounty.mark(marked.root, active)
				end
				for _, id in paid or {} do
					local ally = views[id]
					if ally and ally.alive then
						Bounty.reward(effects, spotOf(ally))
					end
				end
			end
			local leap = pendingLeap
			if leap and leap.sceneKind == "Bounty" then
				table.insert(leap.heals, show)
			else
				show()
			end
			return
		elseif e.kind == "FighterProc" then
			local hero, target = views[e.source], views[e.target]
			local lasting = UltimateCatalog.LASTING[e.cue]
			local lands = UltimateCatalog.LANDS[e.cue]
			if lands then
				-- (A shared hit is still the attacker's, whoever that is.)
				artLands[e.target] = {
					source = if e.cue == "SharedHit" then nil else e.source,
					delay = if lasting then lands / speed else lands,
				}
			end
			local finale = UltimateCatalog.FINALES[e.cue]
			if finale then
				finales[e.source] = finale / speed
			end
			if (e.cue == "WallBlock" or e.cue == "CrystalHit" or e.cue == "LiftMiss") and e.origin then
				caught[e.origin] = e.cue
				-- (An ultimate's scene still plays the hit the crystal took.)
				shielded = if e.cue == "CrystalHit" then e.target else shielded
			elseif e.cue == "ArmorHit" and e.origin then
				caught[e.origin] = e.cue
				-- (Miss: the attacker's ultimate still plays its hit on him.)
				shielded = e.source
			elseif e.cue == "WrongDoor" then
				caught[e.target] = e.cue
			elseif e.cue == "LateGone" and hero then
				Fighter.forgetLate(hero)
			end
			local leap = pendingLeap
			if hero and target and leap and leap.hero == hero and #leap.hits > 0 and e.cue == "Dose" then
				-- It comes with the hit before it, which waits for its scene (Chain Reaction).
				local count = e.count
				local land = leap.hits[#leap.hits]
				leap.hits[#leap.hits] = function()
					land()
					if target.alive then
						local layer, floor, context = laterOf(hero, "Dose", { target.info.id }, count)
						DailyDose.update(layer, floor, context)
					end
				end
			elseif hero and target and lasting then
				local layer, floor, context = laterOf(hero, e.cue, { e.target }, e.count, e.origin)
				SceneClock.run(speed, function()
					lasting.update(layer, floor, context)
				end)
				local from = if e.origin then views[e.origin] else nil
				if lands and from then
					artLands[e.target].hold = UltimateCatalog.holdFor(e.cue, layer, from.root)
				end
				if not UltimateCatalog.SILENT[e.cue] then
					Sound.playUltimateHit(ultimateOf(hero).kind, e.count or 1)
				end
			elseif hero and target then
				local mirrored = not isMine(hero)
				local layer = if mirrored then mirrorEffects.virtual else effects
				if e.cue == "PlantBlock" then
					shielded = e.target
					TankGround.block(if mirrored then mirrorGround.virtual else ground, e.source, e.count or 0)
				end
				if e.cue == "Portal" then
					Fighter.fade(target, 0.94, 0.33)
				elseif e.cue == "PortalReturn" then
					Fighter.fade(target, 0, 0.2)
				end
				local pieces = Fighter.ultimatePieces(hero)
				if e.cue == "OpenSource" then
					-- The one who crits is whoever attacked; the window is Ezzkil Sten's.
					pieces.window = Fighter.imageArt(Sheets.heroes.EzzkilStenHero.ultimateEffects.window, 1)
				end
				FighterEffects.proc(
					layer,
					pieces,
					spotOf(hero, mirrored),
					spotOf(target, mirrored),
					e.cue,
					e.count,
					if e.origin and views[e.origin] then spotOf(views[e.origin], mirrored) else nil
				)
			end
			return
		elseif e.kind == "DelayedBlast" then
			local hero = views[e.source]
			local mirrored = hero ~= nil and not isMine(hero)
			local layer = if mirrored then mirrorEffects.virtual else effects
			local spots = {}
			for _, id in e.targets do
				local target = views[id]
				if target then
					table.insert(spots, spotOf(target, mirrored))
				end
			end
			local blast = if hero then UltimateCatalog.BLASTS[ultimateOf(hero).kind] else nil
			if hero and blast then
				local finale = UltimateCatalog.FINALES[ultimateOf(hero).kind]
				finales[e.source] = if finale then finale / speed else nil
				local _, floor, context = laterOf(hero, "Blast", e.targets)
				SceneClock.run(speed, function()
					blast.update(layer, floor, context)
				end)
			elseif hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots, mirrored)
			elseif
				hero and (ultimateOf(hero).kind == "Shatterweb" or ultimateOf(hero).kind == "VibraniumAbsorption")
			then
				if #spots > 0 then
					local kind = ultimateOf(hero).kind
					FighterEffects.release(layer, Fighter.ultimatePieces(hero), spotOf(hero, mirrored), spots, kind)
					if kind == "VibraniumAbsorption" then
						local mid = FighterScene.middle(spots)
						ultimateImpact(hero, if mirrored then MirrorLayer.reflectPos(mid) else mid)
					else
						Sound.play("ult_web_thwip")
					end
				end
			elseif hero and ultimateOf(hero).kind == "BoundlessDome" then
				if #spots > 0 then
					FighterEffects.release(
						layer,
						Fighter.ultimatePieces(hero),
						spotOf(hero, mirrored),
						spots,
						"BoundlessDome"
					)
					Sound.play("atk_elastic_whip")
				end
			elseif hero and ultimateOf(hero).kind == "GhostIaido" then
				if #spots > 0 then
					FighterEffects.release(
						layer,
						Fighter.ultimatePieces(hero),
						spotOf(hero, mirrored),
						spots,
						"GhostIaido"
					)
					local mid = FighterScene.middle(spots)
					ultimateImpact(hero, if mirrored then MirrorLayer.reflectPos(mid) else mid)
				end
			elseif hero and ultimateOf(hero).kind == "RainCheck" then
				RainCheck.release(layer, Fighter.ultimatePieces(hero), spots)
				if #spots > 0 then
					Sound.play("ult_explosion_big")
					local mid = FighterScene.middle(spots)
					ultimateImpact(hero, if mirrored then MirrorLayer.reflectPos(mid) else mid)
				end
			elseif hero and ultimateOf(hero).kind == "ObsidianEruption" then
				ObsidianEruption.glow(hero.root, nil)
				if #spots > 0 then
					Sound.play("ult_explosion_big")
					ObsidianEruption.blast(layer, Fighter.ultimatePieces(hero), spots)
				end
			else
				DetonatorPunch.detonate(layer)
				if hero and #spots > 0 then
					Sound.play("ult_explosion_big")
					DetonatorPunch.blast(layer, Fighter.ultimatePieces(hero), spots)
				end
			end
			return
		elseif e.kind == "ZonePulse" then
			local hero = views[e.source]
			local mirrored = hero ~= nil and not isMine(hero)
			local gLayer = if mirrored then mirrorGround.virtual else ground
			local eLayer = if mirrored then mirrorEffects.virtual else effects
			local spots = {}
			for _, id in e.targets do
				local enemy = views[id]
				if enemy then
					table.insert(spots, spotOf(enemy, mirrored))
				end
			end
			if hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots, mirrored)
			elseif hero then
				local eruption = ultimateOf(hero).kind == "CrimsonEarthbreaker"
				TankGround.pulse(
					gLayer,
					eLayer,
					e.source,
					Fighter.ultimatePieces(hero),
					spots,
					e.pulse,
					e.ended,
					eruption
				)
				if (eruption or not e.ended) and #spots > 0 then
					Sound.play("ult_seismic_slam", { volume = if eruption then 1 else 0.6 })
				end
			end
			return
		elseif e.kind == "PoolTick" then
			local hero = views[e.source]
			local mirrored = hero ~= nil and not isMine(hero)
			local layer = if mirrored then mirrorEffects.virtual else effects
			local spots = {}
			for _, id in e.targets do
				local target = views[id]
				if target then
					table.insert(spots, spotOf(target, mirrored))
				end
			end
			local tick = if hero then UltimateCatalog.TICKS[ultimateOf(hero).kind] else nil
			if hero and tick then
				local _, floor, context = laterOf(hero, "Tick", e.targets, e.loud)
				context.final = e.final
				SceneClock.run(speed, function()
					tick.update(layer, floor, context)
				end)
				if #spots > 0 then
					Sound.playUltimateHit(ultimateOf(hero).kind, 1)
				end
			elseif hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots, mirrored)
			elseif hero and #spots > 0 and ultimateOf(hero).kind == "DevouringVortex" then
				FighterEffects.release(
					layer,
					Fighter.ultimatePieces(hero),
					spotOf(hero, mirrored),
					spots,
					"DevouringVortex",
					e.final
				)
				if e.final then
					local mid = FighterScene.middle(spots)
					ultimateImpact(hero, if mirrored then MirrorLayer.reflectPos(mid) else mid)
				end
			elseif hero and ultimateOf(hero).kind == "SnowedIn" then
				SceneClock.run(speed, function()
					SnowedIn.tick(
						layer,
						if mirrored then mirrorGround.virtual else ground,
						Fighter.ultimatePieces(hero),
						spots,
						e.final == true
					)
				end)
				if e.final and #spots > 0 then
					Sound.play("status_freeze_stun")
				end
			elseif hero and #spots > 0 then
				AcidMire.tick(layer, Fighter.ultimatePieces(hero), spots)
			end
			return
		elseif e.kind == "Wingmen" then
			local hero = views[e.source]
			if hero then
				local layer, floor, context = laterOf(hero, e.stage, e.targets)
				context.bird = e.bird
				SceneClock.run(speed, function()
					Wingmen.update(layer, floor, context)
				end)
			end
			return
		end

		local view = views[e.id or e.target]
		if not view then
			return
		end
		local id = view.info.id
		local card = cards[id]
		if e.kind == "Move" then
			local step = 1 / (BattleConfig.TICK_RATE * speed)
			Fighter.moveTo(view, position(id, e.x), step, e.toward, views[e.toward], e.closeness)
		elseif e.kind == "Hit" then
			onHit(e, view)
		elseif e.kind == "Death" then
			asked[id] = nil
			LimboStep.cancel(view.root)
			TankGround.endAura(view.root)
			UltimateCatalog.fallen(if card.mine then effects else mirrorEffects.virtual, id, view.root)
			if view.info.ascended then
				WinterProtocol.glow(view.root, nil)
				FrozenMoment.ghost(view.root, nil)
			end
			local glow = view.root:FindFirstChild("BatonGlow")
			if glow then
				glow:Destroy()
			end
			if view.root:FindFirstChild("MoltenFloor") then
				ObsidianEruption.glow(view.root, nil)
			end
			for _, rosterHero in data.roster do
				if rosterHero.id == id then
					rosterHero.fallen = true
					break
				end
			end
			if view.incoming > 0 then
				view.dying = true
			else
				finishDeath(view)
			end
		elseif e.kind == "Afterimage" then
			local art = Fighter.ultimatePieces(view)
			FrozenMoment.ghost(view.root, if e.active and not e.decoy then art.afterimage else nil)
			FrozenMoment.decoy(view.root, if e.active then e.decoy else nil)
			if not e.active then
				local trail = FighterScene.holder(effects, "VanishingDouble", 0.5)
				FighterScene.pop(trail, "Wake", art.wind, Fighter.center(view), 0, { time = 0.36 })
			end
		elseif e.kind == "AttackCharge" then
			if ultimateOf(view).kind == "WinterProtocol" then
				local art = Fighter.ultimatePieces(view)
				local flash = FighterScene.holder(effects, "BionicArm", 0.45)
				FighterScene.pop(flash, "Fist", art.fist, Fighter.center(view), 0, { time = 0.27, to = 0.87 })
				if e.remaining == 0 then
					WinterProtocol.glow(view.root, nil)
				end
			elseif ultimateOf(view).kind == "RedRoomProtocol" then
				local art = Fighter.ultimatePieces(view)
				local flash = FighterScene.holder(effects, "WidowBite", 0.45)
				FighterScene.pop(flash, "Baton", art.baton, Fighter.center(view), 0, { time = 0.28 })
				if e.remaining == 0 then
					local glow = view.root:FindFirstChild("BatonGlow")
					if glow then
						glow:Destroy()
					end
				end
			end
		elseif e.kind == "HpCost" then
			local hp, damage, quiet = e.hp, e.damage, e.quiet
			latestHp[id] = hp
			local function pay()
				if views[id] ~= view or not view.alive then
					return
				end
				local lose = if quiet then Fighter.spend else Fighter.takeHit
				lose(view, latestHp[id] or hp)
				CardMeters.health(card.hp, view.info.hp, view.info.maxHp, 0.10)
				Fx.number(effects, Fighter.center(view), Kit.withCommas(damage), coral, false)
			end
			local leap = pendingLeap
			if leap and leap.hero == view then
				table.insert(leap.heals, pay)
			else
				pay()
			end
		elseif e.kind == "Heal" then
			latestHp[id] = e.hp
			local leap = pendingLeap
			if leap and leap.kind == "Scene" then
				local hp, revived, x, strike = e.hp, e.revived, e.x, e.strike
				if revived then
					local revivals = leap.revivals or {}
					revivals[id] = x
					leap.revivals = revivals
				end
				local restoreTime = if leap.sceneKind == "TimeLoop" then 0.52 else nil
				local shown = false
				local function show()
					if shown then
						return
					end
					shown = true
					if views[id] ~= view then
						return
					end
					local current = latestHp[id] or hp
					if current > 0 and (view.alive or revived) then
						onHeal(id, if strike then math.min(hp, current) else current, revived, x, restoreTime)
					end
				end
				if strike then
					local mirrored = not isMine(leap.hero)
					local returns = leap.returnHeals or {}
					returns[strike] = { spot = spotOf(view, mirrored), show = show }
					leap.returnHeals = returns
				end
				table.insert(leap.heals, show)
			else
				onHeal(id, e.hp, e.revived, e.x)
			end
		elseif e.kind == "Energy" then
			latestEnergy[id] = e.energy
			Fighter.setEnergy(view, e.energy)
			if e.energy < BattleConfig.ENERGY_MAX then
				asked[id] = nil
			end
			if view.alive then
				CardMeters.ultimate(card.ult, e.energy, if asked[id] then "Requested" else "Duel")
			end
		elseif e.kind == "Status" then
			local now = statusNow[id] or {}
			statusNow[id] = now
			now[e.effect] = if e.active then true else nil
			local leap = pendingLeap
			if
				e.active
				and leap
				and cards[id].mine ~= isMine(leap.hero)
				and (
					(leap.sceneKind == "VenomBurst" and e.effect == "Poison")
					or (leap.sceneKind == "LightsOut" and e.effect == "Blind")
				)
			then
				local marked = leap.marked or {}
				marked[id] = true
				leap.marked = marked
			end
			if e.effect == "Taunt" and not e.active then
				TankGround.endAura(view.root)
				if view.root:FindFirstChild("MoltenFloor") then
					ObsidianEruption.glow(view.root, nil)
				end
			end
			if e.effect == "TimeStop" then
				onHold(id, e.active)
			end
			onStatus(id, e.effect, e.active)
		elseif e.kind == "Stun" then
			stunned[id] = if e.active then true else nil
			onHold(id, e.active)
		elseif e.kind == "Resist" then
			local leap = pendingLeap
			if leap then
				if table.find(leap.targets, view) then
					if not resistOnHit[id] then
						resistOnHit[id] = true
						task.delay(STATUS_WAIT_LIMIT, flushStatuses, view)
					end
					return
				elseif leap.kind == "Scene" then
					table.insert(leap.heals, function()
						if views[id] == view then
							showResist(view)
						end
					end)
					return
				end
			end
			showResist(view)
		elseif e.kind == "Barrier" then
			local amount = e.amount
			bubbleLeft[id] = amount
			local ts = teamState[card.mine]
			if e.source == nil then
				if amount <= 0 then
					Sound.play("bubble_pop")
					Fighter.popBubble(view, ts.shardArt)
					return
				end
				local function show()
					if (bubbleLeft[id] or 0) > 0 and views[id] == view then
						Fighter.setBubble(view, true, ts.shellArt)
					end
				end
				local leap = pendingLeap
				if leap and leap.kind == "Scene" then
					table.insert(leap.heals, show)
				else
					show()
				end
			elseif not e.blocked then
				popsOnHit[id] = true
			else
				local attacker = views[e.source]
				local function land()
					if views[id] ~= view then
						return
					end
					if amount <= 0 then
						Sound.play("bubble_pop")
						Fighter.popBubble(view, ts.shardArt)
					else
						Sound.play("hit_blocked")
						local direction = if attacker and Fighter.arenaX(attacker) < Fighter.arenaX(view) then -1 else 1
						Fighter.squeezeBubble(view, direction)
					end
				end
				local leap = pendingLeap
				if leap and attacker and leap.hero == attacker then
					queueContact(leap, view, land, nil, e.pass)
				else
					land()
				end
			end
		elseif e.kind == "Giant" then
			local leap = pendingLeap
			if e.active and leap and leap.kind == "Scene" and leap.hero == view then
				table.insert(leap.heals, function()
					if views[id] == view and view.alive then
						Fighter.setGiant(view, true)
					end
				end)
			else
				Fighter.setGiant(view, e.active)
			end
		elseif e.kind == "Grow" then
			if e.hp and e.maxHp then
				Fighter.setMaxHp(view, e.hp, e.maxHp)
				latestHp[id] = e.hp
				CardMeters.health(card.hp, view.info.hp, e.maxHp, 0.10)
			end
			local leap, scale = pendingLeap, e.scale
			if leap and leap.sceneKind == "GrowingPains" then
				-- When her darts get there (scene.heal).
				table.insert(leap.heals, function()
					if views[id] == view and view.alive then
						Fighter.setGrow(view, scale)
					end
				end)
			else
				Fighter.setGrow(view, scale)
			end
		elseif e.kind == "Miss" then
			local attacker = views[e.source]
			local blocked = shielded == id
			shielded = nil
			local cue = caught[e.source]
			caught[e.source] = nil
			local function miss()
				if cue then
					-- An enemy he holds took it, or it went into the door in front of the attacker.
					if cue == "ArmorHit" then
						Sound.play("hit_blocked", { volume = 0.7 })
					end
					return
				end
				local ts = teamState[card.mine]
				local direction = if attacker and Fighter.arenaX(attacker) < Fighter.arenaX(view) then -1 else 1
				local decoyAt = Fighter.decoyMiss(view, direction, ts.winkArt)
				Sound.play(if decoyAt then "hit_mirage_dodge" else "hit_miss")
				Fx.number(effects, decoyAt or Fighter.center(view), "MISS", C.White, false)
			end
			local leap = pendingLeap
			if blocked and leap and leap.kind == "Scene" and leap.hero == attacker then
				-- The ultimate's scene still plays the hit a planted shield blocked.
				queueContact(leap, view, miss, nil, e.pass)
			else
				if cue and attacker then
					Fighter.attack(attacker, ATTACK_POSE_TIME / speed)
				end
				miss()
			end
		elseif e.kind == "UltimateStart" then
			local ult = Stats.ultimateOf(view.info.defId, view.info.ascended)
			local art = Art.of(view.info.defId, view.info.ascended, view.info.skin)
			Sound.play("battle_ult_cutin", { force = true })
			SceneClock.run(speed, function()
				Fighter.ultimatePose(view, BattleConfig.ULTIMATE_PAUSE + CUT_IN_POSE_EXTRA)
				CutIn.play(cutInLayer, {
					title = ult.name,
					subtitle = Stats.displayName(view.info.defId, view.info.ascended),
					color = Skins.color(view.info.defId, view.info.skin),
					duration = BattleConfig.ULTIMATE_PAUSE,
					picture = if art then art.card.image else nil,
					pictureSize = if art then art.card.size else nil,
					fromRight = not card.mine,
					mirrored = not card.mine,
				})
			end)
		elseif e.kind == "Ultimate" then
			SceneClock.run(speed, function()
				onUltimate(id, nil, e.copied, e.hand)
			end)
		end
	end

	return {
		update = function(packet)
			time.Text = clock(packet.remaining)
			teams[1](if data.first then packet.left else packet.right)
			teams[2](if data.first then packet.right else packet.left)
			for _, e in packet.events do
				event(e)
			end
			table.clear(artLands)
			table.clear(caught)
			table.clear(finales)
			if pendingLeap then
				SceneClock.run(speed, playPendingLeap)
			end
		end,
		animate = function()
			local now = os.clock()
			for _, view in views do
				Fighter.animate(view, now)
			end
			mirrorGround.sync()
			mirrorEffects.sync()
		end,
		resize = function(x: number, y: number)
			bg.Size = at(x, y)
		end,
		-- From now on the fight goes this fast (an ultimate already playing keeps its speed).
		setSpeed = function(new: number)
			speed = new
			if paintSpeed then
				paintSpeed()
			end
		end,
		finished = function()
			ask.root.Visible = false
			-- The battle stopped: what was still going on ends, and a hidden hero is back.
			UltimateCatalog.releaseLasting(effects)
			UltimateCatalog.releaseLasting(mirrorEffects.virtual)
		end,
		cleanup = function()
			DetonatorPunch.clear(effects)
			DetonatorPunch.clear(mirrorEffects.virtual)
			TankGround.clear(ground)
			TankGround.clear(mirrorGround.virtual)
			UltimateCatalog.clearLasting(effects)
			UltimateCatalog.clearLasting(mirrorEffects.virtual)
			LimboStep.clear()
			mirrorGround.destroy()
			mirrorEffects.destroy()
		end,
	}
end

-- The stage, for the arena's fights too.
Duel.stage = arena

-- Calls `done` once both teams' pictures are on this device, or after LOAD_WAIT seconds: the server holds the fight
-- for it, past its intro (DuelSession, ArenaSession).
function Duel.whenLoaded(roster: any, done: () -> ())
	task.spawn(function()
		AssetLoader.need(BattleArt.roster(roster), BattleConfig.LOAD_WAIT)
		done()
	end)
end

local function modal(parent: Frame, name: string, title: string, size: UDim2)
	local m = Theme.modal({ parent = parent, name = name, title = title, size = size })
	m.shade.ZIndex = 70
	Theme.cardBevel(m.panel.root, Icons.Slices.Raid.Gold, 8, 0.8)
	return m
end

-- Both teams as the fight left them, side by side: the fallen darkened, and each side's HP.
local function teamPanels(body: Frame, data: any, result: any, rival: string, y: number, h: number, style: PlateStyle?)
	for i, stats in { result.mine, result.theirs } do
		local mine = i == 1
		local panel = plate(body, "Team", if mine then 0.018 else 0.512, y, 0.47, h, false, style)
		local teamColor = if mine then mint else coral
		text(panel, "Player", if mine then "YOU" else rival, teamColor, 0.045, 0.065, 0.91, 0.184)
		local j = 0
		for index, hero in data.roster do
			if ((index <= data.split) == data.first) == mine then
				local x = 0.5 - 0.11 * stats.count + 0.22 * j
				local _, img = portrait(panel, hero, x, 0.292, 0.205, 0.455)
				if hero.fallen then
					img.ImageColor3 = Color3.fromRGB(78, 78, 94)
				end
				j += 1
			end
		end
		local fill = meter(panel, teamColor, 0.79, 0.14)
		fill.setValue(stats.hp / stats.total)
		text(panel, "HP", string.format("%.1f%% HP", 100 * stats.hp / stats.total), C.White, 0.14, 0.787, 0.72, 0.135)
	end
end
Duel.teamPanels = teamPanels

local function summary(body: Frame, data: any, result: any, back: () -> ())
	local win = result.outcome == "VICTORY"
	local color = if win then mint elseif result.outcome == "DRAW" then C.GoldLight else coral
	text(body, "Outcome", result.outcome, color, 0.065, 0.065, 0.87, 0.157)
	text(body, "Reason", result.reason .. "   •   " .. clock(result.seconds), C.GoldLight, 0.05, 0.255, 0.9, 0.061)
	teamPanels(body, data, result, "@" .. data.name, 0.365, 0.384)
	button(body, "Continue", "BACK TO INFINITE", P.Summon, 0.205, 0.812, 0.59, 0.146, back)
	Sound.play(
		if win then "battle_boss_defeat" elseif result.outcome == "DRAW" then "ui_modal_open" else "battle_defeat"
	)
end

function Duel.request(userId: number)
	Sound.play("ui_click")
	Remote:FireServer("Request", userId)
end

function Duel.create(parent: Frame, onStart: () -> ())
	local prompt = modal(parent, "ChallengePrompt", "CHALLENGE", at(0.52, 0.46))
	local result = modal(parent, "DuelResult", "DUEL RESULT", at(0.588, 0.62))
	local note = text(parent, "DuelNotice", "", C.GoldLight, 0.135, 0.12, 0.73, 0.065)
	note.ZIndex = 75
	note.BackgroundColor3 = C.Ink
	note.BackgroundTransparency = 0.04
	note.Visible = false
	local stamp = 0
	local function notify(message: string)
		stamp += 1
		local n = stamp
		note.Visible = true
		note.Text = message
		task.delay(3, function()
			if n == stamp then
				note.Visible = false
			end
		end)
	end
	local shade = Kit.blankButton("DuelBackdrop", C.Ink, at(-1, -1), at(3, 3), parent)
	shade.ZIndex = 65
	shade.Visible = false
	local stage = Kit.frame("InfiniteDuel", C.Ink, at(1 / 3, 1 / 3), at(1 / 3, 1 / 3), shade)
	stage.BackgroundTransparency = 1
	stage.ZIndex = 2
	stage.ClipsDescendants = false
	local viewportScale = Vector2.new(1, 1)
	local data: any = nil
	local scene: any = nil
	local remaining: TextLabel? = nil
	PixelCanvas.onViewportScaleChanged(parent.Parent :: Frame, function(x, y)
		viewportScale = Vector2.new(x, y)
		if scene then
			scene.resize(x, y)
		end
	end)
	local function send(action: string)
		if data then
			Remote:FireServer(action, data.id)
		end
	end
	local function back()
		send("Return")
	end
	local function cancel()
		if scene then
			prompt.shade.Visible = false
		else
			send("Cancel")
		end
	end
	local function ask()
		if not scene or result.shade.Visible then
			return
		end
		local body = prompt.content
		body:ClearAllChildren()
		prompt.titleLabel.Text = "FORFEIT?"
		ResultKit.tile(
			body,
			"ForfeitWarning",
			at(0.042, 0.07),
			at(0.916, 0.45),
			Icons.Play,
			"LEAVING COUNTS AS",
			"DEFEAT",
			coral
		)
		button(body, "Forfeit", "FORFEIT", P.Leave, 0.042, 0.62, 0.43, 0.236, function()
			send("Forfeit")
		end)
		button(body, "Stay", "STAY", P.SpeedNormal, 0.528, 0.62, 0.43, 0.236, cancel)
		prompt.shade.Visible = true
	end
	local function invite()
		local body = prompt.content
		body:ClearAllChildren()
		prompt.titleLabel.Text = "CHALLENGE"
		remaining = ResultKit.invite(
			body,
			Icons.Play,
			if data.sent then "WAITING FOR" else "DUEL REQUEST FROM",
			data.display,
			data.name,
			C.GoldLight
		)
		text(body, "Rule", "INFINITE MAP  •  AUTO BATTLE", C.White, 0.05, 0.598, 0.90, 0.085)
		if data.sent then
			button(body, "Cancel", "CANCEL", P.Leave, 0.26, 0.735, 0.48, 0.2, cancel)
		else
			button(body, "Decline", "DECLINE", P.Leave, 0.035, 0.735, 0.435, 0.2, cancel)
			button(body, "Accept", "ACCEPT", P.AutoOn, 0.53, 0.735, 0.435, 0.2, function()
				send("Accept")
			end)
		end
		Sound.play("ui_modal_open")
		prompt.shade.Visible = true
	end
	prompt.closeButton.root.Activated:Connect(cancel)
	result.closeButton.root.Activated:Connect(back)
	local frames = Run.RenderStepped:Connect(function()
		if scene then
			scene.animate()
		elseif remaining and data then
			remaining.Text = clock(math.max(0, math.ceil(data.expires - workspace:GetServerTimeNow())))
		end
	end)
	local events = Remote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "Notice" then
			notify(value)
		elseif kind == "Invite" then
			note.Visible = false
			data = value
			invite()
		elseif kind == "Start" then
			onStart()
			remaining = nil
			data = value
			prompt.shade.Visible = false
			shade.Visible = true
			if scene then
				scene.cleanup()
			end
			stage:ClearAllChildren()
			scene = arena(stage, data, ask, viewportScale)
			local id = value.id
			Duel.whenLoaded(value.roster, function()
				Remote:FireServer("Loaded", id)
			end)
		elseif data and value.id == data.id then
			if kind == "Step" and scene then
				scene.update(value)
			elseif kind == "Result" and scene then
				scene.finished()
				prompt.shade.Visible = false
				result.content:ClearAllChildren()
				summary(result.content, data, value, back)
				result.shade.Visible = true
			elseif kind == "Close" then
				prompt.shade.Visible = false
				result.shade.Visible = false
				shade.Visible = false
				if scene then
					scene.cleanup()
				end
				stage:ClearAllChildren()
				scene, data, remaining = nil, nil, nil
				if value.message then
					notify(value.message)
				end
			end
		end
	end)
	parent.Destroying:Connect(function()
		if scene then
			scene.cleanup()
		end
		events:Disconnect()
		frames:Disconnect()
	end)
end

return Duel
