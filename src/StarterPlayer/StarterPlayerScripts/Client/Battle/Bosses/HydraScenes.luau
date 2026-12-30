--!strict
-- Hydra on the screen (docs/BOSS_FIGHTS.md): a head for every one it has, the one that comes off and the two that
-- grow back (or the one, if fire got to the stump), every head's breath, All Together Now, and the healing and
-- choking of the head that doesn't die.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local BossKit = require(script.Parent.BossKit)
local FightKit = require(script.Parent.FightKit)
local FX = require(script.Parent.Parent.FighterScene)
local View = require(script.Parent.Parent.FighterView)
local Sound = require(script.Parent.Parent.Parent.Audio.SoundPlayer)

type Show = FightKit.Show
type Fighter = FightKit.Fighter

local KIT = BossFights.KITS.HydraBoss
local xy = UDim2.fromScale
local back = Enum.EasingStyle.Back

local YELLOW, ORANGE, RED = Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 140, 30), Color3.fromRGB(230, 50, 20)
local GREEN, WHITE = Color3.fromRGB(130, 240, 90), Color3.new(1, 1, 1)
local FIRE = { YELLOW, ORANGE, RED }
local FEET = Vector2.new(0.5, 1)
-- The mouths of the three heads it's drawn with, in its widths across and heights up.
local MOUTHS = { Vector2.new(-0.46, 0.68), Vector2.new(-0.2, 0.86), Vector2.new(0.02, 0.72) }
-- The heads past those, behind it: where each neck comes out, how big it is and how far it leans.
type Neck = { at: Vector2, size: number, lean: number }
local NECKS: { Neck } = {
	{ at = Vector2.new(0.2, 0.52), size = 0.66, lean = 8 },
	{ at = Vector2.new(-0.36, 0.5), size = 0.62, lean = -14 },
	{ at = Vector2.new(0.42, 0.36), size = 0.58, lean = 22 },
}
-- Where a head comes off, and where its stump is.
local STUMP = Vector2.new(-0.05, 0.98)
-- How long a head's fire takes to its hero.
local BREATH = 0.2
-- All Together Now: when the fire leaves their mouths, and how long it takes over the team.
local BREATHES, CROSSES = 0.6, 0.56

local Hydra = {}
Hydra.lands = { Breath = BREATH }

-- ---- Its heads ----

-- Where head `n`'s mouth is on the canvas.
local function mouth(boss: Fighter, n: number): UDim2
	local drawn = MOUTHS[n]
	if drawn then
		return FightKit.on(boss, drawn)
	end
	local neck = NECKS[n - #MOUTHS] or NECKS[1]
	return FightKit.on(boss, neck.at + Vector2.new(-0.2, 0.62 * neck.size + 0.12))
end

-- The heads past the first three grow behind it, or are gone.
local function showHeads(show: Show, grown: boolean)
	local heads: { ImageLabel } = show.keep.heads
	local wanted = math.clamp(show.staged.count - #MOUTHS, 0, #NECKS)
	for n = #heads, wanted + 1, -1 do
		local head = table.remove(heads, n) :: ImageLabel
		head:Destroy()
	end
	for n = #heads + 1, wanted do
		local neck = NECKS[n]
		local head = FX.image("Head", FightKit.scaled(show.pieces.head, neck.size), 1 + n, show.keep.necks)
		head.AnchorPoint = FEET
		head.Position = FightKit.inside(show.boss, neck.at)
		head.Rotation = neck.lean - 3
		FX.sway(head, 0.9 + n * 0.17, { Rotation = neck.lean + 4 })
		if grown then
			FX.grow(head, 0.05, 1, 0.45, back)
		end
		heads[n] = head
	end
end

-- The stump glows until something grows out of it, or burns it.
local function showStump(show: Show, on: boolean)
	local old = show.keep.stump
	if old then
		show.keep.stump = nil
		old:Destroy()
	end
	if not on then
		return
	end
	local rider = FightKit.rider(show.front, "Stump", 5, show.boss)
	local at = FightKit.inside(show.boss, STUMP)
	local glow = FX.image("Glow", FightKit.scaled(show.pieces.star, 0.34), 5, rider)
	glow.Position = at
	glow.ImageColor3 = GREEN
	FX.sway(FX.grow(glow, 0.3, 0.85, 0.15), 0.28, { Scale = 1.2 })
	-- (HEAD OFF! goes first.)
	FX.after(rider, 0.85, function()
		local words = FightKit.words(rider, "Burn", at - xy(0, 0.09), 0.04, YELLOW)
		words.Text = "BURN THE STUMP!"
		FX.sway(words, 0.3, { TextTransparency = 0.35 })
	end)
	show.keep.stump = rider
end

function Hydra.begin(show: Show)
	show.keep.necks = FightKit.rider(show.back, "Heads", 2, show.boss)
	show.keep.heads = {}
	showHeads(show, false)
	showStump(show, show.part == 1 and show.staged.up)
end

-- ---- Its breath ----

-- The first head's fire is its attack; the others breathe at the heroes in `group`.
local function breathe(show: Show, group: { Fighter })
	local h = FightKit.over(show, "Breath", BREATH + 0.6)
	for index, hero in group do
		local from = mouth(show.boss, index % math.max(1, show.staged.count) + 1)
		FX.pop(h, "Spark", FightKit.scaled(show.pieces.spark, 0.42), from, 0, { time = 0.2, zIndex = 5 })
		FightKit.throwLeft(h, "Fire", show.pieces.fire, 0.24, from, View.center(hero), BREATH, function()
			FX.pop(h, "Star", FightKit.scaled(show.pieces.star, 0.5), View.center(hero), 0, { time = 0.28, zIndex = 6 })
		end)
	end
end

-- ---- A head comes off ----

local function cut(show: Show)
	local h = FightKit.over(show, "Cut", 1.3)
	local from = FightKit.on(show.boss, STUMP)
	local head = FX.image("Head", FightKit.scaled(show.pieces.head, 0.62), 6, h)
	head.Position = from
	local ground = View.feet(show.boss) + xy(-0.09, -0.02)
	FX.travel(h, 0.5, function(t)
		if head.Parent then
			head.Position = xy(
				from.X.Scale + (ground.X.Scale - from.X.Scale) * t,
				from.Y.Scale + (ground.Y.Scale - from.Y.Scale) * t * t - 0.12 * math.sin(math.pi * t)
			)
			head.Rotation = -250 * t
		end
	end)
	FX.fade(head, 0.35, 0.75)
	FX.pop(h, "Slash", FightKit.scaled(show.pieces.fan, 0.7), from, 0, { time = 0.32, zIndex = 7 })
	BossKit.burst(h, from, 0.2, { GREEN, WHITE, YELLOW }, 16)
	FightKit.shout(show, "HEAD OFF!", YELLOW)
	show.host.shake(0.8)
	Sound.play("atk_blade_slash", { pitch = 0.8, force = true })
	Sound.play("ult_ape_roar", { volume = 0.6, pitch = 1.2 })
end

function Hydra.cue(show: Show, what: string, group: { Fighter }, name: string?)
	local at = FightKit.on(show.boss, STUMP)
	if what == "Part" then
		showStump(show, false)
		FightKit.roar(show, FightKit.scaled(show.pieces.fan, 1.2), FIRE)
		Sound.play("ult_ape_roar", { pitch = 0.6, force = true })
	elseif what == "Breath" then
		breathe(show, group)
	elseif what == "Cut" then
		cut(show)
	elseif what == "Burned" then
		showStump(show, false)
		local h = FightKit.over(show, "Burned", 1.1)
		FX.rise(h, "Flame", show.pieces.blaze, at + xy(0, 0.03), 0, { rise = 0.14, hold = 0.4, sink = 0.25 }, 6, 0.5)
		BossKit.embers(h, at, Vector2.new(0.07, 0.05), 14, FIRE, 0)
		FightKit.shout(show, "BURNED!", ORANGE)
		Sound.play("ult_fire_tornado", { volume = 0.8, force = true })
	elseif what == "Regrown" then
		showStump(show, false)
		local h = FightKit.over(show, "Regrown", 1)
		for _, side in { -1, 1 } do
			FX.pop(
				h,
				"Sprout",
				FightKit.scaled(show.pieces.star, 0.6),
				at + xy(0.03 * side, 0),
				0,
				{ time = 0.35, zIndex = 6 }
			)
		end
		BossKit.burst(h, at, 0.24, { GREEN, WHITE }, 18)
		FightKit.shout(show, "TWO MORE!", GREEN)
		Sound.play("ult_organic_erupt", { force = true })
		Sound.play("ult_ape_roar", { volume = 0.7, pitch = 0.9 })
	elseif what == "Regrow" then
		local h = FightKit.over(show, "Regrow", 1.2)
		BossKit.embers(h, View.center(show.boss), Vector2.new(0.2, 0.14), 26, { GREEN, WHITE }, 0)
		-- (On a guild's HP it grows a Shield instead.)
		FightKit.shout(show, if name == "Shield" then "NEW SCALES!" else "IT HEALS", GREEN)
		Sound.play("ult_radiant_heal", { volume = 0.7, pitch = 0.7 })
	elseif what == "Choke" then
		local h = FightKit.over(show, "Choke", 1.6)
		local spot = FightKit.spot(show.boss)
		for n = 0, 3 do
			FX.after(h, n * 0.3, function()
				if not show.boss.alive then
					return
				end
				FX.reshape(spot, 0.1, { wide = 1.06, tall = 0.93 })
				FX.after(h, 0.12, function()
					FX.reshape(spot, 0.16, {})
				end)
				FX.pop(h, "Cough", FightKit.scaled(show.pieces.spark, 0.6), mouth(show.boss, n % #MOUTHS + 1), 0, {
					time = 0.35,
					zIndex = 6,
				})
			end)
		end
		FightKit.shout(show, "IT CHOKES!", YELLOW, 1.4)
		Sound.play("ult_bubble_bloop", { pitch = 0.6, force = true })
	end
end

function Hydra.state(show: Show, before: FightKit.Staged, partBefore: number)
	if show.staged.count ~= before.count then
		showHeads(show, show.staged.count > before.count)
	end
	local stump = show.part == 1 and show.staged.up
	if stump ~= (show.keep.stump ~= nil) or show.part ~= partBefore then
		showStump(show, stump)
	end
end

function Hydra.label(show: Show): string
	if show.part == 1 and show.staged.up then
		return `{show.staged.count} HEADS, 1 STUMP`
	end
	return `{show.staged.count} HEADS`
end

-- ---- All Together Now ----

function Hydra.play(scene: FX.Scene, cast: BossKit.Cast)
	local p = scene.pieces
	local heads = math.clamp(cast.count, 1, KIT.MOST_HEADS)
	local life = BREATHES + CROSSES + 1.3
	local h = FX.holder(scene.effectLayer, "AllTogetherNow", life)
	local floor = FX.holder(scene.groundLayer, "AllTogetherFloor", life)
	scene.holdPose(BREATHES + CROSSES + 0.1)
	BossKit.wash(floor, Color3.fromRGB(38, 8, 2), 0.78, BREATHES + CROSSES)

	-- Every head draws its breath, one after the other.
	for n = 1, heads do
		local drawn = MOUTHS[(n - 1) % #MOUTHS + 1]
		local at = FX.on(scene.hero, drawn) + xy(if n > #MOUTHS then 0.03 else 0, if n > #MOUTHS then -0.05 else 0)
		FX.after(h, 0.06 * n, function()
			local spark = FX.image("Spark", FightKit.scaled(p.spark, 0.55), 6, h)
			spark.Position = at
			FX.grow(spark, 0.1, 1.15, BREATHES - 0.06 * n)
			FX.fade(spark, 0.1, BREATHES - 0.06 * n)
			BossKit.burst(h, at, 0.07, FIRE, 6)
		end)
	end

	-- One great wave of fire, and more of it behind for the heads that grew.
	local from = FX.on(scene.hero, Vector2.new(-0.24, 0.72))
	local struck = false
	local look = {
		delay = BREATHES,
		seconds = CROSSES,
		small = 0.16,
		tall = 0.48 + 0.035 * (heads - 3),
		zIndex = 6,
		reach = 0.02,
	}
	FightKit.sweep(scene, h, if heads == 2 then p.twin else p.triple, from, look, function(index, at)
		local feet = scene.targets[index].feet
		FX.pop(h, "Burst", FightKit.scaled(p.burst, 0.62), at, 0, { from = 0.3, to = 1.15, time = 0.4, zIndex = 8 })
		-- The ground under the hero burns on.
		local art = if index % 2 == 0 then p.floor else p.row
		FX.rise(floor, "Ground", art, feet + xy(0, 0.012), 0.02, { rise = 0.12, hold = 0.6, sink = 0.3 }, 3, 0.62)
		BossKit.embers(h, feet, Vector2.new(0.05, 0.03), 7, FIRE, 0.1)
		FightKit.land(scene, index)
		scene.knockBack(index, 0.18)
		if not struck then
			struck = true
			scene.impact(at)
		end
	end)
	for n = 4, heads do
		FightKit.sweep(scene, h, if n % 2 == 0 then p.curve else p.twin, from - xy(0, 0.03 * (n - 3)), {
			delay = BREATHES + 0.07 * (n - 3),
			seconds = CROSSES,
			small = 0.1,
			tall = 0.3,
			zIndex = 5,
			reach = 0,
		})
	end
end

return Hydra
