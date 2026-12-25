--!strict
-- Molten Dragon's Spontaneous Combustion: he glows white, bursts into a wall of fire and is gone. The
-- fire runs over the line and back (the battle's "FireRun"), draws together into a pillar where he
-- stood, and he steps out of it, whole ("FireBack").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local SpontaneousCombustion = {}

local FEET = Vector2.new(0.5, 1)
local GLOW = 0.2
local RUN = 0.22
local HOME, STEP = 0.16, 0.14
-- He's back by then even if the battle never says so (a scene can hide him no longer than that).
local LONGEST = 2.8

type Blaze = {
	holder: Frame,
	ground: Frame,
	art: ImageLabel?,
	scale: UIScale?,
	pieces: { [string]: FX.Piece },
	-- Which end of the line it's at (1 is the far one), and where it is.
	side: number,
	at: UDim2,
	-- The run it's on: an older one lets go of the picture.
	run: number,
	home: () -> UDim2,
	-- Shows the hero again.
	show: () -> (),
}

local blazes: SceneKeeper.Keeper<Blaze> = SceneKeeper.new()

local function finish(blaze: Blaze)
	blaze.holder:Destroy()
	blaze.ground:Destroy()
	blaze.show()
end

local function wear(blaze: Blaze, piece: FX.Piece?, size: number)
	local art, scale = blaze.art, blaze.scale
	if art and scale and piece then
		art.Image = piece.image
		art.Size = piece.size
		scale.Scale = size
	end
end

-- The fire goes to `goal` in `seconds`, over the ground at `floor`, and leaves small flames behind. (The
-- goal can move: he may have been on his way back from a punch.)
local function rush(
	blaze: Blaze,
	goal: () -> UDim2,
	floor: number,
	seconds: number,
	step: ((x: number, t: number) -> ())?
)
	local p = blaze.pieces
	local from = blaze.at
	blaze.run += 1
	local mine = blaze.run
	wear(blaze, p.stream or p.big, 1.45)
	local art = blaze.art
	if art then
		art.Rotation = FX.angle(blaze.holder, from, goal())
	end
	local dropped = 0
	FX.travel(blaze.holder, seconds, function(t)
		if blaze.run ~= mine then
			return
		end
		blaze.at = FX.lerp(from, goal(), t)
		if art then
			art.Position = blaze.at
		end
		if t * 4 >= dropped and t < 1 then
			dropped += 1
			FX.pop(blaze.ground, "Trail", p.low, UDim2.fromScale(blaze.at.X.Scale, floor + 0.01), 0, {
				anchor = FEET,
				from = 0.4,
				to = 0.95,
				time = 0.7,
			})
		end
		if step then
			step(blaze.at.X.Scale, t)
		end
		if t >= 1 and art then
			-- It stands and burns until the next run.
			wear(blaze, p.pillar or p.big, 0.85)
			art.Rotation = 0
		end
	end)
end

-- Where it stops at each end of the line.
local function ends(spots: { FX.Spot }, hero: FX.Spot): (UDim2, UDim2, number)
	local left, right, floor = FX.span(spots, hero)
	local y = floor - 0.1
	return UDim2.fromScale(math.max(left - 0.07, hero.feet.X.Scale + 0.05), y),
		UDim2.fromScale(math.min(right + 0.07, 0.96), y),
		floor
end

-- Home in one go, up in a pillar, and there he is.
local function comeBack(blaze: Blaze)
	local p, h = blaze.pieces, blaze.holder
	local chest = UDim2.fromScale(0, -0.09)
	rush(blaze, function()
		return blaze.home() + chest
	end, blaze.home().Y.Scale, HOME)
	FX.after(h, HOME, function()
		local art = blaze.art
		if art then
			art:Destroy()
		end
		local feet = blaze.home()
		local on = feet + UDim2.fromScale(0, 0.02)
		FX.pop(h, "Pillar", p.pillar, on, 0, { anchor = FEET, from = 0.5, to = 1.15, time = 0.5, zIndex = 8 })
		FX.pop(blaze.ground, "Low", p.low, on, 0, { anchor = FEET, from = 0.5, to = 1.1, time = 0.7 })
		for i = 1, 6 do
			local turn = math.rad(60 * i + 15)
			local to = feet + chest + UDim2.fromScale(math.cos(turn) * 0.09, math.sin(turn) * 0.15)
			FX.throw(h, "Ember", p.ember, feet + chest, to, 0.3, STEP, function() end)
		end
	end)
	FX.after(h, HOME + STEP, blaze.show)
	FX.after(h, 0.9, function()
		finish(blaze)
	end)
end

function SpontaneousCombustion.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	SpontaneousCombustion.release(layer, source)
	scene.holdPose(GLOW + 0.1)
	local h = FX.holder(layer, "Blaze", LONGEST + 0.6)
	local g = FX.holder(scene.groundLayer, "BlazeFloor", LONGEST + 0.6)
	local chest = scene.hero.center
	local shown = false
	local blaze: Blaze = {
		holder = h,
		ground = g,
		art = nil,
		scale = nil,
		pieces = p,
		side = 1,
		at = chest,
		run = 0,
		home = scene.home,
		show = function()
			if not shown then
				shown = true
				scene.setHidden(false)
			end
		end,
	}
	blazes.keep(layer, source, blaze)
	SceneClock.delay(LONGEST, function()
		if blazes.get(layer, source) == blaze then
			SpontaneousCombustion.release(layer, source)
		end
	end)

	FX.pop(h, "Heat", p.star, chest, 0, { from = 0.3, to = 1.6, time = 0.3, zIndex = 7 })
	FX.pop(h, "Flames", p.flame, scene.hero.feet, 0.05, { anchor = FEET, from = 0.5, to = 2.1, time = 0.3, zIndex = 6 })
	local _, far, floor = ends(scene.targets, scene.hero)
	local middle = FX.middle(scene.targets)
	FX.after(h, GLOW, function()
		if shown then
			return
		end
		scene.setHidden(true)
		FX.pop(h, "Wall", p.wall, scene.hero.feet + UDim2.fromScale(0, 0.02), 0, {
			anchor = FEET,
			from = 0.5,
			to = 1.05,
			time = 0.5,
			zIndex = 5,
		})
		FX.pop(h, "Burst", p.burst, chest, 0, { from = 0.4, to = 1.2, time = 0.34, zIndex = 6 })
		-- Ash, where he stood.
		for i = 1, 7 do
			local from = chest + UDim2.fromScale(0.012 * (i - 4), 0.05 * ((i % 3) - 1))
			FX.throw(
				h,
				"Ash",
				p.ember,
				from,
				from + UDim2.fromScale(0.006 * (i - 4), -0.2),
				0.9,
				0.05 * i,
				function() end,
				120
			)
		end
		local first = p.stream or p.big
		if first then
			local art = FX.image("Fire", first, 7, h)
			local scale = Instance.new("UIScale")
			scale.Parent = art
			blaze.art, blaze.scale = art, scale
			-- It never burns the same way twice.
			local flicker = SceneClock.tweenInfo(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(art, flicker, { ImageTransparency = 0.18 }):Play()
		end
		local struck = false
		rush(
			blaze,
			function()
				return far
			end,
			floor,
			RUN,
			function(x, t)
				for _, hit in scene.hits do
					if t >= 1 or x + 0.03 >= hit.spot.center.X.Scale then
						hit.land()
					end
				end
				if not struck and (t >= 1 or x >= middle.X.Scale) then
					struck = true
					scene.impact(middle)
				end
			end
		)
		for i, spot in scene.targets do
			FX.pop(h, "Lit", p.burst, spot.center, 0.06 + 0.03 * i, { from = 0.2, to = 0.8, time = 0.4, zIndex = 6 })
			FX.pop(h, "Bits", p.bits, spot.center, 0.12 + 0.03 * i, { from = 0.6, to = 1.5, time = 0.5, zIndex = 8 })
		end
	end)
	if scene.waveOver then
		-- That was the wave: nothing left to burn.
		FX.after(h, GLOW + RUN + 0.12, function()
			if blazes.get(layer, source) == blaze then
				blazes.take(layer, source)
				comeBack(blaze)
			end
		end)
	end
end

function SpontaneousCombustion.update(layer: Frame, _ground: Frame, context: FX.Later)
	local blaze = blazes.get(layer, context.source)
	if context.stage == "FireBack" then
		if blaze then
			blazes.take(layer, context.source)
			comeBack(blaze)
		end
		return
	end
	local line = context.line()
	local near, far, floor = ends(line, context.hero)
	if blaze then
		blaze.side = 1 - blaze.side
		local goal = if blaze.side == 1 then far else near
		rush(blaze, function()
			return goal
		end, floor, RUN)
	else
		-- The cast wasn't on this screen.
		local h = FX.holder(layer, "BlazeRun", 0.6)
		FX.throw(h, "Fire", context.pieces.stream or context.pieces.arc3, near, far, RUN, 0, function() end)
	end
	local h = FX.holder(layer, "BlazeLit", 0.8)
	for i, spot in line do
		FX.pop(h, "Lit", context.pieces.crescent, spot.center, 0.05 + 0.03 * (i % 3), {
			from = 0.3,
			to = 0.85,
			time = 0.3,
			zIndex = 8,
			rotation = if blaze and blaze.side == 1 then 0 else 180,
		})
	end
end

-- The wave is over, or he fell: he's himself again.
function SpontaneousCombustion.release(layer: Frame, source: number?)
	for _, blaze in blazes.take(layer, source) do
		finish(blaze)
	end
end

SpontaneousCombustion.clear = SpontaneousCombustion.release

return SpontaneousCombustion
