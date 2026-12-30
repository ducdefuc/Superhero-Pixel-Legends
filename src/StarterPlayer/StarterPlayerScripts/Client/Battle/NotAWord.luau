--!strict
-- Dark Bolt's passive, Not a Word: an enemy is about to use its special and his sound rings close on its mouth ("Hush").
-- Whatever it was going to say, it doesn't.

local FX = require(script.Parent.FighterScene)

local NotAWord = {}

local GREY = Color3.fromRGB(214, 224, 236)
local NIGHT = Color3.fromRGB(4, 8, 26)

function NotAWord.update(layer: Frame, ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "NotAWord", 1.9)
	local g = FX.holder(ground, "NotAWordFloor", 1.9)
	local shade = FX.shade(g, NIGHT)
	FX.tween(shade, 0.15, { BackgroundTransparency = 0.4 })
	FX.tweenLater(0.75, shade, 0.5, { BackgroundTransparency = 1 })
	local mouth = FX.on(spot, Vector2.new(-0.05, 0.72))
	-- A finger up, on his side.
	context.strike()
	FX.pop(h, "Finger", p.hush, context.hero.center, 0, { from = 0.3, to = 1.1, time = 0.4, zIndex = 5 })
	local hush = p.hush
	if hush then
		local size = math.max(0.45, spot.height * 0.42 / hush.size.Y.Scale)
		for i = 0, 2 do
			FX.after(h, 0.1 * i, function()
				local art = FX.image("Hush", hush, 9, h)
				art.Position = mouth
				art.Rotation = 60 * i
				FX.grow(art, size * 3, size * (1 - 0.22 * i), 0.24, Enum.EasingStyle.Quad)
				FX.tween(art, 1.1, { Rotation = 60 * i + (if i % 2 == 0 then 90 else -90) })
				FX.fade(art, 0.25, 0.95)
			end)
		end
	end
	FX.say(h, "...", FX.on(spot, Vector2.new(-0.1, 1)) - UDim2.fromScale(0, 0.04), 0.15, GREY, 0.32, 1.2)
	FX.after(h, 0.3, function()
		FX.carry(h, spot, 0.7, function(s)
			return UDim2.fromScale(0.005 * math.sin(s * 60) * (1 - s), 0), 0
		end)
	end)
end

return NotAWord
