--!strict
local FX = require(script.Parent.FighterScene)
local Mimic = { noHits = true }
function Mimic.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "Mimic", 2.52)
	local color = scene.mirrorColor or Color3.fromRGB(255, 172, 54)
	local focus = scene.hero.center - UDim2.fromScale(0, scene.hero.height * 0.86)
	local center = FX.middle(if #scene.targets > 0 then scene.targets else scene.screenEnemies or {})
	scene.holdPose(1.43)
	local guard = FX.image("MirrorGuard", p.guard, 3, h)
	guard.Position = focus
	FX.grow(guard, 0.3, 1.55, 0.24, Enum.EasingStyle.Back)
	FX.fade(guard, 0.23, 0.42)
	if scene.mirrorIcon then
		local face = FX.image("Reflection", scene.mirrorIcon, 4, h)
		face.Position = focus
		FX.grow(face, 0.18, 1, 0.25)
		FX.fade(face, 0.18, 0.42)
	end
	FX.pop(h, "MirrorFlash", p.spark, focus, 0.35, { time = 0.28, to = 2.24, zIndex = 5 })
	local function cast(pos: UDim2, t: number, blade: boolean, land: () -> ())
		local from = if blade then scene.heroFront else focus
		FX.after(h, t, function()
			local trail = FX.stretch(h, "Echo", p.cross, from, pos, 0.19, 2)
			trail.ImageColor3 = color
			FX.fade(trail, 0.21, 0.075)
		end)
		FX.throw(h, "Imitation", if blade then p.blade else p.shield, from, pos, 0.215, t, function()
			land()
			FX.pop(
				h,
				"Clash",
				if blade then p.cross else p.flash,
				pos,
				0,
				{ time = 0.29, to = 1.08, rotation = if blade then 21 else -11 }
			)
		end)
	end
	for i, hit in scene.hits do
		cast(hit.spot.center, 0.42 + 0.71 * (i - 1) / math.max(1, #scene.hits - 1), i % 2 == 0, hit.land)
	end
	if #scene.hits == 0 then
		cast(center, 0.55, false, function() end)
	end
	FX.after(h, if #scene.hits <= 1 then 0.78 else 1.34, function()
		scene.impact(center)
		scene.heal()
		FX.pop(h, "Shatter", p.cross, center, 0, { time = 0.38, to = 1.68 })
	end)
end
return Mimic
