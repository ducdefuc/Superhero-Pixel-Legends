--!strict
-- Savage Maneater's Nine Lives: he's in the air and stays there, from one enemy to the next, with another claw
-- mark each time and a number that counts his lives down. The last one is all of them at once.

local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)

local NineLives = {}

local FIRST, SLOWEST, QUICKER = 0.24, 0.21, 0.012
-- The last one: up, and down.
local UP, DOWN = 0.22, 0.12
local LIVES = 9
local FEET = Vector2.new(0.5, 1)
local GOLD = Color3.fromRGB(255, 214, 92)

function NineLives.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "NineLives", 3)
	local g = FX.holder(scene.groundLayer, "NineLivesFloor", 3)
	local home = scene.home()
	local tall = scene.hero.height
	local flyer = FX.flyer(h, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	scene.heal()
	FX.pop(g, "Dust", p.dust, home, 0.05, { from = 0.4, to = 1, time = 0.4, anchor = FEET })
	FX.pop(h, "Bits", p.bits, scene.hero.center, 0, { from = 0.5, to = 1.4, time = 0.35, zIndex = 6 })

	local marks = { p.fan, p.rake, p.hook, p.fall, p.sweep, p.wave, p.cross, p.flurry }
	local count = #scene.hits
	local t, side = FIRST, -1
	for i, hit in scene.hits do
		local spot = hit.spot
		-- He lands on nobody: past the enemy's head on one side, then on the other.
		local at = UDim2.fromScale(spot.center.X.Scale + side * spot.width * 0.5, spot.center.Y.Scale + tall * 0.12)
		local way = if side < 0 then 1 else -1
		if i < count then
			local gap = SLOWEST - QUICKER * i
			FX.after(h, t - gap * 0.55, function()
				local pose = if i % 2 == 0 then scene.poses.attack else scene.poses.ultimate
				FX.showPose(flyer, FX.facing(pose, 1, way))
				FX.hop(flyer, at, gap * 0.55, 0.07)
			end)
			FX.after(h, t, function()
				hit.land()
				FX.carry(h, spot, 0.16, function(s)
					return UDim2.fromScale(0.012 * way * math.sin(s * math.pi), 0), 9 * way * math.sin(s * math.pi)
				end)
			end)
			FX.pop(h, "Mark", marks[(i - 1) % #marks + 1], spot.center, t, {
				from = 0.4,
				to = 0.95 + 0.06 * i,
				time = 0.34,
				zIndex = 7,
				rotation = way * (6 * i % 25),
			})
			FX.say(
				h,
				tostring(LIVES + 1 - i),
				at - UDim2.fromScale(0, tall * 1.2 + 0.06),
				0.1 + 0.005 * i,
				GOLD,
				t,
				gap + 0.06
			)
			t += gap
			side = -side
			continue
		end
		-- All of them at once.
		local over = UDim2.fromScale(spot.center.X.Scale, spot.feet.Y.Scale - 0.42)
		FX.after(h, t - 0.1, function()
			FX.showPose(flyer, scene.poses.ultimate)
			FX.tween(flyer.frame, UP, { Position = over })
		end)
		FX.say(h, "1", over - UDim2.fromScale(0, tall * 1.2 + 0.05), 0.17, GOLD, t, UP + 0.1)
		Art.wash(g, Color3.fromRGB(38, 20, 4), 0.55, t + UP + DOWN + 0.35)
		local down = t - 0.1 + UP + 0.06
		FX.after(h, down, function()
			FX.showPose(flyer, scene.poses.attack)
			local under = spot.feet - UDim2.fromScale(spot.width * 0.3, 0)
			FX.tween(flyer.frame, DOWN, { Position = under }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		local land = down + DOWN
		FX.after(h, land, function()
			hit.land()
			scene.impact(spot.center)
			FX.carry(h, spot, 0.5, function(s)
				return UDim2.fromScale(0, -0.1 * math.sin(s * math.pi)), 25 * math.sin(s * math.pi)
			end)
		end)
		FX.pop(h, "Lattice", p.lattice, spot.center, land - 0.03, { from = 0.4, to = 1.5, time = 0.3, zIndex = 8 })
		FX.pop(h, "Nova", p.nova, spot.center, land, { from = 0.25, to = 1.9, time = 0.75, zIndex = 9 })
		FX.pop(h, "Bits", p.bits, spot.center, land + 0.05, { from = 0.8, to = 4, time = 0.6, zIndex = 10 })
		for k = -1, 1, 2 do
			local foot = spot.feet + UDim2.fromScale(0.06 * k, 0.01)
			FX.pop(g, "Dust", p.dust, foot, land + 0.02, { from = 0.4, to = 1.3, time = 0.6, anchor = FEET })
		end
		FX.after(h, land + 0.42, function()
			FX.showPose(flyer, FX.facing(scene.poses.ultimate, 1, -1))
			FX.hop(flyer, scene.home(), 0.28, 0.16)
		end)
		FX.after(h, land + 0.7, function()
			flyer.frame:Destroy()
			scene.setHidden(false)
		end)
	end
end

return NineLives
