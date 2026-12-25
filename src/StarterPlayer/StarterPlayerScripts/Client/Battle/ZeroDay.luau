--!strict
-- Voltaic Prodigy's Zero-Day: pop-ups open all over the enemies, more and more of them. Then he comes in
-- through every one at once, and cracks stay where they were for as long as the hole is open (every hit
-- crits, until the battle's "HoleClosed"). The team is wired up meanwhile (Shared Drive).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SharedDrive = require(script.Parent.SharedDrive)

local ZeroDay = {}

local DARK = Color3.fromRGB(3, 12, 26)
local CRACK = "ZeroDayCrack"
local HANDS = { Vector2.new(-0.36, 0.57), Vector2.new(0.5, 0.65) }
local FIRE, REACH = 0.95, 0.16
-- It's closed by then even if the battle never says so.
local LONGEST = 12
-- Where an enemy's pop-ups open, in its widths and heights.
local POPUPS = { Vector2.new(-0.18, 0.72), Vector2.new(0.24, 0.98), Vector2.new(0.08, 0.38), Vector2.new(-0.3, 1.1) }

type Hole = { ground: Frame, shade: Frame, cracks: { ImageLabel } }

local holes: SceneKeeper.Keeper<Hole> = SceneKeeper.new()

local function crack(hole: Hole, spot: FX.Spot, piece: FX.Piece?, turn: number)
	local root = spot.root
	if root == nil or root.Parent == nil or piece == nil or not FX.standing(spot) then
		return
	end
	local art = FX.image(CRACK, piece, 5, root)
	art.Position = UDim2.fromScale(0.5, 0.52)
	art.Size = UDim2.fromScale(piece.size.X.Scale * 0.95 / spot.width, piece.size.Y.Scale * 0.95 / spot.height)
	art.Rotation = turn
	table.insert(hole.cracks, art)
end

function ZeroDay.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	ZeroDay.clear(layer, source)
	scene.holdPose(1.7)
	local h = FX.holder(layer, "ZeroDay", 3)
	local ground = FX.holder(scene.groundLayer, "ZeroDayFloor", LONGEST)
	local hole: Hole = { ground = ground, shade = FX.shade(ground, DARK), cracks = {} }
	holes.keep(layer, source, hole)
	FX.tween(hole.shade, 0.3, { BackgroundTransparency = 0.3 })
	local center = scene.hero.center
	FX.after(h, 0.1, function()
		SharedDrive.connect(layer, source, scene.team, p, scene.hero.center)
		scene.heal()
	end)

	-- Both hands fill up from behind him.
	for i, at in HANDS do
		local hand = scene.onHero(at)
		FX.pop(h, "Orb", p.orb, hand, 0.08 * i, { from = 0.2, to = 1.2, time = FIRE - 0.05, zIndex = 6 })
		FX.pop(h, "Ring", p.ring, hand, FIRE - 0.3, { from = 1.1, to = 0.25, time = 0.3, zIndex = 5 })
	end
	local into = p.into
	if into then
		for i = 1, 3 do
			FX.pop(h, "Into", into, center - UDim2.fromScale(into.size.X.Scale * 0.42, 0), 0.2 * i, {
				from = 1.3,
				to = 0.8,
				time = 0.3,
				zIndex = 4,
				rotation = 10 * (i - 2),
			})
		end
	end

	-- One pop-up, then one everywhere, then too many.
	local windows: { ImageLabel } = {}
	local window = p.window
	if window then
		for round, at in POPUPS do
			for i, spot in scene.targets do
				FX.after(h, 0.12 + 0.15 * (round - 1) + 0.035 * i, function()
					local art = FX.image("Popup", window, 5 + round, h)
					art.Position = FX.on(spot, at)
					FX.grow(art, 0.2, 0.72 + 0.1 * (round % 2), 0.1, Enum.EasingStyle.Back)
					table.insert(windows, art)
				end)
			end
		end
	end

	local _, right, floor = FX.span(scene.targets, scene.hero)
	local focus = FX.middle(scene.targets)
	local hand = scene.onHero(HANDS[2])
	local far = UDim2.fromScale(math.min(right + 0.08, 1), focus.Y.Scale)
	FX.after(h, FIRE, function()
		FX.pop(h, "Burst", p.burst, hand, 0, { from = 0.3, to = 1.1, time = 0.36, zIndex = 9 })
		local struck = false
		local function step(t: number)
			local x = hand.X.Scale + (far.X.Scale - hand.X.Scale) * t
			for i = #windows, 1, -1 do
				local art = windows[i]
				if t >= 1 or x >= art.Position.X.Scale then
					FX.pop(h, "Broken", p.bits, art.Position, 0, { from = 0.5, to = 0.9, time = 0.3, zIndex = 9 })
					art:Destroy()
					table.remove(windows, i)
				end
			end
			for _, hit in scene.hits do
				if t >= 1 or x >= hit.spot.center.X.Scale then
					hit.land()
				end
			end
			if not struck and (t >= 1 or x >= focus.X.Scale) then
				struck = true
				scene.impact(focus)
			end
		end
		local fan = p.fan
		if fan then
			local art = FX.beam(h, "Fan", fan, hand, far, 1.3, 7, REACH, step)
			FX.tweenLater(REACH + 0.22, art, 0.2, { ImageTransparency = 1 })
		else
			step(1)
		end
		local fork = p.fork
		if fork then
			local art = FX.beam(h, "Fork", fork, hand, far, 1.1, 8, REACH * 0.8)
			FX.tweenLater(REACH + 0.1, art, 0.15, { ImageTransparency = 1 })
		end
		FX.tween(hole.shade, 0.5, { BackgroundTransparency = 0.68 })
	end)
	FX.pop(ground, "Floor", p.floor, UDim2.fromScale(focus.X.Scale, floor), FIRE + REACH, {
		from = 0.5,
		to = 1.6,
		time = 0.7,
		zIndex = 3,
	})
	for i, spot in scene.targets do
		local t = FIRE + REACH + 0.02 * i
		FX.pop(h, "Star", p.star, spot.center, t, { from = 0.3, to = 1.25, time = 0.4, zIndex = 9, rotation = 30 * i })
		FX.after(h, t + 0.03, function()
			if holes.get(layer, source) == hole then
				crack(hole, spot, if i % 2 == 0 then p.crack2 else p.crack1, 25 * i)
			end
		end)
		FX.pop(
			h,
			"Zap",
			p.zap,
			FX.on(spot, Vector2.new(0.2, 0.8)),
			t + 0.25,
			{ from = 0.4, to = 1.1, time = 0.4, zIndex = 9 }
		)
	end
end

function ZeroDay.update(layer: Frame, _ground: Frame, context: FX.Later)
	ZeroDay.release(layer, context.source)
end

-- The hole is closed.
function ZeroDay.release(layer: Frame, source: number?)
	for _, hole in holes.take(layer, source) do
		for _, art in hole.cracks do
			FX.fade(art, 0.25, 0)
			FX.after(art, 0.3, function()
				art:Destroy()
			end)
		end
		if hole.ground.Parent then
			FX.tween(hole.shade, 0.3, { BackgroundTransparency = 1 })
			FX.after(hole.ground, 0.35, function()
				hole.ground:Destroy()
			end)
		end
	end
end

function ZeroDay.clear(layer: Frame, source: number?)
	for _, hole in holes.take(layer, source) do
		for _, art in hole.cracks do
			art:Destroy()
		end
		hole.ground:Destroy()
	end
end

function ZeroDay.fallen(root: Frame)
	for _, child in root:GetChildren() do
		if child.Name == CRACK then
			child:Destroy()
		end
	end
end

return ZeroDay
