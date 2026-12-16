--!strict
-- The server owns the time between portals. The live target stays in combat,
-- with its HP and status plate visible above the lower disc while submerged.
local TweenService = game:GetService("TweenService")
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local LimboStep = {}
type Passage = { close: () -> (), exit: () -> (), count: number }
local active: { [Frame]: Passage } = {}

function LimboStep.cancel(root: Frame)
	local state = active[root]
	if state then
		active[root] = nil
		state.close()
	end
end

function LimboStep.clear()
	for root in active do
		LimboStep.cancel(root)
	end
end

function LimboStep.release(root: Frame)
	local state = active[root]
	if state then
		state.count -= 1
		if state.count == 0 then
			state.exit()
		end
	end
end

function LimboStep.open(layer: Frame, p: { [string]: FX.Piece }, root: Frame, body: Frame, plate: Frame, held: boolean)
	local feet = root.Position
	local height = root.Size.Y.Scale
	if not held then
		-- Bosses resist the drop, but the disc still marks the delayed attack.
		local spark = FX.holder(layer, "ResistedDisc", 0.88)
		FX.pop(spark, "Disc", p.floor, feet, 0, { time = 0.67, to = 1.4 })
		FX.pop(spark, "Light", p.flare, feet, 0, { time = 0.37 })
		return
	end
	local old = active[root]
	if old and old.count > 0 then
		old.count += 1
		return
	end
	LimboStep.cancel(root)
	local window = Instance.new("Frame")
	window.Name = "Limbo"
	window.AnchorPoint = Vector2.new(0.5, 1)
	window.Position = UDim2.fromScale(0.5, 1)
	window.Size = UDim2.fromScale(3, 1.55)
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.ZIndex = 2
	window.Parent = root
	local copy = body:Clone()
	copy.Name = "Falling"
	copy.Visible = true
	copy.AnchorPoint = Vector2.new(0.5, 1)
	copy.Size = UDim2.fromScale(1 / 3, 1 / 1.55)
	copy.Position = UDim2.fromScale(0.5, 1)
	copy.Parent = window
	body.Visible = false
	local home = plate.Position
	local disc = FX.image("SteppingDisc", p.floor, 1, layer)
	disc.Position = feet
	FX.grow(disc, 0.12, 1.34, 0.19)
	-- A glint pulses on the occupied portal for however long the server holds it.
	local glint = FX.image("LimboMarker", p.flare, 2, layer)
	glint.Position = feet
	local pulse = TweenService:Create(
		glint,
		SceneClock.tweenInfo(0.36, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ ImageTransparency = 0.77, Rotation = 90 }
	)
	pulse:Play()
	local anchor = root:GetPropertyChangedSignal("Position"):Connect(function()
		glint.Position = root.Position
		disc.Position = root.Position
	end)
	local spark = FX.holder(layer, "DiscLight", 0.74)
	FX.pop(spark, "Flash", p.flare, feet, 0, { time = 0.48 })
	FX.tween(
		copy,
		0.31,
		{ Position = UDim2.fromScale(0.5, 1.88) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0.13
	)
	FX.tween(
		plate,
		0.31,
		{ Position = home + UDim2.fromScale(0, 0.74) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0.13
	)
	local passage: Passage
	passage = {
		count = 1,
		close = function()
			anchor:Disconnect()
			pulse:Cancel()
			glint:Destroy()
			disc:Destroy()
			window:Destroy()
			if root.Parent then
				body.Visible = true
				-- Cancel a pending drop if the enemy died before it finished.
				FX.tween(plate, 0, { Position = home })
			end
		end,
		exit = function()
			glint.Visible = false
			local ceiling = root.Position - UDim2.fromScale(0, height * 1.55)
			local gate = FX.holder(layer, "LimboExit", 0.84)
			FX.pop(gate, "UpperDisc", p.floor, ceiling, 0, { time = 0.47, to = 1.42 })
			FX.pop(gate, "Fall", p.streak, ceiling, 0, { time = 0.36, anchor = Vector2.new(0.5, 0) })
			copy.Position = UDim2.fromScale(0.5, 0)
			FX.tween(copy, 0.29, { Position = UDim2.fromScale(0.5, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.tween(plate, 0.24, { Position = home })
			FX.fade(disc, 0.23, 0)
			SceneClock.delay(0.3, function()
				if active[root] == passage then
					LimboStep.cancel(root)
				end
			end)
		end,
	}
	active[root] = passage
end

-- The cue for the delayed damage starts this scene, even if the boss resisted.
function LimboStep.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "LimboStep", 1.7)
	local h = scene.hero.height
	local home = scene.home()
	local target = scene.hits[1].spot
	local stance = FX.strikeFeet(scene, target, -0.17)
	local feet = UDim2.fromScale(math.min(stance.X.Scale, scene.enemyFront - scene.hero.width * 0.82), stance.Y.Scale)
	local flyer = FX.flyer(layer, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	local portal = FX.fromFeet(feet, h, Vector2.new(-0.12, 0.5))
	FX.pop(layer, "Entry", p.disc, scene.hero.center, 0, { time = 0.37 })
	FX.pop(layer, "Exit", p.disc, portal, 0.05, { time = 0.58 })
	FX.after(layer, 0.08, function()
		flyer.frame.Visible = false
	end)
	FX.after(layer, 0.16, function()
		flyer.frame.Position = feet - UDim2.fromScale(0, h * 0.38)
		flyer.frame.Visible = true
		FX.tween(flyer.frame, 0.15, { Position = feet }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(layer, 0.3, function()
		FX.showPose(flyer, scene.poses.attack)
		local hand = FX.fromFeet(feet, h, Vector2.new(0.29, 0.39))
		local blade = FX.stretch(layer, "Soulsword", p.edge, hand, target.center, 1, 4)
		FX.fade(blade, 0.18, 0.08)
		FX.pop(layer, "Blade", p.sword, target.center, 0, { time = 0.36, rotation = -20, zIndex = 5 })
		scene.impact(target.center)
	end)
	for i, hit in scene.hits do
		local at = if i == 1 then 0.31 else 0.38 + 0.36 * (i - 2) / math.max(1, #scene.hits - 2)
		FX.after(layer, at, function()
			hit.land()
			FX.pop(
				layer,
				"Cut",
				p.slash,
				hit.spot.center,
				0,
				{ time = 0.34, rotation = if i % 2 == 0 then 158 else 15, to = if i == 1 then 1.28 else 0.9 }
			)
			FX.pop(layer, "Hit", p.flash, hit.spot.center, 0.03, { time = 0.24, zIndex = 6 })
		end)
	end
	FX.after(layer, 0.82, function()
		FX.pop(layer, "Return", p.disc, portal, 0, { time = 0.43 })
		FX.showPose(flyer, scene.poses.ultimate)
		FX.tween(flyer.frame, 0.13, { Position = feet - UDim2.fromScale(0, h * 0.34) })
	end)
	FX.after(layer, 0.95, function()
		flyer.frame.Visible = false
	end)
	FX.after(layer, 1.04, function()
		FX.pop(layer, "Home", p.disc, FX.fromFeet(scene.home(), h, Vector2.new(0, 0.5)), 0, { time = 0.43 })
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end
return LimboStep
