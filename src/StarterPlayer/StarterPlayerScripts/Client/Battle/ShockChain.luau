--!strict
-- The raised grapple anchors the swing. The line stays attached to her moving hand.
local RunService = game:GetService("RunService")
local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

local ShockChain = {}

function ShockChain.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "WidowsLine", 2.7)
	local home = scene.home()
	local h = scene.hero.height
	local hits = scene.hits
	local final = if #hits > #scene.targets then hits[#hits] else nil
	local last = final or hits[#hits]
	local goal = FX.strikeFeet(scene, last.spot, 0.36)
	local hand = Vector2.new(0.26, 0.56)
	local start = FX.fromFeet(home, h, hand)
	local anchor = UDim2.fromScale((home.X.Scale + goal.X.Scale) / 2, math.max(0.08, home.Y.Scale - 2.85 * h))
	scene.holdPose(0.32)
	FX.throw(layer, "Hook", p.hook, start, anchor, 0.2, 0.06, function()
		FX.pop(layer, "Pin", p.pin, anchor, 0, { time = 1.1, to = 1.5 })
	end)
	local flyer = FX.flyer(layer, scene.poses.attack, home)
	flyer.frame.Visible = false
	FX.after(layer, 0.26, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		local cable = FX.stretch(layer, "Grapple", p.cable, anchor, start, 0.23, 1)
		local began = SceneClock.clock()
		local connection: RBXScriptConnection
		connection = SceneClock.connect(RunService.Heartbeat, function()
			local t = math.min((SceneClock.clock() - began) / 1.04, 1)
			if not layer.Parent or t >= 1 then
				connection:Disconnect()
				cable:Destroy()
				if layer.Parent then
					flyer.frame.Position = goal
					flyer.picture.Rotation = 0
					FX.showPose(flyer, scene.poses.ultimate)
				end
				return
			end
			local u = (1 - math.cos(t * math.pi)) * 0.5
			local feet = FX.lerp(home, goal, u) - UDim2.fromScale(0, math.sin(t * math.pi) * h * 1.25)
			flyer.frame.Position = feet
			flyer.picture.Rotation = -24 + u * 50
			local grip = FX.fromFeet(feet, h, hand)
			cable.Position = FX.lerp(anchor, grip, 0.5)
			cable.Rotation = FX.angle(layer, anchor, grip)
			cable.Size = UDim2.fromScale(FX.length(layer, anchor, grip), cable.Size.Y.Scale)
		end)
	end)
	for i, hit in hits do
		if hit == final then
			break
		end
		local at = 0.62 + 0.52 * i / #scene.targets
		FX.after(layer, at, function()
			local grip = FX.fromFeet(flyer.frame.Position, h, hand)
			local link = FX.stretch(layer, "BatonArc", p.cable, grip, hit.spot.center, 0.75, 3)
			FX.fade(link, 0.14, 0.05)
			FX.pop(layer, "Shock", p.fork, hit.spot.center, 0, { time = 0.28, rotation = i * 37 })
			hit.land()
		end)
	end
	FX.after(layer, 1.36, function()
		local at = last.spot.center
		FX.pop(layer, "Cross", p.cross, at, 0, { time = 0.52, to = 1.18, zIndex = 5 })
		FX.pop(layer, "Contact", p.snap, at, 0.05, { time = 0.3 })
		if final then
			final.land()
		end
		scene.impact(at)
	end)
	FX.after(layer, 1.6, function()
		FX.pop(layer, "Wake", p.wake, goal - UDim2.fromScale(0, h * 0.4), 0, { rotation = 180, time = 0.34 })
		FX.hop(flyer, scene.home(), 0.42, h * 0.7)
		FX.tween(flyer.picture, 0.42, { Rotation = -360 })
	end)
	FX.after(layer, 2.03, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return ShockChain
