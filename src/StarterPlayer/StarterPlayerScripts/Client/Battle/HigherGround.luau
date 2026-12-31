--!strict
-- Exudos' Higher Ground: he raises both hands, the purple rings open under every hero, and up they go, him too.
-- The enemies swing at the air under their feet ("LiftMiss"). Then he sets everyone down, gently ("LiftDown").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local HigherGround = { noHits = true }

local OPEN, EACH = 0.24, 0.05
-- How high, in their own heights.
local UP = 0.62
-- They're down by then even if the battle never says so (HeroDefinitions' lift: 3.5 s).
local LONGEST = 5
local RING, HALO = "HigherRing", "HigherHalo"

type Lift = { spots: { FX.Spot } }

local lifts: SceneKeeper.Keeper<Lift> = SceneKeeper.new()
-- How many of them hold each hero up (two players can bring him to a raid): it comes down with the last.
local holding: { [Frame]: number } = setmetatable({}, { __mode = "k" }) :: any

local function raise(lift: Lift, spot: FX.Spot, p: { [string]: FX.Piece })
	if not FX.standing(spot) then
		return
	end
	table.insert(lift.spots, spot)
	if spot.root then
		holding[spot.root] = (holding[spot.root] or 0) + 1
	end
	FX.reshape(spot, 0.36, { up = UP }, Enum.EasingStyle.Back)
	-- What holds them up: rings on the ground, and one right under their feet.
	local ring = FX.pin(spot, RING, p.rings, 0.42, Vector2.new(0, 0), 0)
	if ring then
		ring.Size = UDim2.fromScale(ring.Size.X.Scale, ring.Size.Y.Scale * 0.45)
		FX.sway(ring, 0.45, { ImageTransparency = 0.5 })
	end
	local halo = FX.pin(spot, HALO, p.eye, 0.42, Vector2.new(0, 0), 0)
	if halo then
		FX.tween(halo, 0.36, { Position = UDim2.fromScale(0.5, 1 - UP + 0.05) }, Enum.EasingStyle.Back)
		SceneClock.delay(0.4, function()
			if halo.Parent then
				FX.sway(halo, 0.5, { Position = UDim2.fromScale(0.5, 1 - UP + 0.1) })
			end
		end)
	end
end

local function lower(spot: FX.Spot)
	local root = spot.root
	if root and holding[root] then
		holding[root] -= 1
		if holding[root] > 0 then
			return
		end
		holding[root] = nil
	end
	FX.unpin(spot, RING, 0.3)
	FX.unpin(spot, HALO, 0.2)
	FX.reshape(spot, 0.42, {}, Enum.EasingStyle.Sine)
end

function HigherGround.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	HigherGround.release(layer, source)
	local h = FX.holder(layer, "HigherGround", 2)
	local g = FX.holder(scene.groundLayer, "HigherGroundRings", 2)
	local team = FX.living(scene)
	scene.holdPose(OPEN + EACH * #team + 0.55)
	local tint = FX.shade(g, SkinLooks.wash(scene, Color3.fromRGB(28, 6, 44)))
	FX.tween(tint, 0.2, { BackgroundTransparency = 0.55 })
	FX.tweenLater(OPEN + EACH * #team + 0.35, tint, 0.4, { BackgroundTransparency = 1 })
	for side = -1, 1, 2 do
		local palm =
			SkinLooks.point(scene, if side < 0 then "backHand" else "frontHand", Vector2.new(0.34 * side, 0.85))
		local hand = scene.onHero(palm)
		FX.pop(h, "Hand", p.star, hand, 0.03, { from = 0.2, to = 0.75, time = 0.35, zIndex = 7 })
	end
	FX.pop(h, "Gem", p.gem, scene.hero.center, 0.02, { from = 0.4, to = 1.05, time = 0.45, zIndex = 6 })

	local lift: Lift = { spots = {} }
	lifts.keep(layer, source, lift)
	for i, spot in team do
		local t = OPEN + EACH * (i - 1)
		FX.pop(g, "Rings", p.rings, spot.feet, t - 0.16, { from = 0.1, to = 0.8, time = 0.6 })
		FX.pop(h, "Pillar", p.pillar, spot.center, t, { from = 0.4, to = 0.95, time = 0.4, zIndex = 2 })
		FX.after(h, t, function()
			if lifts.get(layer, source) == lift and not scene.waveOver then
				raise(lift, spot, p)
			end
		end)
		FX.pop(h, "Up", p.shards, spot.center - UDim2.fromScale(0, 0.06), t + 0.1, {
			from = 0.5,
			to = 1.05,
			time = 0.4,
			zIndex = 7,
		})
	end
	FX.after(h, OPEN + EACH * #team, function()
		scene.heal()
		scene.impact(FX.middle(team) - UDim2.fromScale(0, 0.08))
	end)
	SceneClock.delay(LONGEST, function()
		if lifts.get(layer, source) == lift then
			HigherGround.release(layer, source)
		end
	end)
end

function HigherGround.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "LiftDown" then
		HigherGround.release(layer, context.source)
		return
	end
	-- Whoosh, right through where the feet were.
	local spot, from = context.spots[1], context.origin
	if spot == nil or from == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "LiftMiss", 0.7)
	local g = FX.holder(ground, "LiftMissRing", 0.7)
	local under = spot.feet - UDim2.fromScale(0, spot.height * 0.3)
	FX.pop(g, "Ring", p.halo, spot.feet, 0.1, { from = 0.2, to = 0.45, time = 0.35 })
	FX.pop(h, "Swing", p.eye, under, 0.1, { from = 0.2, to = 0.55, time = 0.26, zIndex = 6, rotation = -10 })
	FX.pop(h, "Bits", p.shards, under, 0.14, { from = 0.2, to = 0.5, time = 0.3, zIndex = 6 })
end

-- One of them fell: it lies on the ground, not over it.
function HigherGround.fallen(root: Frame)
	holding[root] = nil
	for _, name in { RING, HALO } do
		local art = root:FindFirstChild(name)
		if art then
			art:Destroy()
			local body, plate = root:FindFirstChild("Body"), root:FindFirstChild("Overhead")
			if body and plate then
				FX.tween(body, 0.15, { AnchorPoint = Vector2.zero })
				FX.tween(plate, 0.15, { AnchorPoint = Vector2.new(0.5, 1) })
			end
		end
	end
end

function HigherGround.release(layer: Frame, source: number?)
	for _, lift in lifts.take(layer, source) do
		for _, spot in lift.spots do
			lower(spot)
		end
	end
end

HigherGround.clear = HigherGround.release

return HigherGround
