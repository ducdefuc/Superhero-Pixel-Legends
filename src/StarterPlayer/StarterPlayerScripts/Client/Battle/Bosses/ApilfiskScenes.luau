--!strict
-- Apilfisk on the screen (docs/BOSS_FIGHTS.md): its hide, shut or burst open by a critical hit, Morning Breath,
-- and the hero it swallows, who fights on from its belly.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local BossKit = require(script.Parent.BossKit)
local FightKit = require(script.Parent.FightKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)

type Show = FightKit.Show
type Fighter = FightKit.Fighter

local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local back = Enum.EasingStyle.Back

local CYAN, VIOLET, WHITE = Color3.fromRGB(90, 230, 255), Color3.fromRGB(200, 60, 255), Color3.new(1, 1, 1)
local PLASMA = { CYAN, VIOLET, WHITE }
-- What it looks like while its hide is open.
local RAW = Color3.fromRGB(255, 170, 235)
-- Its mouth, and where a swallowed hero is, in its widths across and heights up.
local MOUTH, BELLY = Vector2.new(-0.24, 0.43), Vector2.new(0.14, 0.4)
-- How long a hero takes to go in, and to come out again.
local GULP, SPAT = 0.36, 0.42
-- Morning Breath: when it leaves its mouth, and how long it takes over the team.
local BREATHES, CROSSES = 0.62, 0.62

local Apilfisk = {}
Apilfisk.lands = { Digest = 0 }

local function bulge(show: Show, wide: number, tall: number)
	local spot = FightKit.spot(show.boss)
	FX.reshape(spot, 0.08, { wide = wide, tall = tall })
	FX.after(show.front, 0.1, function()
		if show.boss.alive then
			FX.reshape(spot, 0.2, {}, back)
		end
	end)
end

-- ---- The hide ----

local function hide(show: Show, shut: boolean)
	View.setTint(show.boss, if shut then nil else RAW)
end

-- ---- Swallowed Whole ----

-- A copy of the hero that goes from `from` to `to`, shrinking or growing on the way.
local function fly(
	show: Show,
	hero: Fighter,
	from: UDim2,
	to: UDim2,
	seconds: number,
	sizes: { number },
	rise: number,
	done: () -> ()
)
	local pose = View.poseImage(hero, "Idle")
	local h = FightKit.over(show, "Swallowed", seconds + 0.1)
	if not pose then
		FX.after(show.front, seconds, done)
		return
	end
	local flyer = FX.flyer(h, pose, from)
	flyer.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	-- (A pose's cell is bigger than the hero in it.)
	local art = hero.art
	local fit = if art then hero.height * SpriteSheets.canvasPixels / art.bodySize.Y else 1
	FX.travel(h, seconds, function(t)
		if not flyer.frame.Parent then
			return
		end
		local size = fit * (sizes[1] + (sizes[2] - sizes[1]) * t * t)
		flyer.frame.Size = xy(pose.size.X.Scale * size, pose.size.Y.Scale * size)
		flyer.frame.Position = FX.lerp(from, to, t) - xy(0, rise * math.sin(math.pi * t))
		flyer.frame.Rotation = (if rise > 0 then -360 else 200) * t
	end)
	FX.after(show.front, seconds, done)
end

-- It's in there: out of sight, and what happens to it shows at the belly.
local function putIn(show: Show, hero: Fighter)
	if hero.held then
		View.hold(hero, nil)
	end
	hero.root.Visible = false
	-- (It can still be on its way home from a dash.)
	local function place()
		local at = FightKit.on(show.boss, BELLY) + xy(0, hero.height / 2)
		hero.held = {
			shift = at - hero.root.Position,
			barHome = if hero.held then hero.held.barHome else hero.overhead.Position,
			z = hero.root.ZIndex,
		}
	end
	place()
	show.keep.moved = hero.root:GetPropertyChangedSignal("Position"):Connect(place)
	show.keep.inside = hero
end

local function belly(show: Show, hero: Fighter)
	local old = show.keep.belly
	if old then
		old:Destroy()
	end
	local rider = FightKit.rider(show.front, "Belly", 6, show.boss)
	show.keep.belly = rider
	local at = FightKit.inside(show.boss, BELLY)
	local orb = FX.image("Orb", BossKit.sized(show.pieces.orb, 0.125), 1, rider)
	orb.Position = at
	orb.ImageTransparency = 0.15
	FX.tween(orb, 6, { Rotation = 720 }, linear)
	local art = hero.art
	local face = if art then View.imageArt(art.icon, 1) else nil
	if face then
		local icon = FX.image("Face", BossKit.sized(face, 0.074), 2, rider)
		icon.Position = at
		FX.sway(icon, 0.3, { Rotation = 14 })
	end
	FX.grow(orb, 0.2, 1, 0.25, back)
end

-- Its own place again. (It stays out of sight until it lands, if it's spat out.)
local function takeOut(show: Show): Fighter?
	local hero = show.keep.inside :: Fighter?
	show.keep.inside = nil
	local round = show.keep.belly
	show.keep.belly = nil
	if round then
		round:Destroy()
	end
	local moved = show.keep.moved
	show.keep.moved = nil
	if moved then
		moved:Disconnect()
	end
	if hero then
		hero.held = nil
	end
	return hero
end

local function shown(hero: Fighter)
	if hero.root.Parent then
		hero.root.Visible = true
	end
end

local function swallow(show: Show, hero: Fighter)
	local from = View.center(hero)
	local mouth = FightKit.on(show.boss, MOUTH)
	View.ultimatePose(show.boss, GULP + 0.2)
	local h = FightKit.over(show, "Lash", 0.8)
	local tongue = FX.stretch(h, "Tongue", show.pieces.lash, mouth, from, 0.6, 4)
	FX.fade(tongue, 0.14, GULP * 0.6)
	BossKit.burst(h, from, 0.16, PLASMA, 12)
	Sound.play("atk_elastic_whip", { pitch = 0.7, force = true })
	putIn(show, hero)
	fly(show, hero, from, mouth, GULP, { 1, 0.35 }, 0, function()
		if show.keep.inside == hero then
			belly(show, hero)
		end
		bulge(show, 1.16, 0.94)
		FightKit.shout(show, "GULP!", CYAN)
		Sound.play("ult_bubble_bloop", { pitch = 0.6, force = true })
	end)
end

local function spit(show: Show, hero: Fighter)
	if show.keep.inside ~= hero then
		return
	end
	takeOut(show)
	local mouth = FightKit.on(show.boss, MOUTH)
	local home = View.center(hero)
	View.ultimatePose(show.boss, 0.5)
	bulge(show, 0.9, 1.08)
	local h = FightKit.over(show, "Spit", 0.8)
	FX.pop(h, "Spray", FightKit.scaled(show.pieces.fan, 0.7), mouth, 0, { time = 0.4, zIndex = 5 })
	FightKit.shout(show, "PTOOEY!", VIOLET)
	Sound.play("ult_organic_erupt", { pitch = 1.2, force = true })
	fly(show, hero, mouth, home, SPAT, { 0.35, 1 }, 0.2, function()
		shown(hero)
		if hero.root.Parent and hero.alive then
			local dust = FightKit.over(show, "Landed", 0.5)
			BossKit.burst(dust, View.feet(hero), 0.14, PLASMA, 10)
		end
	end)
end

-- Whether what this hero does comes from the inside, and what such a hit looks like.
function Apilfisk.inside(show: Show, hero: Fighter): boolean
	return show.keep.inside == hero
end
function Apilfisk.kick(show: Show)
	local h = FightKit.over(show, "Kick", 0.5)
	local at = FightKit.on(show.boss, BELLY)
	FX.pop(h, "Kick", FightKit.scaled(show.pieces.burst, 0.5), at, 0, { time = 0.32, zIndex = 7 })
	bulge(show, 1.08, 1.02)
	Sound.play("atk_heavy_punch", { volume = 0.8, pitch = 0.75 })
end

-- ---- The fight ----

function Apilfisk.begin(show: Show)
	hide(show, show.staged.up)
	local held = show.host.fighters[show.staged.held[1]]
	if held then
		putIn(show, held)
		belly(show, held)
	end
end

function Apilfisk.cue(show: Show, what: string, group: { Fighter }, _name: string?)
	local hero = group[1]
	if what == "Part" then
		FightKit.roar(show, FightKit.scaled(show.pieces.fan, 1.1), PLASMA)
		Sound.play("ult_ape_roar", { pitch = 0.6, force = true })
	elseif what == "HideOpen" then
		hide(show, false)
		local h = FightKit.over(show, "Hide", 0.7)
		local at = View.center(show.boss)
		FX.pop(
			h,
			"Crack",
			FightKit.scaled(show.pieces.fan, 0.9),
			at,
			0,
			{ from = 0.3, to = 1.3, time = 0.4, zIndex = 6 }
		)
		FightKit.shout(show, "HIDE OPEN!", RAW)
		Sound.play("atk_shield_clang", { pitch = 0.7 })
	elseif what == "HideShut" then
		hide(show, true)
		Sound.play("ult_arm_lock", { volume = 0.5 })
	elseif not hero then
		return
	elseif what == "Swallow" then
		swallow(show, hero)
	elseif what == "Digest" then
		local h = FightKit.over(show, "Digest", 1)
		BossKit.embers(h, FightKit.on(show.boss, BELLY), Vector2.new(0.05, 0.03), 7, { CYAN, VIOLET }, 0)
		Sound.play("status_dot_tick")
	elseif what == "Spit" then
		spit(show, hero)
	end
end

function Apilfisk.state(show: Show, _before: FightKit.Staged, _partBefore: number)
	local hero = show.keep.inside :: Fighter?
	if hero and not table.find(show.staged.held, hero.info.id) then
		-- It fell in there.
		takeOut(show)
		shown(hero)
	end
end

function Apilfisk.label(show: Show): string
	if #show.staged.held > 0 then
		return "HERO INSIDE"
	elseif not show.staged.up then
		return "HIDE OPEN"
	elseif show.part == 2 then
		return string.upper(BossFights.byId.ApilfiskBoss.twistName)
	end
	return "THICK HIDE"
end

function Apilfisk.clear(show: Show)
	View.setTint(show.boss, nil)
	local hero = takeOut(show)
	if hero then
		shown(hero)
	end
end

-- ---- Morning Breath ----

function Apilfisk.play(scene: FX.Scene, cast: BossKit.Cast)
	local p = scene.pieces
	local life = BREATHES + CROSSES + 0.9
	local h = FX.holder(scene.effectLayer, "MorningBreath", life)
	local floor = FX.holder(scene.groundLayer, "MorningBreathFloor", life)
	scene.holdPose(BREATHES + CROSSES)
	BossKit.wash(floor, Color3.fromRGB(16, 4, 40), 0.8, BREATHES + CROSSES)

	-- It breathes in: everything loose goes to its mouth.
	local mouth = FX.on(scene.hero, Vector2.new(-0.16, 0.46))
	BossKit.hold(
		h,
		"Vortex",
		BossKit.sized(p.vortex, 0.21),
		mouth,
		0,
		BREATHES + 0.14,
		{ from = 0.1, spin = -420, zIndex = 4 }
	)
	BossKit.hold(
		h,
		"Orb",
		BossKit.sized(p.orb, 0.1),
		mouth,
		0.1,
		BREATHES + 0.04,
		{ from = 0.1, spin = 540, zIndex = 5 }
	)
	for n = 1, 22 do
		local angle = n * 2.4
		local from = mouth + xy(math.cos(angle) * 0.2 - 0.1, math.sin(angle) * 0.3)
		FX.after(h, (n % 8) * 0.055, function()
			local mote = BossKit.pixel(h, from, 0.009, PLASMA[n % #PLASMA + 1], 5)
			FX.tween(mote, 0.24, { Position = mouth }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.after(h, 0.25, function()
				mote:Destroy()
			end)
		end)
	end

	local struck = false
	local tall = if cast.awakened then 0.6 else 0.52
	local look = { delay = BREATHES, seconds = CROSSES, small = 0.14, tall = tall, zIndex = 5, reach = 0.02 }
	FightKit.sweep(scene, h, p.breath, mouth, look, function(index, at)
		FX.pop(h, "Burst", FightKit.scaled(p.burst, 0.62), at, 0, { from = 0.3, to = 1.15, time = 0.4, zIndex = 7 })
		FX.pop(floor, "Splash", FightKit.scaled(p.eruption, 0.42), scene.targets[index].feet, 0, {
			time = 0.5,
			zIndex = 3,
			anchor = Vector2.new(0.5, 1),
		})
		FightKit.land(scene, index)
		scene.knockBack(index, 0.18)
		if not struck then
			struck = true
			scene.impact(at)
		end
		-- The energy it ate goes back with it.
		for n = 1, 4 do
			local spark = BossKit.pixel(h, at + xy(0.008 * (n - 2), 0.02 * (n % 2)), 0.011, CYAN, 8)
			FX.after(h, 0.14 + n * 0.05, function()
				FX.tween(spark, 0.34, { Position = mouth }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FX.after(h, 0.35, function()
					spark:Destroy()
				end)
			end)
		end
	end)
	FightKit.sweep(
		scene,
		h,
		p.wave,
		mouth,
		{ delay = BREATHES + 0.12, seconds = CROSSES, small = 0.1, tall = tall * 0.6, zIndex = 4, reach = 0 }
	)
end

return Apilfisk
