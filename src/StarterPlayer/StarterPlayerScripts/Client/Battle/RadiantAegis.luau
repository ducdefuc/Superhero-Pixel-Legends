--!strict
-- Oracle's Radiant Aegis: he floats with his arms spread (his ultimate pose) while sparks of light
-- stream into the gem on his forehead, which swells into a spinning star. A beam of light shoots
-- from it up into the sky, where a great golden halo opens over the team. Then the halo shines a
-- column of light down onto each living hero in turn: a starburst flares on the hero, a ring of
-- light spreads, a shield badge floats up over its head and sparks drift down around it. The domes
-- and the glow under each hero go up (BattleView draws his dome over each hero and his halo under
-- it while the boost and shield last). He stays in his place. No enemy hits. Pieces: orb, star,
-- sparkle, beam, halo, burst, ring, badge, glyph (the glow under each hero), dome (the domes
-- themselves).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local ASPECT = BattleLayout.ASPECT

-- The gem on his forehead in his ultimate pose, in his heights from his feet.
local GEM = Vector2.new(0.08, 0.92)
local CHARGE_TIME = 0.4
-- Sparks of light streaming into the gem: how many, from how far out (his heights).
local SPARKS = 10
local SPARK_DISTANCE = 0.75
-- The halo hangs this many hero heights over the heroes' heads, but no higher on the canvas than
-- SKY_TOP (below the top bar).
local HALO_RISE = 1.2
local SKY_TOP = 0.22
local UP_BEAM_TIME = 0.15
-- The halo opens this long after the charge; its first column comes down this long after that, and
-- each next one COLUMN_GAP later.
local HALO_DELAY = 0.12
local FIRST_COLUMN = 0.3
local COLUMN_GAP = 0.1
local COLUMN_TIME = 0.4
local COLUMN_THICKNESS = 2.2
-- Sparks drifting down around each hero, and how far they fall (canvas heights).
local FALLING_SPARKS = 3
local FALL = 0.09
local POSE_TIME = 2.2

local RadiantAegis = {}
RadiantAegis.noHits = true

-- A beam of light from `from` to `to` that swells in, holds and fades.
local function lightBeam(holder: Frame, scene: Scene, from: UDim2, to: UDim2, thickness: number, time: number)
	local beam = scene.pieces.beam
	if beam == nil then
		return
	end
	local ray = FighterScene.stretch(holder, "Light", beam, from, to, thickness, 2)
	FighterScene.grow(ray, 0.15, 1, time * 0.25, Enum.EasingStyle.Back)
	FighterScene.fade(ray, time * 0.5, time * 0.5)
end

function RadiantAegis.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "RadiantAegis", 3)
	local ground = FighterScene.holder(scene.groundLayer, "RadiantAegisGround", 3)
	local height = scene.hero.height
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	local gem = FighterScene.fromFeet(scene.hero.feet, height, GEM)

	-- The living heroes, back to front, and where the halo hangs over them.
	local living = FighterScene.living(scene)
	table.sort(living, function(a: Spot, b: Spot)
		return a.feet.X.Scale < b.feet.X.Scale
	end)
	local middle = FighterScene.middle(living)
	local top = math.huge
	for _, spot in living do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local halo = UDim2.fromScale(middle.X.Scale, math.max(SKY_TOP, top - height * HALO_RISE))

	-- The charge: sparks stream into the gem, which swells into a spinning star.
	for spark = 1, SPARKS do
		local angle = (spark / SPARKS) * math.pi * 2 + random:NextNumber(-0.2, 0.2)
		local distance = height * SPARK_DISTANCE * random:NextNumber(0.7, 1.1)
		local from = gem + UDim2.fromScale(math.cos(angle) * distance / ASPECT, math.sin(angle) * distance)
		local delay = random:NextNumber(0, CHARGE_TIME * 0.5)
		FighterScene.throw(holder, "Spark", pieces.sparkle, from, gem, CHARGE_TIME * 0.5, delay, function() end, 180)
	end
	local orb = pieces.orb
	if orb then
		local glow = FighterScene.image("Orb", orb, 3, holder)
		glow.Position = gem
		FighterScene.grow(glow, 0.2, 1.4, CHARGE_TIME, Enum.EasingStyle.Quad)
		FighterScene.fade(glow, 0.2, CHARGE_TIME + 0.1)
	end
	local star = pieces.star
	if star then
		local twinkle = FighterScene.image("Star", star, 4, holder)
		twinkle.Position = gem
		local size = FighterScene.grow(twinkle, 0.1, 1.3, CHARGE_TIME, Enum.EasingStyle.Back)
		FighterScene.tween(twinkle, CHARGE_TIME + 0.4, { Rotation = 180 }, Enum.EasingStyle.Linear)
		FighterScene.tweenLater(CHARGE_TIME, size, 0.15, { Scale = 1.8 })
		FighterScene.fade(twinkle, 0.25, CHARGE_TIME + 0.15)
	end

	-- A beam of light from the gem up to the sky, and the halo opens there.
	FighterScene.after(holder, CHARGE_TIME, function()
		lightBeam(holder, scene, gem, halo, 1.4, 0.35)
	end)
	FighterScene.pop(
		holder,
		"Flash",
		pieces.burst,
		halo,
		CHARGE_TIME + UP_BEAM_TIME,
		{ from = 0.3, to = 1.6, time = 0.35, zIndex = 4 }
	)
	local opened = CHARGE_TIME + HALO_DELAY
	local last = opened + FIRST_COLUMN + COLUMN_GAP * (#living - 1)
	local haloPiece = pieces.halo
	if haloPiece then
		FighterScene.after(holder, opened, function()
			local ring = FighterScene.image("Halo", haloPiece, 3, holder)
			ring.Position = halo
			local size = FighterScene.grow(ring, 0.1, 1, 0.3, Enum.EasingStyle.Back)
			-- It breathes while it shines, then closes.
			FighterScene.tweenLater(0.3, size, 0.25, { Scale = 0.92 }, Enum.EasingStyle.Sine)
			FighterScene.tweenLater(0.55, size, 0.25, { Scale = 1.04 }, Enum.EasingStyle.Sine)
			local close = last - opened + COLUMN_TIME * 0.6
			FighterScene.tweenLater(close, size, 0.3, { Scale = 0.2 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			FighterScene.fade(ring, 0.3, close)
		end)
	end

	-- A column of light down onto each hero.
	for index, spot in living do
		local at = opened + FIRST_COLUMN + COLUMN_GAP * (index - 1)
		local over = UDim2.fromScale(spot.feet.X.Scale, halo.Y.Scale)
		FighterScene.after(holder, at, function()
			lightBeam(holder, scene, over, spot.feet, COLUMN_THICKNESS, COLUMN_TIME)
		end)
		local landed = at + 0.06
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			landed,
			{ from = 0.3, to = 1.2, time = 0.45, zIndex = 4 }
		)
		FighterScene.pop(ground, "Ring", pieces.ring, spot.center, landed, { from = 0.3, to = 1.6, time = 0.6 })
		local badge = pieces.badge
		if badge then
			local head = FighterScene.on(spot, Vector2.new(0, 1.15))
			FighterScene.after(holder, landed + 0.05, function()
				local shield = FighterScene.image("Badge", badge, 5, holder)
				shield.Position = head
				FighterScene.grow(shield, 0.2, 1, 0.2, Enum.EasingStyle.Back)
				FighterScene.tween(shield, 0.8, { Position = head - UDim2.fromScale(0, height * 0.35) })
				FighterScene.fade(shield, 0.35, 0.45)
			end)
		end
		local sparkle = pieces.sparkle
		if sparkle then
			for spark = 1, FALLING_SPARKS do
				local start =
					FighterScene.on(spot, Vector2.new(random:NextNumber(-0.7, 0.7), random:NextNumber(0.7, 1.2)))
				FighterScene.after(holder, landed + spark * 0.06, function()
					local glint = FighterScene.image("Glint", sparkle, 4, holder)
					glint.Position = start
					FighterScene.tween(glint, 0.6, { Position = start + UDim2.fromScale(0, FALL), Rotation = 90 })
					FighterScene.fade(glint, 0.3, 0.3)
				end)
			end
		end
		if index == 1 then
			FighterScene.after(holder, landed, function()
				scene.impact(middle)
			end)
		end
	end

	-- Every hero is lit: the domes and the glow go up together.
	FighterScene.after(holder, last + 0.1, function()
		scene.heal()
	end)
end

return RadiantAegis
