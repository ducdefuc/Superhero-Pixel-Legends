--!strict
-- Ezzkil Sten's Shared Drive: the screen on his chest opens and a live wire jumps from hero to hero. What
-- they have goes to him, and out of his hands through the whole line. The wires stay up: a hit on one of
-- them runs along to the others (the battle's "SharedHit") until they go out ("DriveOff").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)

local SharedDrive = {}

local HAND = Vector2.new(0.55, 0.5)
local WIRED, FIRE, REACH = 0.12, 0.52, 0.15
-- From one hero to the next as they go up, and how often a wire changes shape.
local STEP, CRACKLE = 0.07, 0.07
-- They're down by then even if the battle never says so (they go on in the next wave).
local LONGEST = 25

local drives: SceneKeeper.Keeper<Frame> = SceneKeeper.new()

local function sized(piece: FX.Piece?, scale: number): FX.Piece?
	return if piece
		then { image = piece.image, size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale) }
		else nil
end

-- The middle of a hero, where he is now.
local function chest(spot: FX.Spot): UDim2
	local root, feet = spot.root, spot.feet
	if root and root.Parent then
		local x = root.Position.X.Scale
		feet = UDim2.fromScale(if spot.flipped then 1 - x else x, root.Position.Y.Scale)
	end
	return feet - UDim2.fromScale(0, spot.height * 0.5)
end

-- Wires between the heroes who stand, from the hero they start at outward. Zero-Day has them too.
function SharedDrive.connect(layer: Frame, source: number, team: { FX.Spot }, p: { [string]: FX.Piece }, from: UDim2)
	SharedDrive.clear(layer, source)
	local shapes = {}
	for _, piece in { p.wire1 or false, p.wire2 or false, p.wire3 or false } do
		if piece then
			table.insert(shapes, piece :: FX.Piece)
		end
	end
	if #shapes == 0 then
		return
	end
	local h = FX.holder(layer, "Drive", LONGEST)
	drives.keep(layer, source, h)
	local wires: { ImageLabel } = {}
	FX.travel(h, LONGEST, function(share)
		local t = share * LONGEST
		local line = {}
		for _, spot in team do
			if FX.standing(spot) then
				table.insert(line, chest(spot))
			end
		end
		table.sort(line, function(a, b)
			return a.X.Scale < b.X.Scale
		end)
		local beat = math.floor(t / CRACKLE)
		for i = 1, math.max(#line - 1, #wires) do
			local a, b = line[i], line[i + 1]
			local wire = wires[i]
			if wire == nil then
				wire = FX.image("Wire", shapes[1], 3, h)
				wires[i] = wire
			end
			if a == nil or b == nil then
				wire.Visible = false
				continue
			end
			-- How many heroes away from him it starts.
			local far = 0
			for _, point in line do
				local x = point.X.Scale
				local mid = (a.X.Scale + b.X.Scale) / 2
				if (x > mid and x < from.X.Scale - 0.01) or (x < mid and x > from.X.Scale + 0.01) then
					far += 1
				end
			end
			local shape = shapes[(beat + i) % #shapes + 1]
			wire.Visible = t >= STEP * far
			wire.Image = shape.image
			wire.Position = FX.lerp(a, b, 0.5)
			wire.Size = UDim2.fromScale(FX.length(h, a, b) * 1.12, shape.size.Y.Scale)
			wire.Rotation = FX.angle(h, a, b)
			wire.ImageTransparency = if (beat * 7 + i * 3) % 5 == 0 then 0.45 else 0.08
		end
	end)
end

function SharedDrive.play(scene: FX.Scene)
	local p = scene.pieces
	local layer, source = scene.effectLayer, scene.source or 0
	scene.holdPose(1.25)
	local h = FX.holder(layer, "SharedDrive", 2.2)
	local g = FX.holder(scene.groundLayer, "SharedDriveFloor", 2.2)
	local middle = scene.hero.center
	local hand = scene.onHero(HAND)
	-- The screen comes off his chest and hangs over him.
	local window = p.window
	if window then
		local art = FX.image("Window", window, 7, h)
		art.Position = middle
		FX.grow(art, 0.3, 1.35, 0.22, Enum.EasingStyle.Back)
		FX.tween(art, 0.22, { Position = FX.on(scene.hero, Vector2.new(0.1, 1.62)) })
		FX.fade(art, 0.25, 1)
	end
	FX.pop(h, "On", p.glint, middle, 0, { from = 0.4, to = 3, time = 0.3, zIndex = 8 })
	local living = FX.living(scene)
	FX.after(h, WIRED, function()
		SharedDrive.connect(layer, source, scene.team, p, scene.hero.center)
		scene.heal()
	end)
	for i, spot in living do
		FX.pop(h, "Linked", p.star, spot.center, WIRED + STEP * i, { from = 0.2, to = 0.9, time = 0.34, zIndex = 5 })
		-- What they have goes to him.
		if spot ~= scene.hero then
			FX.throw(h, "Lent", sized(p.spark, 0.9), spot.center, hand, 0.15, FIRE - 0.18, function() end)
		end
	end
	FX.pop(h, "Charge", p.star, hand, FIRE - 0.12, { from = 0.2, to = 1.3, time = 0.3, zIndex = 8, rotation = 45 })

	local left, right, floor = FX.span(scene.targets, scene.hero)
	local focus = FX.middle(scene.targets)
	FX.after(h, FIRE, function()
		local bolt = p.bolt
		if bolt == nil then
			FX.landAll(scene)
			scene.impact(focus)
			return
		end
		local far = UDim2.fromScale(math.min(right + 0.06, 0.98), focus.Y.Scale)
		local struck = false
		local art = FX.beam(h, "Bolt", bolt, hand, far, 1.35, 6, REACH, function(t)
			local x = hand.X.Scale + (far.X.Scale - hand.X.Scale) * t
			for _, hit in scene.hits do
				if t >= 1 or x >= hit.spot.center.X.Scale then
					hit.land()
				end
			end
			if not struck and (t >= 1 or x >= focus.X.Scale) then
				struck = true
				scene.impact(focus)
			end
		end)
		FX.tweenLater(REACH + 0.16, art, 0.18, { ImageTransparency = 1 })
	end)
	FX.pop(h, "Spray", p.spray, hand + UDim2.fromScale(0.05, 0), FIRE, { from = 0.5, to = 1.1, time = 0.3, zIndex = 7 })
	for i, spot in scene.targets do
		local share = (spot.center.X.Scale - hand.X.Scale) / math.max(right + 0.06 - hand.X.Scale, 0.1)
		local t = FIRE + REACH * math.clamp(share, 0, 1)
		FX.pop(h, "Burst", p.burst, spot.center, t, { from = 0.3, to = 0.95, time = 0.42, zIndex = 8 })
		FX.pop(h, "Zap", p.zap, spot.center, t + 0.14, {
			from = 0.6,
			to = 1.2,
			time = 0.4,
			zIndex = 9,
			rotation = 60 * i,
		})
		FX.pop(g, "Claw", p.claw, spot.feet, t + 0.05, { from = 0.4, to = 1.5, time = 0.55 })
		FX.arc(
			h,
			"Bit",
			p.bit,
			spot.center,
			spot.feet + UDim2.fromScale(0.03 * (if i % 2 == 0 then 1 else -1), 0),
			0.1,
			0.45,
			t + 0.05,
			160
		)
	end
	-- What's left of it goes from one enemy to the next.
	local fork = p.fork
	if fork and right > left + 0.02 then
		FX.after(h, FIRE + REACH + 0.12, function()
			local art = FX.stretch(
				h,
				"Fork",
				fork,
				UDim2.fromScale(left - 0.02, floor - 0.06),
				UDim2.fromScale(right + 0.03, floor - 0.12),
				0.9,
				7
			)
			FX.fade(art, 0.3, 0.1)
		end)
	end
end

function SharedDrive.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "DriveOff" then
		SharedDrive.release(layer, context.source)
		return
	end
	-- (SharedHit) His part of a hit runs along the wire.
	local spot, origin = context.spots[1], context.origin
	if spot == nil or origin == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "SharedHit", 0.6)
	local to = chest(spot)
	FX.throw(h, "Part", sized(p.spark, 0.7), chest(origin), to, 0.12, 0, function()
		FX.pop(h, "Took", p.glint, to, 0, { from = 0.5, to = 1.6, time = 0.22, zIndex = 6 })
	end)
end

-- They go out one last time.
function SharedDrive.release(layer: Frame, source: number?)
	for _, holder in drives.take(layer, source) do
		for _, wire in holder:GetChildren() do
			if wire:IsA("ImageLabel") and wire.Visible then
				local art = wire:Clone()
				art.Parent = layer
				FX.tween(art, 0.18, { ImageTransparency = 1, Size = UDim2.fromScale(art.Size.X.Scale, 0) })
				SceneClock.delay(0.2, art.Destroy, art)
			end
		end
		holder:Destroy()
	end
end

function SharedDrive.clear(layer: Frame, source: number?)
	for _, holder in drives.take(layer, source) do
		holder:Destroy()
	end
end

return SharedDrive
