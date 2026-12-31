--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local SkinLooks = require(script.Parent.SkinLooks)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "CometRun", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, SkinLooks.wash(scene, Color3.fromRGB(1, 8, 37)), 0.72, 1.57)
	for i = 1, 47 do
		FX.pop(
			h,
			"Star",
			p.star,
			UDim2.fromScale((i * 37 % 97) / 97, (i * 17 % 51) / 67),
			i % 9 * 0.069,
			{ time = 0.84, to = 0.25 + (i % 5) * 0.12 }
		)
	end
	local hand = scene.hero.center
	local far = UDim2.fromScale(0.99, hand.Y.Scale - 0.06)
	local surfer = FX.flyer(h, scene.poses.ultimate, scene.home())
	scene.setHidden(true, surfer)
	FX.hop(surfer, UDim2.fromScale(0.48, -0.1), 0.18, 0.06)
	for pass = 1, 3 do
		local t = 0.16 + (pass - 1) * 0.261
		local start = UDim2.fromScale(0.46 + 0.075 * pass, -0.035)
		local finish = UDim2.fromScale(0.89, 0.82)
		FX.after(h, t, function()
			surfer.frame.Position = start
			FX.tween(surfer.frame, 0.17, { Position = finish }, Enum.EasingStyle.Linear)
			FX.tweenLater(
				0.18,
				surfer.frame,
				0.078,
				{ Position = if pass == 3 then scene.home() else UDim2.fromScale(1.11, 0.88) }
			)
		end)
		FX.throw(h, "Comet", p.comet, start, finish, 0.19, t, function()
			FX.pop(h, "Turn", p.turn, finish, 0, { time = 0.29 })
		end, 0)
	end
	FX.after(h, 0.96, function()
		scene.setHidden(false)
		surfer.frame:Destroy()
	end)
	FX.throw(h, "Board", p.board, hand, far, 0.29, 0.96, function()
		FX.pop(h, "Trail", p.trail, far, 0)
		FX.throw(h, "Return", p.board, far, hand, 0.29, 0, function()
			FX.pop(h, "Catch", p.catch, hand, 0, { to = 1.22 })
			scene.impact(hand)
		end)
	end)
	for _, hit in scene.hits do
		local pass = hit.pass or 1
		local pos = hit.spot.center
		local f = math.clamp((pos.X.Scale - hand.X.Scale) / math.max(0.15, 0.99 - hand.X.Scale), 0, 1)
		local t = if pass == 5
			then 1.25 + 0.29 * (1 - f)
			elseif pass == 4 then 0.96 + 0.29 * f
			else 0.22 + 0.261 * (pass - 1) + 0.14 * f
		FX.after(h, t, hit.land)
		FX.pop(h, "Nova", p.burst, pos, t, { time = 0.23, to = 0.73 })
	end
end
return m
