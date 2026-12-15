--!strict
local FX = require(script.Parent.FighterScene)
local Art = require(script.Parent.FighterEffects)
local m = {}
function m.play(scene: FX.Scene)
	local h = FX.holder(scene.effectLayer, "AllIn", 2.5)
	local p = scene.pieces
	scene.holdPose(1.45)
	Art.wash(h, Color3.fromRGB(56, 0, 60), 0.59, 1.22)
	local mid = FX.middle(scene.targets)
	local top = UDim2.fromScale(math.clamp(mid.X.Scale - 0.085, 0.31, 0.69), 0.315)
	local hand = scene.hand or "High Card"
	local scale = ({
		["High Card"] = 0.92,
		Pair = 1,
		["Two Pair"] = 1.09,
		["Three of a Kind"] = 1.18,
		Flush = 1.31,
		["Full House"] = 1.46,
		["Royal Flush"] = 1.68,
	})[hand] or 1
	for i, hit in scene.hits do
		local pos = hit.spot.center
		if hit.pass then
			FX.after(h, 1.23, hit.land)
			FX.pop(h, "Payoff", p.impact, pos, 1.21, { to = scale })
		else
			local t = 0.038 + i * 0.102
			FX.pop(h, "Deal", p.charged, scene.heroFront, t, { time = 0.16 })
			FX.throw(h, "Card", p.card, scene.heroFront, pos, 0.19, t, function()
				hit.land()
				FX.pop(h, "Charge", p.impact, pos, 0, { time = 0.25 })
				FX.arc(h, "Flip", p.charged, pos, top, 0.09, 0.19, 0, 210)
			end)
		end
	end
	FX.after(h, 0.58, function()
		Art.spin(h, p.spin, top, 1.28, -110, 0.71)
		FX.pop(h, "Hand", p.fan, top, 0, { to = 1.26, time = 0.78, zIndex = 4 })
		local title = Instance.new("TextLabel")
		title.Name = "HandName"
		title.Text = string.upper(hand)
		title.BackgroundTransparency = 1
		title.AnchorPoint = Vector2.new(0.5, 0.5)
		title.Position = top + UDim2.fromScale(0, 0.149)
		title.Size = UDim2.fromScale(0.37, 0.073)
		title.TextScaled = true
		title.TextColor3 = if scale >= 1.3 then Color3.fromRGB(255, 215, 42) else Color3.fromRGB(255, 224, 255)
		title.TextStrokeTransparency = 0
		title.Font = Enum.Font.Arcade
		title.ZIndex = 6
		title.Parent = h
		FX.grow(title, 0.32, 1, 0.16, Enum.EasingStyle.Back)
		FX.tween(title, 0.2, { TextTransparency = 1, TextStrokeTransparency = 1 }, nil, nil, 0.73)
	end)
	FX.after(h, 1.21, function()
		FX.pop(h, "AllIn", p.burst, mid, 0, { to = 1.44 * scale, time = 0.58, zIndex = 5 })
		scene.impact(mid)
	end)
end
return m
