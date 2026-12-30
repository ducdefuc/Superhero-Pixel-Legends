--!strict
-- Grandganto on the screen (docs/BOSS_FIGHTS.md): its eye open or shut, the stare, the arms that come up out of
-- rifts for its attacks and for Arms Race, and the arm that holds a hero up in the air.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local BossKit = require(script.Parent.BossKit)
local FightKit = require(script.Parent.FightKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)

type Show = FightKit.Show
type Fighter = FightKit.Fighter

local xy = UDim2.fromScale
local back = Enum.EasingStyle.Back

local VIOLET, PINK = Color3.fromRGB(176, 60, 255), Color3.fromRGB(240, 170, 255)
local GREEN, AMBER, WHITE = Color3.fromRGB(80, 240, 90), Color3.fromRGB(255, 196, 70), Color3.new(1, 1, 1)
local RIFT = { VIOLET, PINK, GREEN }
-- Its eye, in its widths across and heights up.
local EYE = Vector2.new(-0.17, 0.56)
local FEET = Vector2.new(0.5, 1)
-- Its attack: when the arm that comes up under the hero comes down on it.
local STRIKE = 0.2
-- How far off the ground it holds a hero (in the hero's heights), and how long the throw takes.
local LIFT, THROW = 0.3, 0.28
-- Arms Race: when the rifts open, the first arm is up and the first comes down, and how far apart they are.
local OPENS, RISES, SLAMS, APART = 0.12, 0.4, 0.78, 0.13

local Grandganto = {}
Grandganto.lands = { Squeeze = 0, Throw = THROW }

-- A tear in the ground at `feet`: the upright crack on its side, `wide` canvas heights across.
local function tear(holder: Frame, piece: FX.Piece?, feet: UDim2, wide: number, delay: number, seconds: number)
	if piece == nil then
		return
	end
	FX.after(holder, delay, function()
		local label = FX.image("Tear", piece, 2, holder)
		label.Size = xy(wide * 0.3 / (16 / 9), wide)
		label.Rotation = 90
		label.Position = feet
		local size = FX.grow(label, 0.1, 1, 0.16, back)
		FX.tweenLater(seconds - 0.16, size, 0.16, { Scale = 0.05 })
		FX.after(holder, seconds, function()
			label:Destroy()
		end)
	end)
end

-- ---- The eye ----

local function gaze(show: Show, open: boolean)
	show.boss.shut = not open
	local glow = show.keep.gaze
	if glow then
		glow.Visible = open
	end
end

-- In its second part the eye stays shut, and it only breathes.
local function sleep(show: Show)
	local sprite = show.boss.sprite
	if sprite then
		local size = sprite.Size
		FX.sway(sprite, 1.1, { Size = xy(size.X.Scale * 1.02, size.Y.Scale * 0.965) })
	end
end

function Grandganto.begin(show: Show)
	local rider = FightKit.rider(show.front, "Gaze", 5, show.boss)
	local glint = FX.image("Glint", FightKit.scaled(show.pieces.glint, 0.75), 5, rider)
	glint.Position = FightKit.inside(show.boss, EYE)
	glint.ImageColor3 = AMBER
	glint.ImageTransparency = 0.25
	FX.sway(glint, 0.7, { ImageTransparency = 0.75, Rotation = 45 })
	show.keep.gaze = rider
	gaze(show, show.part == 1 and show.staged.up)
	if show.part == 2 then
		sleep(show)
		local held = show.host.fighters[show.staged.held[1]]
		if held then
			Grandganto.grab(show, held, true)
		end
	end
end

-- A hero used its ultimate in front of the open eye.
local function stare(show: Show, hero: Fighter)
	local h = FightKit.over(show, "Stare", 0.8)
	local from, to = FightKit.on(show.boss, EYE), View.center(hero)
	FX.pop(h, "Eye", FightKit.scaled(show.pieces.glint, 0.8), from, 0, { from = 0.4, to = 1.3, time = 0.5, zIndex = 6 })
	for n, look in { { color = AMBER, tall = 0.02 }, { color = WHITE, tall = 0.007 } } do
		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.BorderSizePixel = 0
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.BackgroundColor3 = look.color
		ray.BackgroundTransparency = if n == 1 then 0.35 else 0
		ray.Position = FX.lerp(from, to, 0.5)
		ray.Size = xy(FX.length(h, from, to), look.tall)
		ray.Rotation = FX.angle(h, from, to)
		ray.ZIndex = 4 + n
		ray.Parent = h
		FX.tween(ray, 0.3, { Size = xy(ray.Size.X.Scale, 0), BackgroundTransparency = 1 }, nil, nil, 0.12)
	end
	FX.pop(h, "Struck", FightKit.scaled(show.pieces.crack, 0.8), to, 0.04, { time = 0.5, zIndex = 6 })
	BossKit.burst(h, to, 0.13, { AMBER, WHITE }, 10)
	Sound.play("status_freeze_stun", { pitch = 0.8, force = true })
end

-- ---- Its attack ----

-- An arm comes up behind the hero and slams down on it. The hit lands after Grandganto.STRIKE.
Grandganto.STRIKE = STRIKE
function Grandganto.strike(show: Show, hero: Fighter)
	local h = FightKit.over(show, "Strike", 0.8)
	local floor = FightKit.floor(show, "StrikeFloor", 0.8)
	local feet = View.feet(hero)
	tear(floor, show.pieces.crack, feet, 0.16, 0, 0.6)
	local art = View.effect(show.boss)
	if not art then
		return
	end
	local scale = hero.height * 1.05 / art.size.Y.Scale
	FX.after(h, 0.06, function()
		local arm = FightKit.left("Arm", art, scale, 5, h)
		arm.AnchorPoint = FEET
		arm.Position = feet + xy(0.012, 0.012)
		arm.Rotation = 26
		FX.grow(arm, 0.3, 1, 0.12)
		FX.tween(arm, STRIKE - 0.06, { Rotation = -6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.fade(arm, 0.16, 0.3)
	end)
end

-- ---- Arms Race ----

function Grandganto.play(scene: FX.Scene, cast: BossKit.Cast)
	local p = scene.pieces
	local count = #scene.targets
	local last = SLAMS + APART * (count - 1)
	local h = FX.holder(scene.effectLayer, "ArmsRace", last + 1.2)
	local floor = FX.holder(scene.groundLayer, "ArmsRaceFloor", last + 1.2)
	scene.holdPose(last + 0.4)
	BossKit.wash(floor, Color3.fromRGB(20, 4, 34), 0.78, last + 0.2)

	local eye = FX.on(scene.hero, EYE)
	FX.pop(h, "Eye", FightKit.scaled(p.glint, 1.8), eye, 0, { from = 0.2, to = 1.7, time = 0.55, zIndex = 6 })
	BossKit.burst(h, eye, 0.2, RIFT, 14)

	-- The big one opens behind the team, and all of its arms stand up in it.
	local middle = FX.middleFeet(scene)
	tear(floor, p.crack, middle, 0.62, OPENS, last + 0.3)
	FX.rise(
		floor,
		"Six",
		p.six,
		middle + xy(0, -0.02),
		OPENS + 0.1,
		{ rise = 0.3, hold = last - 0.35, sink = 0.25 },
		3,
		if cast.awakened then 0.95 else 0.82
	)
	BossKit.embers(floor, middle, Vector2.new(0.3, 0.12), 26, RIFT, 0.2)

	local struck = false
	for index, spot in scene.targets do
		local wait = APART * (index - 1)
		local feet = spot.feet
		tear(floor, p.crack, feet, 0.24, OPENS + 0.06 * index, last + 0.35)
		-- Up it comes, next to the hero...
		FX.rise(
			h,
			"Arm",
			if index % 2 == 0 then p.pair else p.arm,
			feet + xy(if index % 2 == 0 then 0 else 0.028, 0.01),
			RISES + wait * 0.6,
			{ rise = 0.16, hold = SLAMS - RISES + wait * 0.4 - 0.18, sink = 0.08 },
			4,
			spot.height * 1.5 / p.arm.size.Y.Scale
		)
		-- ...and down.
		FX.after(h, SLAMS + wait, function()
			local at = BossKit.center(spot)
			local ground = at + xy(0, spot.height / 2)
			FX.pop(h, "Pound", FightKit.scaled(p.pound, spot.height * 1.55 / p.pound.size.Y.Scale), ground, 0, {
				from = 1.25,
				to = 1,
				time = 0.42,
				zIndex = 6,
				anchor = FEET,
			})
			FX.pop(h, "Burst", FightKit.scaled(p.burst, 0.62), ground, 0, { time = 0.36, zIndex = 7, anchor = FEET })
			BossKit.burst(h, at, 0.18, RIFT, 14)
			FightKit.land(scene, index)
			scene.knockBack(index, 0.16)
			if not struck then
				struck = true
				scene.impact(at)
			elseif scene.shake then
				scene.shake(0.9)
			end
		end)
	end
end

-- ---- Come Closer ----

function Grandganto.grab(show: Show, hero: Fighter, already: boolean?)
	local spot = FightKit.spot(hero)
	local root = hero.root
	local scale = hero.height * 1.5 / show.pieces.pair.size.Y.Scale
	local arms = FX.pin(spot, "Arms", show.pieces.pair, scale, Vector2.new(0, 0.66), 0)
	local coil = FX.pin(
		spot,
		"Coil",
		show.pieces.curl,
		hero.height * 0.62 / show.pieces.curl.size.Y.Scale,
		Vector2.new(0, 0.42 + LIFT),
		4
	)
	if not arms or not coil then
		return
	end
	local count = FightKit.words(root, "Grip", xy(0.5, -0.62), 0.001, WHITE)
	count.Size = xy(1.2, 0.34)
	count.Text = tostring(show.staged.count)
	show.keep.held = hero
	show.keep.grip = count
	FightKit.hold(hero, xy(0, -LIFT * hero.height), if already then 0 else 0.22, back)
	if already then
		return
	end
	FX.grow(arms, 0.2, 1, 0.24, back)
	FX.grow(coil, 2, 1, 0.24)
	tear(FightKit.floor(show, "Grab", 1), show.pieces.crack, root.Position, 0.3, 0, 0.9)
	BossKit.burst(FightKit.over(show, "GrabBurst", 0.6), View.center(hero), 0.2, RIFT, 14)
	FightKit.shout(show, "COME CLOSER", GREEN, 1.1)
	View.attack(show.boss, 0.5)
	Sound.play("ult_organic_erupt", { force = true })
end

-- The arm is gone, whichever way.
local function release(show: Show, seconds: number)
	local hero = show.keep.held :: Fighter?
	show.keep.held = nil
	local grip = show.keep.grip
	show.keep.grip = nil
	if grip then
		grip:Destroy()
	end
	if hero and hero.root.Parent then
		local spot = FightKit.spot(hero)
		FX.unpin(spot, "Arms", seconds)
		FX.unpin(spot, "Coil", seconds)
	end
end

local function throw(show: Show, hero: Fighter)
	release(show, 0.12)
	FightKit.hold(hero, xy(0, -(LIFT + 0.9) * hero.height), THROW * 0.55)
	FX.after(show.front, THROW * 0.6, function()
		FightKit.letGo(hero, THROW * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(show.front, THROW, function()
		local feet = View.feet(hero)
		local h = FightKit.over(show, "Thrown", 0.8)
		FX.pop(h, "Burst", FightKit.scaled(show.pieces.burst, 0.75), feet, 0, { time = 0.4, zIndex = 6, anchor = FEET })
		BossKit.burst(h, feet, 0.24, RIFT, 18)
		show.host.shake(1.2)
		Sound.play("ult_seismic_slam", { force = true })
	end)
end

function Grandganto.cue(show: Show, what: string, group: { Fighter }, _name: string?)
	local hero = group[1]
	if what == "Part" then
		gaze(show, false)
		FightKit.roar(show, FightKit.scaled(show.pieces.fan, 0.9), RIFT)
		Sound.play("ult_ape_roar", { pitch = 0.75, force = true })
		local floor = FightKit.floor(show, "Rise", 1.8)
		local feet = View.feet(show.boss)
		tear(floor, show.pieces.crack, feet, 0.7, 0, 1.6)
		FX.rise(floor, "Six", show.pieces.six, feet, 0.12, { rise = 0.25, hold = 0.8, sink = 0.3 }, 3, 0.8)
		sleep(show)
	elseif what == "Blink" then
		gaze(show, false)
		FightKit.shout(show, "IT BLINKS!", GREEN, 1.1)
		Sound.play("ult_bubble_bloop", { pitch = 0.8 })
	elseif what == "Open" then
		gaze(show, true)
		local h = FightKit.over(show, "Open", 0.6)
		local eye = FightKit.on(show.boss, EYE)
		FX.pop(
			h,
			"Eye",
			FightKit.scaled(show.pieces.glint, 1.4),
			eye,
			0,
			{ from = 0.2, to = 1.4, time = 0.45, zIndex = 6 }
		)
		Sound.play("atk_mystic_cast", { pitch = 0.7 })
	elseif not hero then
		return
	elseif what == "Stare" then
		stare(show, hero)
	elseif what == "Grab" then
		Grandganto.grab(show, hero)
	elseif what == "Slip" then
		local h = FightKit.over(show, "Slip", 0.8)
		local swing = FightKit.left("Swing", show.pieces.swing, 0.5, 5, h)
		local at = View.center(hero)
		swing.Position = at + xy(0.06, 0)
		FX.tween(swing, 0.3, { Position = at - xy(0.05, 0.02), Rotation = -20 })
		FX.fade(swing, 0.15, 0.2)
		FX.say(h, "SLIPPED!", at - xy(0, hero.height * 0.75), 0.034, WHITE, 0.1, 0.6)
		Sound.play("hit_miss")
	elseif what == "Squeeze" then
		local spot = FightKit.spot(hero)
		FX.reshape(spot, 0.08, { wide = 0.78, tall = 1.1 })
		FX.after(show.front, 0.12, function()
			FX.reshape(spot, 0.16, {}, back)
		end)
		local h = FightKit.over(show, "Squeeze", 0.5)
		BossKit.burst(h, View.center(hero), 0.11, RIFT, 8)
		Sound.play("atk_elastic_whip", { volume = 0.6, pitch = 0.75 })
	elseif what == "Throw" then
		throw(show, hero)
	elseif what == "Loose" then
		release(show, 0.2)
		if hero.root.Parent then
			FightKit.letGo(hero, 0.24, Enum.EasingStyle.Bounce)
			if hero.alive then
				local h = FightKit.over(show, "Loose", 0.9)
				FX.say(h, "FREE!", View.center(hero) - xy(0, hero.height * 0.95), 0.036, GREEN, 0, 0.8)
				Sound.play("ult_elastic_boing")
			end
		end
	end
end

function Grandganto.state(show: Show, before: FightKit.Staged, _partBefore: number)
	gaze(show, show.part == 1 and show.staged.up)
	local grip = show.keep.grip
	if grip and show.staged.count ~= before.count then
		grip.Text = tostring(show.staged.count)
		if show.staged.count < before.count then
			FightKit.kick(grip, 1.5, 0.14)
		end
	end
end

function Grandganto.label(show: Show): string
	if show.part == 1 then
		return if show.staged.up then "STARING" else "BLINKING"
	elseif #show.staged.held > 0 then
		return `{show.staged.count} HITS TO FREE`
	end
	return string.upper(BossFights.byId.GrandgantoBoss.twistName)
end

function Grandganto.clear(show: Show)
	local hero = show.keep.held :: Fighter?
	if hero then
		release(show, 0.1)
		FightKit.letGo(hero, 0.2)
	end
end

return Grandganto
