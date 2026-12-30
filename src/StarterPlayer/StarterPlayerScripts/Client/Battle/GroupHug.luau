--!strict
-- Aberrant Cro's Group Hug: tentacles come out of the ground on both sides of the enemies, go round all of them and
-- pull tight. The knot stays over them, and it glows with everything one of them passes on to another ("Hugged").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)

local GroupHug = {}

local OUT, REACH, SQUEEZE = 0.06, 0.24, 0.46
-- How long they're tied together (HeroDefinitions' wire).
local TIED = 4
local FEET = Vector2.new(0.5, 1)
local CUFF = "HugCuff"
-- A blow on one of them glows on each of the others: not more often than this for each.
local AGAIN = 0.12

type Knot = { holder: Frame, art: ImageLabel, tied: { FX.Spot }, glowed: { [Frame]: number } }

local knots: SceneKeeper.Keeper<Knot> = SceneKeeper.new()

function GroupHug.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	GroupHug.release(layer, source)
	local h = FX.holder(layer, "GroupHug", 2.4)
	local g = FX.holder(scene.groundLayer, "GroupHugFloor", 2.4)
	scene.holdPose(SQUEEZE + 0.45)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local x = (left + right) / 2
	local wide = math.max(right - left, 0.08)
	local middle = UDim2.fromScale(x, FX.middle(scene.targets).Y.Scale)

	-- Its own arms go into the ground.
	FX.pop(h, "Down", p.many, scene.hero.feet, 0, { from = 0.4, to = 0.75, time = 0.35, anchor = FEET })
	-- They come up on both sides, reach in, and pull.
	local arms = { p.trio, p.coil, p.arm }
	for side = -1, 1, 2 do
		for i, piece in arms do
			local t = OUT + 0.045 * (i - 1)
			local away = x + side * (wide / 2 + 0.17)
			local near = x + side * (wide / 2 * 0.55 + 0.05)
			local y = floor - 0.03 - 0.075 * (i - 1)
			FX.after(h, t, function()
				local art = FX.image("Arm", piece, if i % 2 == 0 then 3 else 7, h)
				if side > 0 then
					FX.swap(art, piece)
				end
				art.Position = UDim2.fromScale(away, floor + 0.12)
				art.Rotation = -side * 40
				FX.grow(art, 0.5, 1.15, REACH)
				FX.tween(art, REACH, { Position = UDim2.fromScale(away - side * 0.06, y), Rotation = 0 })
				FX.tweenLater(SQUEEZE - t - 0.1, art, 0.1, {
					Position = UDim2.fromScale(near, y),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FX.fade(art, 0.25, SQUEEZE - t + 0.28)
			end)
		end
		FX.pop(g, "Hole", p.nub, UDim2.fromScale(x + side * (wide / 2 + 0.15), floor), OUT, {
			from = 0.4,
			to = 1,
			time = 0.6,
			anchor = FEET,
		})
	end
	-- All of them slide together.
	for i, hit in scene.hits do
		local spot = hit.spot
		FX.after(h, SQUEEZE - 0.1, function()
			FX.carry(h, spot, 0.62, function(s)
				local pull = if s < 0.2 then s / 0.2 elseif s < 0.6 then 1 else (1 - s) / 0.4
				local shake = if s > 0.2 and s < 0.6 then 0.004 * math.sin(s * 90) else 0
				return UDim2.fromScale((x - spot.feet.X.Scale) * 0.55 * pull + shake, 0), 0
			end)
		end)
		FX.after(h, SQUEEZE + 0.02 * (i - 1), hit.land)
		FX.pop(h, "Spark", p.sparks, spot.center, SQUEEZE, { from = 0.4, to = 1.3, time = 0.35, zIndex = 9 })
	end
	FX.pop(h, "Wreath", p.wreath, middle, SQUEEZE - 0.14, {
		from = 2.4,
		to = math.clamp(wide * 4.2, 0.9, 1.7),
		time = 0.6,
		zIndex = 8,
		rotation = 40,
	})
	FX.pop(h, "Sun", p.sun, middle, SQUEEZE, { from = 0.4, to = 1.35, time = 0.55, zIndex = 6 })
	FX.after(h, SQUEEZE, function()
		scene.impact(middle)
	end)

	-- What's left of it: a cuff on each of them, and the knot over their heads.
	FX.after(h, SQUEEZE + 0.5, function()
		if p.knot == nil or scene.waveOver then
			return
		end
		local tied = {}
		for _, spot in scene.targets do
			if FX.standing(spot) then
				table.insert(tied, spot)
			end
		end
		if #tied < 2 then
			return
		end
		local over = 0
		for _, spot in tied do
			over = math.max(over, spot.height)
		end
		local holder = FX.holder(layer, "HugKnot", TIED - 0.5)
		local art = FX.image("Knot", p.knot, 5, holder)
		local at = UDim2.fromScale(FX.middle(tied).X.Scale, floor - over - 0.15)
		art.Position = at
		FX.grow(art, 1.2, 0.42, 0.25, Enum.EasingStyle.Back)
		FX.sway(art, 0.8, { Position = at - UDim2.fromScale(0, 0.015), Rotation = 14 })
		local knot: Knot = { holder = holder, art = art, tied = tied, glowed = {} }
		knots.keep(layer, source, knot)
		for _, spot in tied do
			local cuff = FX.pin(spot, CUFF, p.nub, 0.6, Vector2.new(0, 0.12), 5)
			if cuff then
				FX.sway(cuff, 0.4, { Rotation = 10 })
				SceneClock.delay(TIED - 0.5, cuff.Destroy, cuff)
			end
		end
		FX.fade(art, 0.3, TIED - 0.85)
	end)
end

function GroupHug.update(layer: Frame, _ground: Frame, context: FX.Later)
	local p = context.pieces
	local spot, from = context.spots[1], context.origin
	if spot == nil or from == nil then
		return
	end
	local knot = knots.get(layer, context.source)
	local root = spot.root
	if knot and root then
		local now = os.clock()
		if now - (knot.glowed[root] or 0) < AGAIN then
			return
		end
		knot.glowed[root] = now
	end
	local h = FX.holder(layer, "Hugged", 0.5)
	if knot and knot.art.Parent then
		local at = knot.art.Position
		FX.throw(h, "Up", p.glow, from.center, at, 0.08, 0, function()
			FX.pop(h, "Glow", p.glow, at, 0, { from = 0.8, to = 2.4, time = 0.24, zIndex = 6 })
		end)
		FX.throw(h, "On", p.glow, at, spot.center, 0.08, 0.08, function() end)
	end
	FX.pop(h, "Spark", p.sparks, spot.center, 0.14, { from = 0.4, to = 0.9, time = 0.25, zIndex = 7 })
end

function GroupHug.release(layer: Frame, source: number?)
	for _, knot in knots.take(layer, source) do
		for _, spot in knot.tied do
			FX.unpin(spot, CUFF, 0.2)
		end
		if knot.art.Parent then
			FX.tween(knot.art, 0.2, { ImageTransparency = 1 })
			FX.after(knot.holder, 0.2, function()
				knot.holder:Destroy()
			end)
		end
	end
end

function GroupHug.clear(layer: Frame, source: number?)
	for _, knot in knots.take(layer, source) do
		for _, spot in knot.tied do
			FX.unpin(spot, CUFF)
		end
		knot.holder:Destroy()
	end
end

return GroupHug
