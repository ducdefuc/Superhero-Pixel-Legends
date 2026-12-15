--!strict
local FX = require(script.Parent.FighterScene)
local feet = Vector2.new(0.5, 1)
local ObsidianEruption = {}

-- The aura follows the tank until his taunt ends. The delayed blast picks fresh targets.
function ObsidianEruption.glow(root: Frame, piece: FX.Piece?)
	local old = root:FindFirstChild("MoltenFloor")
	if old then
		old:Destroy()
	end
	if not piece then
		return
	end
	local floor = FX.image("MoltenFloor", piece, 1, root)
	floor.Position = UDim2.fromScale(0.5, 0.96)
	floor.Size = UDim2.fromScale(1.45, 0.28)
end

function ObsidianEruption.blast(layer: Frame, p: { [string]: FX.Piece }, spots: { FX.Spot })
	local h = FX.holder(layer, "LavaBurst", 1.4)
	for i, spot in spots do
		local t = (i - 1) * 0.026
		FX.rise(h, "Fissure", p.eruption, spot.feet, t, { rise = 0.13, hold = 0.23, sink = 0.29 }, 3)
		FX.pop(h, "Lava", p.flare, spot.center, t, { to = 1.5, zIndex = 5 })
		for side = -1, 1, 2 do
			FX.arc(
				h,
				"Cinder",
				p.ember,
				spot.center,
				spot.feet + UDim2.fromScale(0.055 * side, 0),
				0.18,
				0.68,
				t,
				180 * side
			)
		end
	end
end

function ObsidianEruption.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "AxePlant", 2)
	local g = FX.holder(scene.groundLayer, "Fault", 2)
	local p = scene.pieces
	scene.holdPose(0.53)
	local plant = scene.hero.feet + UDim2.fromScale(scene.hero.width * 0.55, 0)
	FX.pop(h, "Downstroke", p.cleave, plant, 0.27, { anchor = feet, time = 0.29, to = 1.35 })
	FX.pop(h, "Axe", p.plant, plant, 0.46, { anchor = feet, time = 1, from = 0.82 })
	FX.after(h, 0.46, function()
		scene.impact(plant)
		scene.heal()
		local root = scene.hero.root
		if root then
			ObsidianEruption.glow(root, p.fault)
		end
	end)
	for i, hit in scene.hits do
		local t = 0.55 + 0.069 * (i - 1)
		FX.pop(g, "Cracks", p.fault, hit.spot.feet, t, { time = 1.05 })
		FX.pop(h, "Spall", p.flare, hit.spot.feet, t, { anchor = feet, time = 0.49 })
		FX.after(h, t, hit.land)
	end
end
return ObsidianEruption
