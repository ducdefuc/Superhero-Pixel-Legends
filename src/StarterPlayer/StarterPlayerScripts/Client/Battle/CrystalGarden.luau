--!strict
-- Bokpai's Crystal Garden: both fists into the ground. Crystals run to the enemies and go up under them, the
-- biggest one last, with lightning between the tips. The splinters that lie about go up with them
-- (RoughEdges' "Garden").

local FX = require(script.Parent.FighterScene)

local CrystalGarden = {}

-- RoughEdges waits for it too.
CrystalGarden.SLAM = 0.34

local SLAM = CrystalGarden.SLAM
local FEET = Vector2.new(0.5, 1)

function CrystalGarden.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "CrystalGarden", 2.6)
	local g = FX.holder(scene.groundLayer, "CrystalGardenFloor", 2.6)
	local home = scene.home()
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	FX.after(h, 0.05, function()
		FX.hop(flyer, home, SLAM - 0.05, 0.13)
	end)
	FX.after(h, 0.95, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	FX.pop(h, "Charge", p.flash, scene.onHero(Vector2.new(0, 1)), 0.05, { from = 0.2, to = 0.9, time = 0.28 })

	-- The fists.
	local fists = scene.onHero(Vector2.new(0.4, 0.05))
	FX.pop(g, "Ring", p.ring, home, SLAM, { from = 0.2, to = 1.35, time = 0.5 })
	FX.pop(h, "Slam", p.flash, fists, SLAM, { from = 0.3, to = 1.4, time = 0.3, zIndex = 6 })
	FX.pop(g, "Crown", p.crown, home, SLAM, { from = 0.4, to = 1, time = 0.6, anchor = FEET })
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local gone = { rise = 0.08, hold = 0.32, sink = 0.2 }
	local steps = 5
	for i = 1, steps do
		local x = home.X.Scale
			+ scene.hero.width * 0.6
			+ (left - home.X.Scale - scene.hero.width * 0.6) * i / (steps + 1)
		local y = home.Y.Scale + (floor - home.Y.Scale) * i / (steps + 1)
		local piece = if i % 2 == 0 then p.twin else p.stub
		FX.rise(h, "Path", piece, UDim2.fromScale(x, y), SLAM + 0.035 * i, gone, 4, 0.55 + 0.07 * i)
	end

	-- Under every one of them, from the front to the back.
	local order = {}
	for index = 1, #scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local kinds = { p.spike, p.twin, p.cluster }
	local stay = { rise = 0.1, hold = 0.6, sink = 0.22 }
	local first = SLAM + 0.035 * steps + 0.06
	for i, index in order do
		local spot = scene.targets[index]
		local t = first + 0.055 * (i - 1)
		local piece = kinds[(i - 1) % 3 + 1]
		FX.rise(h, "Crystal", piece, spot.feet + UDim2.fromScale(0, 0.012), t, stay, 6, 0.85 + 0.08 * i)
		FX.pop(h, "Bits", p.shards, spot.center, t + 0.06, { from = 0.4, to = 1.25, time = 0.4, zIndex = 8 })
		FX.after(h, t + 0.05, function()
			for _, hit in FX.hitsOn(scene, index) do
				hit.land()
			end
			FX.carry(h, spot, 0.4, function(s)
				return UDim2.fromScale(0, -0.055 * math.sin(s * math.pi)), 9 * math.sin(s * math.pi)
			end)
		end)
	end

	-- The big one.
	local last = first + 0.055 * #order + 0.05
	local middle = UDim2.fromScale((left + right) / 2, floor + 0.02)
	FX.rise(h, "Giant", p.giant, middle, last, { rise = 0.13, hold = 0.5, sink = 0.25 }, 7, 1.02)
	FX.after(h, last + 0.07, function()
		scene.impact(middle - UDim2.fromScale(0, 0.12))
	end)
	FX.pop(g, "Under", p.ring, middle, last + 0.05, { from = 0.4, to = 1.7, time = 0.6 })
	for i = 0, 3 do
		local x = left + (right - left) * i / 3
		FX.pop(h, "Arc", p.arc, UDim2.fromScale(x, floor - 0.16 - 0.03 * (i % 2)), last + 0.1 + 0.07 * i, {
			from = 0.7,
			to = 1.1,
			time = 0.2,
			zIndex = 9,
			rotation = 70 * i,
		})
	end
end

return CrystalGarden
