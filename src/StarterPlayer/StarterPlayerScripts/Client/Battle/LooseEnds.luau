--!strict
-- Livewire Agent's Loose Ends: she runs a live wire through the whole line and back, then snaps her
-- batons together. The charge stays on every enemy she hit (LooseEnds.CHARGE), and one that falls
-- with it on lights up the rest (the "Discharge" cue in FighterEffects).

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local LooseEnds = { CHARGE = "LooseEndsCharge" }

local OUT = 0.26
local BACK = 0.78
local RUN = 0.34
local SNAP = 1.3
-- The charge's 6 seconds, from the cast.
local STAYS = 6

local function face(body: FX.Flyer, pose: FX.Pose, left: boolean)
	FX.showPose(body, pose)
	if left then
		local size = body.picture.ImageRectSize
		body.picture.ImageRectOffset += Vector2.new(size.X, 0)
		body.picture.ImageRectSize = Vector2.new(-size.X, size.Y)
	end
end

-- The charge that stays on an enemy: sparks flickering round its body.
local function charge(spot: FX.Spot, piece: FX.Piece?)
	local root = spot.root
	if root == nil or root.Parent == nil or piece == nil then
		return
	end
	local old = root:FindFirstChild(LooseEnds.CHARGE)
	if old then
		old:Destroy()
	end
	local art = FX.image(LooseEnds.CHARGE, piece, 6, root)
	art.SizeConstraint = Enum.SizeConstraint.RelativeXX
	art.Size = UDim2.fromScale(0.8, 0.66)
	art.Position = UDim2.fromScale(0.5, 0.55)
	local info = SceneClock.tweenInfo(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, info, { ImageTransparency = 0.75, Rotation = 35 }):Play()
	SceneClock.delay(STAYS - SNAP, art.Destroy, art)
end

function LooseEnds.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "LooseEnds", 2.9)
	local home = scene.home()
	local body = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, body)
	local last = scene.targets[#scene.targets]
	local far = UDim2.fromScale(last.feet.X.Scale + last.width * 0.75, home.Y.Scale)
	local reach = math.max(far.X.Scale - home.X.Scale, 0.01)
	local chest = UDim2.fromScale(0, -scene.hero.height * 0.5)

	FX.pop(h, "Batons", p.batons, scene.hero.center, 0.04, { from = 0.5, to = 1.1, time = 0.24, zIndex = 6 })
	FX.pop(h, "Ready", p.spark, scene.hero.center, 0.1, { to = 1.5, time = 0.2, zIndex = 7 })
	FX.after(h, OUT, function()
		FX.showPose(body, scene.poses.ultimate)
		FX.tween(body.frame, RUN, { Position = far }, Enum.EasingStyle.Linear)
	end)
	FX.after(h, BACK, function()
		face(body, scene.poses.ultimate, true)
		FX.tween(body.frame, RUN, { Position = home }, Enum.EasingStyle.Linear)
	end)

	-- Each enemy's first hit as she passes it going out, its second on the way back.
	local struck: { [number]: number } = {}
	for _, hit in scene.hits do
		local pass = (struck[hit.target] or 0) + 1
		struck[hit.target] = pass
		local share = math.clamp((hit.spot.feet.X.Scale - home.X.Scale) / reach, 0, 1)
		local t = if pass == 1 then OUT + RUN * share else BACK + RUN * (1 - share)
		FX.after(h, t, hit.land)
		FX.pop(
			h,
			"Swing",
			if pass == 1 then p.swing else p.flash,
			hit.spot.center,
			t,
			{ to = if pass == 1 then 0.95 else 1.05, time = 0.3, zIndex = 5 }
		)
		FX.pop(h, "Spark", p.spark, hit.spot.center, t + 0.06, { to = 1.4, time = 0.24, zIndex = 6 })
	end

	-- The wire she leaves behind: it hangs through them until she snaps it.
	FX.after(h, OUT + RUN, function()
		local from, to = home + chest, far + chest
		local step = 5
		for i = 1, step do
			local a = FX.lerp(from, to, (i - 1) / step)
			local b = FX.lerp(from, to, i / step)
			local wire = FX.stretch(h, "Wire", p.wire, a, b, 1, 3)
			local info = SceneClock.tweenInfo(0.07, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true)
			TweenService:Create(wire, info, { ImageTransparency = 0.55 }):Play()
			SceneClock.delay(SNAP - OUT - RUN + 0.1, wire.Destroy, wire)
		end
	end)

	local middle = FX.middle(scene.targets)
	FX.after(h, SNAP - 0.12, function()
		face(body, scene.poses.ultimate, false)
	end)
	FX.pop(h, "Snap", p.snap, scene.hero.center + UDim2.fromScale(0.07, 0), SNAP - 0.04, {
		from = 0.3,
		to = 0.9,
		time = 0.34,
		zIndex = 5,
	})
	FX.after(h, SNAP, function()
		scene.impact(middle)
		for _, spot in scene.targets do
			charge(spot, p.charge)
		end
	end)
	FX.pop(h, "Cross", p.cross, middle, SNAP, { from = 0.3, to = 1.1, time = 0.5, zIndex = 6 })
	for i, spot in scene.targets do
		FX.pop(h, "Caught", p.burst, spot.center, SNAP + 0.04 * i, { from = 0.3, to = 0.85, time = 0.36, zIndex = 5 })
		FX.pop(h, "Arc", p.zap, spot.center, SNAP + 0.14 + 0.04 * i, { to = 1.1, time = 0.34, rotation = 50 * i })
	end
	FX.after(h, SNAP + 0.42, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end

return LooseEnds
