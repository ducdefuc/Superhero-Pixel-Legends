--!strict
-- Vasp Hero's Swat Team: down to the size of a wasp, round and round the enemies' heads, and a sting
-- for every attack that misses (the battle's "Swat"). Then she pops back to her size.

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local SwatTeam = { noHits = true, onScreen = true }

-- Her size as a wasp.
local TINY = 0.42
local SHRINK = 0.3
-- When she turns home and when she's back: before the scene's time is up (BattleView's SCENE_TIMEOUT).
local HOME, BACK = 2.4, 2.66
local OVER = 2.9
-- Her loops over the enemies, in canvas widths and heights, and their turns a second.
local LOOP = Vector2.new(0.17, 0.085)
local TURNS = 0.62
local STING = 0.09

type Wasp = { holder: Frame, body: FX.Flyer, back: () -> () }

local wasps: SceneKeeper.Keeper<Wasp> = SceneKeeper.new()

function SwatTeam.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	for _, old in wasps.take(layer, source) do
		old.back()
	end
	local h = FX.holder(layer, "SwatTeam", 3.3)
	local pose = scene.poses.ultimate
	local body = FX.flyer(h, pose, scene.home())
	body.frame.ZIndex = 8
	local full = body.frame.Size
	local tiny = UDim2.fromScale(full.X.Scale * TINY, full.Y.Scale * TINY)
	scene.setHidden(true, body)
	local gone = false
	local function back()
		if gone then
			return
		end
		gone = true
		wasps.take(layer, source)
		body.frame:Destroy()
		scene.setHidden(false)
	end
	wasps.keep(layer, source, { holder = h, body = body, back = back })

	local chest = scene.hero.center
	FX.pop(h, "Shrink", p.pop, chest, 0.1, { from = 1.1, to = 0.35, time = 0.28, zIndex = 6 })
	FX.tween(body.frame, 0.18, { Size = tiny, Position = chest }, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0.08)

	local enemies = scene.screenEnemies or {}
	local over = FX.middle(enemies)
	local center =
		UDim2.fromScale(if #enemies > 0 then math.min(over.X.Scale, 0.82) else 0.7, scene.hero.center.Y.Scale - 0.09)
	-- A wave that's already won: one lap and home.
	local home = if scene.waveOver then 1 else HOME
	local after = home + (BACK - HOME)
	local offset, width = pose.rectOffset, pose.rectSize
	FX.after(h, SHRINK, function()
		local start = body.frame.Position
		local last, puff = start, 0
		local left = false
		FX.travel(h, home - SHRINK, function(t)
			if gone then
				return
			end
			local clock = t * (home - SHRINK)
			local turn = clock * TURNS * math.pi * 2
			-- A figure of eight, with a buzz in it.
			local round = center
				+ UDim2.fromScale(math.sin(turn) * LOOP.X, math.sin(turn * 2) * LOOP.Y + 0.008 * math.sin(clock * 47))
			local at = FX.lerp(start, round, math.min(1, clock / 0.28) ^ 0.7)
			local dx = at.X.Scale - last.X.Scale
			if math.abs(dx) > 0.0008 and (dx < 0) ~= left then
				left = dx < 0
				body.picture.ImageRectOffset = if left then offset + Vector2.new(width.X, 0) else offset
				body.picture.ImageRectSize = if left then Vector2.new(-width.X, width.Y) else width
			end
			if clock >= puff then
				puff = clock + 0.055
				local middle = UDim2.fromScale(0, -tiny.Y.Scale / 2)
				FX.pop(h, "Wing", if left then p.wingLow else p.wing, last + middle, 0, {
					from = 0.95,
					to = 0.8,
					time = 0.36,
					rotation = FX.angle(h, last, at),
					zIndex = 7,
				})
			end
			last = at
			body.frame.Position = at
		end)
	end)
	FX.after(h, SHRINK + 0.2, function()
		scene.impact(center)
	end)

	FX.after(h, home, function()
		if gone then
			return
		end
		FX.showPose(body, pose)
		local feet = scene.home()
		FX.tween(body.frame, after - home, { Position = feet - UDim2.fromScale(0, scene.hero.height * 0.4) })
	end)
	FX.pop(h, "Pop", p.pop, chest, after - 0.02, { from = 0.2, to = 1.05, time = 0.3, zIndex = 6 })
	FX.after(h, after, function()
		if gone then
			return
		end
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.frame, 0.16, { Size = full, Position = scene.home() }, Enum.EasingStyle.Back)
	end)
	FX.after(h, after + (OVER - BACK), back)
end

-- An enemy missed: it gets a sting from where she is now.
function SwatTeam.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local wasp = wasps.get(layer, context.source)
	local from = context.hero.center
	if wasp then
		local frame = wasp.body.frame
		from = frame.Position - UDim2.fromScale(0, frame.Size.Y.Scale / 2)
	end
	local head = spot.center - UDim2.fromScale(0, spot.height * 0.2)
	local h = FX.holder(layer, "SwatSting", 0.7)
	FX.throw(h, "Sting", p.sting, from, head, STING, 0, function()
		FX.pop(h, "Prick", p.prick, head, 0, { from = 0.3, to = 0.85, time = 0.3, zIndex = 8 })
		FX.pop(h, "Bits", p.bits, head, 0.03, { from = 0.4, to = 1, time = 0.3, zIndex = 8 })
	end)
end

-- The wave is over, or she fell: she's herself again.
function SwatTeam.release(layer: Frame, source: number?)
	for _, wasp in wasps.take(layer, source) do
		wasp.back()
	end
end

SwatTeam.clear = SwatTeam.release

return SwatTeam
