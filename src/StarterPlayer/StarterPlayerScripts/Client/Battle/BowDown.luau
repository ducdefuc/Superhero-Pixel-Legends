--!strict
-- Canto's passive, Bow Down: a ring comes down over an enemy that has lost half its HP, and it bows. The ring
-- stays over its head until it falls.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local BowDown = {}

local CROWN = "BowRing"
local DOWN = 0.12

function BowDown.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local ring = p.ring or p.green
	local over = FX.on(spot, Vector2.new(0, 1.02))
	local h = FX.riding(layer, spot, "Bow", 1)
	FX.throw(h, "Down", ring, over - UDim2.fromScale(0, 0.16), over, DOWN, 0, function() end, 0)
	FX.pop(h, "Ring", p.whirl or p.cross, over, DOWN, { from = 0.4, to = 1.1, time = 0.34, zIndex = 6 })
	FX.pop(h, "Bits", p.bits or p.twinkle, over, DOWN + 0.03, { from = 0.5, to = 1.7, time = 0.34, zIndex = 7 })
	FX.after(h, DOWN, function()
		-- (Its battle holds it for that long.)
		FX.carry(FX.holder(layer, "Bowing", 0.7), spot, 0.5, function(t)
			local s = math.sin(math.min(1, t * 1.02) * math.pi)
			return UDim2.fromScale(-0.012 * s, 0.03 * s), -38 * s
		end)
		local root = spot.root
		if ring == nil or root == nil or root.Parent == nil or root:FindFirstChild(CROWN) or not FX.standing(spot) then
			return
		end
		local art = FX.image(CROWN, ring, 5, root)
		art.Size = UDim2.fromScale(ring.size.X.Scale * 0.72 / spot.width, ring.size.Y.Scale * 0.72 / spot.height)
		art.Position = UDim2.fromScale(0.5, 0)
		local bob = SceneClock.tweenInfo(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(art, bob, { Position = UDim2.fromScale(0.5, 0.03) }):Play()
	end)
end

function BowDown.fallen(root: Frame)
	local art = root:FindFirstChild(CROWN)
	if art then
		art:Destroy()
	end
end

return BowDown
