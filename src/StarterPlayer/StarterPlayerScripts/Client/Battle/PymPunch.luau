--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local PymPunch = {}

function PymPunch.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "PymPunch", 2.5)
	local g = FX.holder(scene.groundLayer, "Stomp", 2.5)
	local main = scene.hits[1]
	local target = main.spot
	local home = scene.home()
	local under = target.feet - UDim2.fromScale(0.056, 0)
	local body = FX.flyer(h, scene.poses.idle, home)
	scene.setHidden(true, body)
	FX.tween(body.frame, 0.19, { Size = p.tiny.size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	FX.pop(h, "Reticle", p.lock, target.center, 0.06, { from = 1.9, to = 0.84, time = 0.63 })
	FX.after(h, 0.19, function()
		body.picture.Visible = false
		local tiny = FX.image("Tiny", p.tiny, 5, body.frame)
		tiny.Size = UDim2.fromScale(1, 1)
		tiny.Position = UDim2.fromScale(0.5, 0.5)
		FX.tween(body.frame, 0.27, { Position = under }, Enum.EasingStyle.Linear)
		FX.after(h, 0.27, function()
			tiny.Image = p.growing.image
			FX.tween(body.frame, 0.12, { Size = p.growing.size })
		end)
		FX.after(h, 0.39, function()
			tiny:Destroy()
		end)
	end)
	for i = 1, 4 do
		FX.pop(
			h,
			"Dash",
			p.zip,
			FX.lerp(home, under, i / 5),
			0.19 + i * 0.048,
			{ anchor = feet, time = 0.2, to = 0.58, rotation = 26 }
		)
	end
	local giant = scene.poses.ultimate.size
	FX.after(h, 0.58, function()
		FX.showPose(body, scene.poses.ultimate)
		body.picture.Visible = true
		FX.tween(body.frame, 0.18, {
			Size = UDim2.fromScale(giant.X.Scale * 1.52, giant.Y.Scale * 1.52),
			Position = under - UDim2.fromScale(0, 0.1),
		}, Enum.EasingStyle.Back)
	end)
	FX.pop(h, "Uppercut", p.uppercut, target.feet, 0.6, { anchor = feet, time = 0.35, zIndex = 6, to = 1.1 })
	FX.after(h, 0.71, function()
		main.land()
		scene.knockBack(main.target, 0.45)
	end)
	FX.tweenLater(0.88, body.frame, 0.18, { Position = under }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	-- Keep the growth and the uppercut readable before the impact flash.
	FX.after(h, 1.05, function()
		scene.impact(target.center)
	end)
	FX.pop(g, "Crater", p.crack, under, 1.05, { to = 1.5, time = 0.84 })
	FX.pop(h, "Stomp", p.stomp, under, 1.05, { anchor = feet })
	FX.pop(g, "Wave", p.wave, under, 1.05, { from = 0.08, to = 1.7, time = 0.6 })
	for i, hit in scene.hits do
		if i == 1 then
			continue
		end
		local t = 1.07 + math.abs(hit.spot.center.X.Scale - target.center.X.Scale) * 0.32
		FX.pop(h, "Spike", p.stomp, hit.spot.feet, t, { anchor = feet, to = 0.71, time = 0.39 })
		FX.after(h, t, hit.land)
	end
	FX.after(h, 1.16, function()
		FX.showPose(body, scene.poses.idle)
		FX.tween(body.frame, 0.24, { Size = scene.poses.idle.size })
		FX.hop(body, scene.home(), 0.33, 0.12)
	end)
	FX.after(h, 1.5, function()
		body.frame:Destroy()
		scene.setHidden(false)
	end)
end
return PymPunch
