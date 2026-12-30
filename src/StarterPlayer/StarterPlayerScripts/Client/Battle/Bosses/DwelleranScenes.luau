--!strict
-- Dwelleran on the screen (docs/BOSS_FIGHTS.md): the pieces of soul it bit off, floating over its back in their
-- heroes' colors, Dinner Is Served, and the dark of its second part that every ultimate lights up for a while.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local BossKit = require(script.Parent.BossKit)
local FightKit = require(script.Parent.FightKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local ASPECT = require(script.Parent.Parent.BattleLayout).ASPECT
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)

type Show = FightKit.Show
type Fighter = FightKit.Fighter
type Soul = { id: number, frame: Frame }

local KIT = BossFights.KITS.DwelleranBoss
local xy = UDim2.fromScale
local linear = Enum.EasingStyle.Linear
local back = Enum.EasingStyle.Back

local GOLD, ORANGE, VIOLET = Color3.fromRGB(255, 220, 130), Color3.fromRGB(255, 130, 40), Color3.fromRGB(180, 50, 230)
local WHITE, NIGHT = Color3.new(1, 1, 1), Color3.fromRGB(6, 2, 14)
local BITES = { GOLD, ORANGE, VIOLET }
-- How long a piece of soul flies, and how far from its middle they float (canvas heights).
local FLIES, REACH = 0.42, 0.19
-- How dark it gets behind the fighters, and over them.
local BEHIND, OVER = 0.18, 0.56
-- Its eyes in the dark, in its widths across and heights up.
local EYES = { Vector2.new(-0.36, 0.62), Vector2.new(-0.3, 0.63) }
-- Dinner Is Served: when the first jaws are there, how far apart they are, and how long they take to shut.
local COMES, APART, BITE = 0.55, 0.13, 0.22

local Dwelleran = {}
Dwelleran.lands = {} :: { [string]: number }

-- ---- Soul Food ----

local function diamond(parent: Instance, color: Color3, tall: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Soul"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = xy(tall / ASPECT, tall)
	frame.Rotation = 45
	frame.ZIndex = 6
	frame.Parent = parent
	local rim = Instance.new("UIStroke")
	rim.Color = WHITE
	rim.Thickness = 2
	rim.Parent = frame
	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = FightKit.MIDDLE
	core.Size = xy(0.4, 0.4)
	core.BackgroundColor3 = WHITE
	core.BorderSizePixel = 0
	core.ZIndex = 7
	core.Parent = frame
	return frame
end

-- Where piece `n` floats, from its middle: an arc over its back.
local function place(n: number): UDim2
	local angle = math.rad(-90 + (n - (KIT.SOULS + 1) / 2) * 23)
	return xy(math.cos(angle) * REACH / ASPECT, math.sin(angle) * REACH - 0.02)
end

local function soulColor(show: Show, id: number): Color3
	local hero = show.host.fighters[id]
	return if hero then hero.color else WHITE
end

-- One flies from `from` to `to`, a trail of light behind it.
local function drift(show: Show, color: Color3, from: UDim2, to: () -> UDim2, delay: number, done: (() -> ())?)
	local h = FightKit.over(show, "Soul", delay + FLIES + 0.4)
	FX.after(h, delay, function()
		local piece = diamond(h, color, 0.03)
		local last = 0
		FX.travel(h, FLIES, function(t)
			if not piece.Parent then
				return
			end
			local s = t * t * (3 - 2 * t)
			piece.Position = FX.lerp(from, to(), s) - xy(0, 0.13 * math.sin(math.pi * s))
			piece.Rotation = 45 + 360 * s
			if t - last > 0.12 then
				last = t
				local spark = BossKit.pixel(h, piece.Position, 0.01, color, 5)
				FX.tween(spark, 0.3, { BackgroundTransparency = 1 }, linear)
			end
			if t >= 1 then
				piece:Destroy()
			end
		end)
	end)
	if done then
		FX.after(show.front, delay + FLIES, done)
	end
end

-- Brings the pieces over its back to what it holds now.
local function showSouls(show: Show, fresh: boolean)
	local souls: { Soul } = show.keep.souls
	for _, soul in souls do
		soul.frame:Destroy()
	end
	table.clear(souls)
	for n, id in show.staged.held do
		local frame = diamond(show.keep.halo, soulColor(show, id), 0.027)
		local at = FightKit.MIDDLE + place(n)
		frame.Position = at
		FX.sway(frame, 0.8 + n * 0.11, { Position = at - xy(0, 0.012) })
		souls[n] = { id = id, frame = frame }
		if fresh and n == #show.staged.held then
			-- The new one is on its way from its hero.
			frame.Visible = false
			FX.after(frame, FLIES, function()
				frame.Visible = true
				FX.grow(frame, 1.8, 1, 0.2, back)
			end)
		end
	end
end

local function soulSpot(show: Show, n: number): UDim2
	return View.center(show.boss) + place(n)
end

-- ---- After Dark ----

local function dark(show: Show, on: boolean, seconds: number)
	local before = show.keep.dark
	show.keep.dark = on
	FX.tween(show.keep.night, seconds, { BackgroundTransparency = if on then BEHIND else 1 })
	FX.tween(show.keep.veil, seconds, { BackgroundTransparency = if on then OVER else 1 })
	show.keep.eyes.Visible = on
	if before ~= on then
		View.setDark(show.boss, on)
	end
end

local function lightUp(show: Show, hero: Fighter?)
	dark(show, false, 0.12)
	local h = FightKit.over(show, "Light", 0.8)
	local flash = FX.shade(h, WHITE)
	flash.ZIndex = 9
	flash.BackgroundTransparency = 0.35
	FX.tween(flash, 0.4, { BackgroundTransparency = 1 })
	if hero then
		BossKit.burst(h, View.center(hero), 0.3, { WHITE, GOLD }, 20)
	end
	Sound.play("atk_elemental_cast", { pitch = 1.3, force = true })
end

function Dwelleran.begin(show: Show)
	local night = FX.shade(show.back, NIGHT)
	night.ZIndex = 0
	local veil = FX.shade(show.front, NIGHT)
	veil.ZIndex = 0
	local eyes = FightKit.rider(show.front, "Eyes", 3, show.boss)
	for _, at in EYES do
		local eye = BossKit.pixel(eyes, FightKit.inside(show.boss, at), 0.011, ORANGE, 3)
		eye.Rotation = 20
		FX.sway(eye, 0.6, { BackgroundColor3 = Color3.fromRGB(255, 40, 40) })
	end
	show.keep.night, show.keep.veil, show.keep.eyes = night, veil, eyes
	show.keep.halo = FightKit.rider(show.front, "Souls", 6, show.boss)
	show.keep.souls = {}
	show.keep.dark = false
	showSouls(show, false)
	dark(show, show.part == 2 and show.staged.up, 0)
end

function Dwelleran.cue(show: Show, what: string, group: { Fighter }, _name: string?)
	local hero = group[1]
	if what == "Part" then
		FightKit.roar(show, FightKit.scaled(show.pieces.fan, 1.1), BITES)
		Sound.play("ult_ape_roar", { pitch = 0.65, force = true })
		Sound.play("battle_boss_cutin", { volume = 0.6, force = true })
	elseif what == "Bite" and hero then
		local h = FightKit.over(show, "Bite", 0.7)
		local at = View.center(hero)
		local claws = FightKit.left("Claws", show.pieces.claws, 0.62, 6, h)
		claws.Position = at
		FX.grow(claws, 0.5, 1.1, 0.14, back)
		FX.fade(claws, 0.16, 0.2)
		FX.say(h, "SOUL BITTEN!", at - xy(0, hero.height * 0.72), 0.032, VIOLET, 0.05, 0.6)
		drift(show, hero.color, at, function()
			return soulSpot(show, math.min(KIT.SOULS, #show.staged.held))
		end, 0)
		Sound.play("atk_claw_rake", { pitch = 0.8, force = true })
		Sound.play("atk_mystic_cast", { volume = 0.5, pitch = 0.7 })
	elseif what == "SoulsBack" then
		for n, owner in group do
			drift(
				show,
				owner.color,
				soulSpot(show, n),
				function()
					return View.center(owner)
				end,
				0.07 * (n - 1),
				function()
					if owner.root.Parent and owner.alive then
						local h = FightKit.over(show, "Whole", 0.5)
						BossKit.burst(h, View.center(owner), 0.13, { owner.color, WHITE }, 10)
						Sound.play("atk_mystic_cast", { volume = 0.5, pitch = 1.3 })
					end
				end
			)
		end
	elseif what == "Light" then
		lightUp(show, hero)
	elseif what == "Dark" then
		dark(show, true, 0.5)
		Sound.play("ult_psychic_wave", { volume = 0.6, pitch = 0.6 })
	end
end

function Dwelleran.state(show: Show, before: FightKit.Staged, partBefore: number)
	if #show.staged.held ~= #before.held or show.part ~= partBefore then
		showSouls(show, #show.staged.held > #before.held)
	end
	local on = show.part == 2 and show.staged.up
	if on ~= show.keep.dark then
		dark(show, on, if show.part ~= partBefore then 1 else 0.4)
	end
end

function Dwelleran.label(show: Show): string
	if show.part == 2 then
		return if show.staged.up then "AFTER DARK" else "LIT UP"
	end
	return `SOULS {show.staged.count}/{KIT.SOULS}`
end

function Dwelleran.clear(show: Show)
	if show.keep.halo then
		show.staged.held = {}
		showSouls(show, false)
		dark(show, false, 0.4)
	end
end

-- ---- Dinner Is Served ----

function Dwelleran.play(scene: FX.Scene, cast: BossKit.Cast)
	local p = scene.pieces
	local count = #scene.targets
	local last = COMES + APART * (count - 1) + BITE
	local h = FX.holder(scene.effectLayer, "DinnerIsServed", last + 1.1)
	local floor = FX.holder(scene.groundLayer, "DinnerFloor", last + 1.1)
	scene.holdPose(last + 0.3)
	BossKit.wash(floor, NIGHT, 0.86, last + 0.1)

	-- A mouth as wide as the whole team opens in the dark behind it, wider for each piece of soul.
	local middle = FX.middle(scene.targets)
	local size = 0.62 + 0.03 * cast.count
	local maw = FX.image("Maw", BossKit.sized(p.maw, size), 3, floor)
	maw.Position = middle + xy(0.02, 0)
	maw.Rotation = 180
	maw.ImageTransparency = 1
	FX.tween(maw, 0.45, { ImageTransparency = 0.25 })
	FX.grow(maw, 0.55, 1, COMES + 0.1)
	FX.tweenLater(last - 0.05, maw, 0.3, { ImageTransparency = 1 })
	BossKit.hold(
		floor,
		"Swirl",
		BossKit.sized(p.vortex, size * 1.05),
		middle,
		0,
		last,
		{ from = 0.2, spin = -160, zIndex = 2 }
	)
	BossKit.embers(floor, middle, Vector2.new(0.36, 0.2), 28, BITES, 0.15)

	local struck = false
	for index, spot in scene.targets do
		local shuts = COMES + APART * (index - 1)
		-- The jaws come at the hero wide open...
		FX.after(h, shuts - 0.24, function()
			local at = BossKit.center(spot)
			local scale = spot.height * 1.7 / p.jaws.size.Y.Scale
			local jaws = FightKit.left("Jaws", p.jaws, scale, 5, h)
			local from = at + xy(0.3, if index % 2 == 0 then 0.12 else -0.16)
			jaws.Position = from
			FX.grow(jaws, 0.35, 1, 0.24)
			FX.travel(h, 0.24, function(t)
				if jaws.Parent then
					jaws.Position = FX.lerp(from, BossKit.center(spot) + xy(0.012, 0), t)
				end
			end)
			-- ...and shut on it.
			FX.after(h, 0.24, function()
				jaws:Destroy()
				local now = BossKit.center(spot)
				local shut = FightKit.left("Shut", p.shut, scale * 1.05, 6, h)
				shut.Position = now
				FX.grow(shut, 1.15, 1, 0.1, back)
				FX.fade(shut, 0.18, BITE)
				FX.pop(h, "Burst", FightKit.scaled(p.burst, 0.6), now, 0.03, { time = 0.36, zIndex = 7 })
				BossKit.burst(h, now, 0.2, BITES, 14)
				FightKit.land(scene, index)
				scene.knockBack(index, 0.16)
				if not struck then
					struck = true
					scene.impact(now)
				elseif scene.shake then
					scene.shake(0.9)
				end
			end)
		end)
	end
end

return Dwelleran
