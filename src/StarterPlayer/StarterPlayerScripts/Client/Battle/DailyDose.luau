--!strict
-- Radioactive Guy's passive, Daily Dose: a small sign over an enemy for each dose it gets. One with all
-- five glows, and keeps glowing until it falls.

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local DailyDose = {}

local GLOW = "DoseGlow"
-- HeroDefinitions' Dose count.
local FULL = 5

function DailyDose.update(layer: Frame, _ground: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local count = context.count or 1
	local full = count >= FULL
	local h = FX.riding(layer, spot, "Dose", 0.9)
	local over = spot.center - UDim2.fromScale(0, spot.height * 0.7)
	FX.pop(h, "Sign", p.sign or p.sign1, over, 0, {
		from = 0.15,
		to = if full then 0.75 else 0.26 + 0.06 * count,
		time = if full then 0.7 else 0.42,
		zIndex = 6,
	})
	local root, piece = spot.root, p.pulse or p.segments
	if not full or root == nil or root.Parent == nil or piece == nil or root:FindFirstChild(GLOW) then
		return
	end
	FX.pop(h, "Glow", p.star, spot.center, 0, { from = 0.3, to = 0.9, time = 0.4, zIndex = 5 })
	local art = FX.image(GLOW, piece, 1, root)
	art.Position = UDim2.fromScale(0.5, 0.5)
	local fit = spot.height * 1.05 / piece.size.Y.Scale
	art.Size = UDim2.fromScale(piece.size.X.Scale * fit / spot.width, piece.size.Y.Scale * fit / spot.height)
	art.ImageTransparency = 0.65
	local turn = SceneClock.tweenInfo(5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1)
	TweenService:Create(art, turn, { Rotation = 360 }):Play()
	local beat = SceneClock.tweenInfo(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(art, beat, { ImageTransparency = 0.3 }):Play()
end

function DailyDose.fallen(root: Frame)
	local art = root:FindFirstChild(GLOW)
	if art then
		art:Destroy()
	end
end

return DailyDose
