--!strict
-- Geese's Grab Bag (Codex's look, docs/PET_CONCEPTS.md; built by Claude, P3 2026-12-13): the cat
-- sits innocently, then bounds forward and opens its mouth in its tentacle pose. A pink tentacle
-- unspools from its mouth to the enemy with the most HP, a hooked tip at its end. It cinches: a pink
-- star flashes on the enemy over a dark swirl on the ground (the hit, and the Weaken the game's
-- marker shows). Then the tentacle reels back into its mouth with a glowing bundle on its tip, the
-- enemy's special stolen (the Seal, the game's marker shows it), and the cat hops home. Pieces:
-- tentacle, tip, star, ring, bundle.

local FighterScene = require(script.Parent.Parent.FighterScene)
local BattleLayout = require(script.Parent.Parent.BattleLayout)
local PetScene = require(script.Parent.PetScene)

type Scene = PetScene.Scene
type Step = PetScene.Step
type Spot = FighterScene.Spot

local SIT_TIME = 0.28
-- It bounds FORWARD canvas widths ahead, landing at BOUND_AT, and hops home from HOME_FROM.
local FORWARD = 0.03
local BOUND_AT = 0.42
local HOME_FROM = 1.45
local HOME_AT = 1.75
-- The tentacle unspools from REACH_FROM, cinches at CINCH_AT and is back in its mouth by REEL_AT.
local REACH_FROM = 0.45
local CINCH_AT = 0.85
local REEL_FROM = 1.0
local REEL_AT = 1.45
-- Its mouth, in its widths across and heights up.
local MOUTH = Vector2.new(0.4, 0.6)

local GrabBag = {}

local function stepAt(scene: Scene, index: number): Step?
	for _, step in scene.steps do
		if step.index == index then
			return step
		end
	end
	return nil
end

-- How far out the tentacle is at `t`: 0 in its mouth, 1 on the enemy.
local function reach(t: number): number
	if t < REACH_FROM then
		return 0
	elseif t < CINCH_AT then
		return PetScene.smooth((t - REACH_FROM) / (CINCH_AT - REACH_FROM))
	elseif t < REEL_FROM then
		return 1
	end
	return 1 - PetScene.smooth((t - REEL_FROM) / (REEL_AT - REEL_FROM))
end

function GrabBag.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GrabBag", 2.3)
	local ground = FighterScene.holder(scene.groundLayer, "GrabBagGround", 2.3)
	local first = stepAt(scene, 1)
	local target = if first then first.contacts[1] else nil
	if target == nil then
		return
	end
	local spot: Spot = target.spot

	-- The innocent sit, the bound forward and the hop home.
	scene.idlePose(2, SIT_TIME)
	task.delay(SIT_TIME, function()
		scene.act(HOME_FROM - SIT_TIME)
		scene.moveTo(scene.home.X.Scale + FORWARD, BOUND_AT - SIT_TIME)
		scene.hop(0.25, BOUND_AT - SIT_TIME)
	end)
	task.delay(HOME_FROM, function()
		scene.idlePose(1, HOME_AT - HOME_FROM)
		scene.moveTo(scene.home.X.Scale, HOME_AT - HOME_FROM)
		scene.hop(0.2, HOME_AT - HOME_FROM)
	end)

	-- Where it grabs the enemy.
	local function grip(): UDim2
		return FighterScene.on(spot, Vector2.new(-0.15, 0.55))
	end

	-- The tentacle: stretched from its mouth to where its tip is, with the hooked tip on the end and,
	-- on the way back, the bundle.
	local tentacle, tip, bundle = pieces.tentacle, pieces.tip, pieces.bundle
	FighterScene.after(holder, REACH_FROM, function()
		local cord = if tentacle then FighterScene.image("Tentacle", tentacle, 4, holder) else nil
		local hook = if tip then FighterScene.image("Tip", tip, 5, holder) else nil
		local loot = if bundle then FighterScene.image("Bundle", bundle, 6, holder) else nil
		if loot then
			loot.Visible = false
		end
		local thickness = if tentacle then tentacle.size.Y.Scale else 0
		PetScene.every(holder, REEL_AT - REACH_FROM, function(elapsed: number)
			local t = REACH_FROM + elapsed
			local mouth = scene.onPet(MOUTH)
			local to = grip()
			local share = reach(t)
			local endPoint = FighterScene.lerp(mouth, to, share)
			-- Its length and angle on screen, in canvas widths (a canvas height is 1 / ASPECT of one).
			local dx = endPoint.X.Scale - mouth.X.Scale
			local dy = (endPoint.Y.Scale - mouth.Y.Scale) / BattleLayout.ASPECT
			local length = math.sqrt(dx * dx + dy * dy)
			local angle = math.deg(math.atan2(dy, math.max(dx, 1e-4)))
			local done = elapsed >= REEL_AT - REACH_FROM - 1e-3
			if cord then
				cord.Position = FighterScene.lerp(mouth, endPoint, 0.5)
				cord.Size = UDim2.fromScale(length, thickness)
				cord.Rotation = angle
				cord.Visible = length > 0.005 and not done
			end
			if hook then
				hook.Position = endPoint
				hook.Rotation = angle - 20
				hook.Visible = share > 0.05 and not done
			end
			if loot then
				loot.Position = endPoint
				loot.Rotation = elapsed * 400
				loot.Visible = t >= REEL_FROM and share > 0.05 and not done
			end
		end)
	end)

	-- The cinch: the star on the enemy, the swirl under it, and the hit.
	PetScene.popOn(holder, "Star", pieces.star, grip, CINCH_AT, { from = 0.3, to = 1.15, time = 0.4, zIndex = 7 })
	local ring = pieces.ring
	if ring then
		FighterScene.after(ground, CINCH_AT, function()
			local label = FighterScene.image("Ring", ring, 1, ground)
			-- Flat on the ground, turning.
			local flat = UDim2.fromScale(ring.size.X.Scale, ring.size.Y.Scale * 0.3)
			label.Size = UDim2.fromScale(flat.X.Scale * 0.4, flat.Y.Scale * 0.4)
			label.ImageTransparency = 0.1
			FighterScene.tween(label, 0.2, { Size = flat }, Enum.EasingStyle.Back)
			FighterScene.fade(label, 0.3, 0.35)
			PetScene.every(label, 0.65, function()
				label.Position = spot.feet
			end)
			task.delay(0.65, label.Destroy, label)
		end)
	end
	task.delay(CINCH_AT, function()
		target.land()
		scene.word(FighterScene.on(spot, Vector2.new(0, 1.35)))
	end)

	-- The special goes with the bundle: the Seal.
	local seal = stepAt(scene, 2)
	if seal then
		task.delay(REEL_FROM, function()
			for _, contact in seal.contacts do
				contact.land()
			end
		end)
	end
end

return GrabBag
