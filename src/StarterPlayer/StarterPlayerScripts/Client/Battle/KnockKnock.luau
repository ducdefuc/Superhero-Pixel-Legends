--!strict
-- Wonder Skroll Lieutenant's Knock, Knock: the hexagon dome comes down over the line. His arm goes round it once,
-- looking for the spot, and knocks twice. Then the burning fist goes through, and the dome breaks over all of them.

local FX = require(script.Parent.FighterScene)
local BattleLayout = require(script.Parent.BattleLayout)

local KnockKnock = {}

local SHUT, REACH = 0.2, 0.32
local ROUND = 0.36
local KNOCK = 0.11
local PUNCH = 0.13
local FEET = Vector2.new(0.5, 1)
local TEAL = Color3.fromRGB(126, 246, 255)

function KnockKnock.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "KnockKnock", 3)
	local g = FX.holder(scene.groundLayer, "KnockKnockFloor", 3)
	scene.holdPose(1.7)
	local left, right, floor = FX.span(scene.targets, scene.hero)
	local wide = math.max(right - left + 0.17, 0.3)
	local x = (left + right) / 2
	local foot = UDim2.fromScale(x, floor + 0.035)
	local high = 0.3
	local dome = p.dome
	local shell: ImageLabel? = nil
	if dome then
		-- As wide as the line, and as high as that makes it (but not over the top of the screen).
		high = math.min(wide * BattleLayout.ASPECT * 0.55, 0.52)
		local art = FX.image("Dome", dome, 6, h)
		art.AnchorPoint = FEET
		art.Size = UDim2.fromScale(wide, high)
		art.Position = foot - UDim2.fromScale(0, 0.55)
		art.ImageTransparency = 0.25
		FX.tween(art, SHUT, { Position = foot }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		shell = art
	end
	FX.pop(g, "Shut", p.ring, foot, SHUT, { from = 0.5, to = 1.3, time = 0.5 })

	-- Round it: in front of it one way, behind it the other.
	local hand = scene.onHero(Vector2.new(0.4, 0.55))
	local door = UDim2.fromScale(x - wide / 2 + 0.012, floor - high * 0.34)
	local fist = p.knuckle
	if fist then
		local sleeve: ImageLabel? = nil
		FX.after(h, REACH - 0.1, function()
			if p.arm then
				local art = FX.beam(h, "Arm", p.arm, hand, door, 0.8, 7, 0.1)
				sleeve = art
			end
		end)
		FX.after(h, REACH, function()
			if sleeve then
				sleeve:Destroy()
			end
			local art = FX.image("Fist", fist, 8, h)
			art.Size = UDim2.fromScale(fist.size.X.Scale * 0.8, fist.size.Y.Scale * 0.8)
			local dropped = 0
			FX.travel(h, ROUND, function(t)
				if not art.Parent then
					return
				end
				local turn = math.pi + 2 * math.pi * t
				art.Position = UDim2.fromScale(
					x + math.cos(turn) * (wide / 2 + 0.01),
					floor - high * 0.34 - math.sin(turn) * high * 0.34
				)
				art.ZIndex = if math.sin(turn) < 0 then 8 else 4
				art.Rotation = 360 * t
				if t * 9 >= dropped then
					dropped += 1
					FX.pop(h, "Trail", p.shield, art.Position, 0, {
						from = 0.3,
						to = 0.4,
						time = 0.22,
						zIndex = art.ZIndex - 1,
					})
				end
				if t >= 1 then
					art:Destroy()
				end
			end)
		end)
	end

	-- Knock. Knock.
	local knocks = REACH + ROUND + 0.02
	for i = 0, 1 do
		local t = knocks + (KNOCK + 0.05) * i
		FX.throw(h, "Knock", fist, hand, door, KNOCK, t, function()
			if shell and shell.Parent then
				shell.ImageTransparency = 0
				FX.tween(shell, 0.12, { ImageTransparency = 0.25 })
			end
		end, 0)
		FX.say(h, "KNOCK", door - UDim2.fromScale(0.02, 0.13 + 0.075 * i), 0.08, TEAL, t + KNOCK, 0.3)
		FX.pop(h, "Tap", p.loop, door, t + KNOCK, { from = 0.2, to = 0.45, time = 0.24, zIndex = 9 })
	end

	-- And in.
	local go = knocks + 2 * (KNOCK + 0.05) + 0.12
	local middle = UDim2.fromScale(x, floor - high * 0.36)
	FX.pop(h, "Fire", p.fist, hand, go - 0.12, { from = 0.2, to = 0.9, time = 0.16, zIndex = 9 })
	if p.super then
		FX.after(h, go, function()
			local art = FX.image("Through", p.super, 10, h)
			art.Position = hand
			FX.grow(art, 0.5, 1.1, PUNCH)
			FX.tween(art, PUNCH, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FX.fade(art, 0.2, PUNCH + 0.05)
		end)
	end
	local open = go + PUNCH
	FX.after(h, open, function()
		if shell then
			shell:Destroy()
		end
		scene.impact(middle)
	end)
	FX.pop(h, "Boom", p.boom, middle, open, { from = 0.3, to = 1.7, time = 0.7, zIndex = 9 })
	FX.pop(g, "Ring", p.ring, foot, open, { from = 0.5, to = 2, time = 0.7 })
	-- The dome comes down in pieces.
	for i = -4, 4 do
		local share = i / 4
		local from = UDim2.fromScale(x + share * wide / 2, floor - high * (1 - share * share) * 0.95)
		local to = UDim2.fromScale(from.X.Scale + 0.05 * share, floor + 0.02)
		FX.arc(h, "Pane", if i % 2 == 0 then p.shield else p.rocks, from, to, 0.05, 0.5, open + 0.02, 200 * share)
	end
	for i, hit in scene.hits do
		local t = open + 0.03 * (i - 1)
		FX.after(h, t, function()
			hit.land()
			FX.carry(h, hit.spot, 0.42, function(s)
				return UDim2.fromScale(0.02 * math.sin(s * math.pi), -0.06 * math.sin(s * math.pi)),
					18 * math.sin(s * math.pi)
			end)
		end)
		FX.pop(h, "Hit", p.boom, hit.spot.center, t, { from = 0.2, to = 0.6, time = 0.35, zIndex = 8 })
	end

	-- The door's open: everybody in.
	FX.after(h, open + 0.22, scene.heal)
	for i, spot in FX.living(scene) do
		local on = FX.riding(scene.effectLayer, spot, "KnockKnockGo", 1.8)
		FX.pop(on, "Go", p.loop, spot.center, open + 0.2 + 0.04 * i, { from = 0.3, to = 0.65, time = 0.45 })
	end
end

return KnockKnock
