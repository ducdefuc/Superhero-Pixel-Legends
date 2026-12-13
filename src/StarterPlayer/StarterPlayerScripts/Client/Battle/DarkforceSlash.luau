--!strict
-- Mister Positive plants just outside the line. The sword releases a black-and-white
-- crescent whose leading edge crosses each target as its hit lands.
local FX = require(script.Parent.FighterScene)

local DarkforceSlash = {}

function DarkforceSlash.play(scene: FX.Scene)
	local p = scene.pieces
	local layer = FX.holder(scene.effectLayer, "DarkforceSlash", 2.85)
	local home = scene.home()
	local h = scene.hero.height
	local front = scene.targets[1]
	local flyer = FX.flyer(layer, scene.poses.idle, home)
	scene.setHidden(true, flyer)
	local guard = FX.fromFeet(FX.strikeFeet(scene, front, 0), h, Vector2.new(-0.5, 0))
	local stance = FX.fromFeet(guard, h, Vector2.new(0.16, 0))
	local raised = FX.fromFeet(guard, h, Vector2.new(0.48, 0.98))
	local tip = FX.fromFeet(stance, h, Vector2.new(0.55, 0.63))
	local shade = FX.shade(layer, Color3.fromRGB(16, 9, 36))
	shade.BackgroundTransparency = 1
	FX.tween(shade, 0.48, { BackgroundTransparency = 0.52 })
	FX.hop(flyer, guard, 0.34, h * 0.38)
	FX.after(layer, 0.28, function()
		FX.showPose(flyer, scene.poses.ultimate)
	end)
	FX.pop(layer, "SwordLight", p.gleam, raised, 0.34, { time = 0.38, zIndex = 6 })
	for i = 1, 6 do
		local angle = i * math.pi / 3
		local start = FX.fromFeet(guard, h, Vector2.new(0.48 + math.cos(angle) * 0.64, 0.98 + math.sin(angle) * 0.52))
		FX.throw(layer, "Gather", p.shard, start, raised, 0.24, 0.28 + i * 0.018, function() end)
	end
	FX.after(layer, 0.59, function()
		FX.tween(flyer.frame, 0.12, { Position = stance }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	FX.after(layer, 0.69, function()
		FX.showPose(flyer, scene.poses.attack)
	end)
	FX.pop(layer, "SwordArc", p.cut, tip, 0.68, { time = 0.32, zIndex = 5 })
	local release = 0.76
	local flight = 0.79
	local center = FX.middle(scene.targets)
	local back = scene.targets[#scene.targets].center.X.Scale
	local finish = math.max(back + scene.hero.width, tip.X.Scale + scene.hero.width * 2)
	local span = finish - tip.X.Scale
	local function wave(name: string, piece: FX.Piece, delay: number)
		FX.after(layer, release + delay, function()
			local arc = FX.image(name, piece, 3, layer)
			arc.AnchorPoint = Vector2.new(0.95, 0.5)
			arc.Position = UDim2.fromScale(tip.X.Scale, center.Y.Scale)
			FX.grow(arc, 0.48, 1, 0.18)
			FX.tween(arc, flight, { Position = UDim2.fromScale(finish, center.Y.Scale) }, Enum.EasingStyle.Linear)
			FX.fade(arc, 0.18, flight - 0.03)
		end)
	end
	wave("Darkforce", p.slash, 0)
	wave("Echo", p.echo, 0.11)
	for i, hit in scene.hits do
		local at = release + flight * math.clamp((hit.spot.center.X.Scale - tip.X.Scale) / span, 0, 1)
		FX.after(layer, at, function()
			hit.land()
			if i == #scene.hits then
				scene.impact(hit.spot.center)
			end
			FX.pop(
				layer,
				"Rift",
				p.burst,
				hit.spot.center,
				0,
				{ time = 0.4, rotation = if i % 2 == 1 then 0 else 85, zIndex = 6 }
			)
			for side = -1, 1, 2 do
				local to = FX.on(hit.spot, Vector2.new(0.6 * side, 0))
				FX.arc(layer, "Fragment", p.shard, hit.spot.center, to, h * 0.56, 0.44, 0, side * 240)
			end
		end)
	end
	FX.after(layer, 1.57, function()
		FX.tween(shade, 0.39, { BackgroundTransparency = 1 })
		FX.showPose(flyer, scene.poses.idle)
		FX.hop(flyer, scene.home(), 0.4, h * 0.42)
	end)
	FX.after(layer, 1.99, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return DarkforceSlash
