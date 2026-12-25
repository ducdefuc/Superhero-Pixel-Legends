--!strict
-- Red Protector's Not on My Watch: he runs at the front enemies and drives his shield into the
-- ground, then throws it back to plant it in front of his team. It stays there, with a glint for each
-- hit it can still block (TankGround.block takes them away), until it breaks or the wave ends.

local FX = require(script.Parent.FighterScene)
local TankGround = require(script.Parent.TankGround)

local NotOnMyWatch = {}

local FEET = Vector2.new(0.5, 1)
local SLAM = 0.5
local TOSS = 0.9
local PLANT = 1.24

function NotOnMyWatch.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "NotOnMyWatch", 2.7)
	local g = FX.holder(scene.groundLayer, "ShieldCrack", 2.7)
	local place = TankGround.arm(scene, 4)
	local home = scene.home()
	local target = scene.targets[1]
	local under = FX.strikeFeet(scene, target, 0.12)
	local body = FX.flyer(h, scene.poses.attack, home)
	scene.setHidden(true, body)
	FX.after(h, 0.08, function()
		FX.hop(body, under, SLAM - 0.08, 0.2)
	end)
	FX.pop(h, "Arc", p.arc, FX.lerp(home, under, 0.7) - UDim2.fromScale(0, 0.2), 0.3, { to = 1.1, time = 0.24 })

	local ground = UDim2.fromScale(under.X.Scale + scene.hero.width * 0.3, under.Y.Scale)
	FX.after(h, SLAM, function()
		FX.showPose(body, scene.poses.ultimate)
		scene.impact(ground - UDim2.fromScale(0, 0.1))
	end)
	FX.pop(g, "Crack", p.crack, ground, SLAM, { from = 0.3, to = 1.25, time = 1.3 })
	FX.pop(h, "Slam", p.slam, ground, SLAM, { anchor = FEET, from = 0.3, to = 1, time = 0.5, zIndex = 5 })
	FX.pop(h, "Dust", p.dust, ground, SLAM + 0.12, { anchor = FEET, to = 1.3, time = 0.62, zIndex = 5 })
	for i, hit in scene.hits do
		local t = SLAM + 0.05 * (i - 1)
		FX.after(h, t, function()
			hit.land()
			scene.knockBack(hit.target, 0.3)
		end)
		FX.pop(h, "Spark", p.spark, hit.spot.center, t, { to = 1.1, time = 0.3, zIndex = 6 })
	end

	-- In the open between the two lines, behind whoever fights at the enemies'.
	local spot = UDim2.fromScale(scene.enemyFront - scene.hero.width * 1.6, home.Y.Scale)
	local hand = UDim2.fromScale(under.X.Scale, under.Y.Scale - scene.hero.height * 0.5)
	local planted = p.planted
	FX.after(h, TOSS, function()
		FX.showPose(body, scene.poses.attack)
	end)
	FX.arc(h, "Shield", p.shield, hand, spot - UDim2.fromScale(0, 0.06), 0.3, PLANT - TOSS + 0.12, TOSS, -720)
	FX.after(h, PLANT, function()
		TankGround.shield(place, planted, p.spark, spot)
		FX.pop(h, "Plant", p.burst, spot, 0, { anchor = FEET, from = 0.5, to = 0.95, time = 0.4, zIndex = 5 })
		scene.heal()
	end)
	FX.after(h, PLANT - 0.12, function()
		FX.showPose(body, scene.poses.idle)
		FX.hop(body, scene.home(), 0.34, 0.14)
	end)
	FX.after(h, PLANT + 0.24, function()
		body.frame:Destroy()
		scene.setHidden(false)
		scene.holdPose(0.35)
	end)
end

return NotOnMyWatch
