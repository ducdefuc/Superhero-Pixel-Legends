--!strict
-- The small markers a pet's skill leaves on heroes while its effect lasts (Codex: "timed effects
-- leave a small, readable marker until they expire"). For now the shield marker: Toofs's disk at
-- the hero's front hip while his shield holds. It jolts when the shield soaks a hit, and spins away
-- when the shield is gone.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.Parent.BattleLayout)
local FighterView = require(script.Parent.Parent.FighterView)

type FighterView = FighterView.FighterView
type EffectArt = FighterView.EffectArt

-- Where the shield marker sits on the hero: its middle, as shares of the hero's box from its
-- bottom left (the front of a hero is its right side).
local SHIELD_SPOT = Vector2.new(0.78, 0.55)
local SHIELD_NAME = "PetShield"
local SHIELD_IN_TIME = 0.18
-- A soaked hit: how far it rocks back (degrees), how see-through it flickers, and how long it takes.
local JOLT_ROCK = -14
local JOLT_FLICKER = 0.35
local JOLT_TIME = 0.16
-- When the shield runs out: how far it spins (degrees) and drops (its own heights) as it fades.
local DROP_SPIN = 120
local DROP_FALL = 0.6
local DROP_TIME = 0.35
local BREATHE = 0.04

local PetMarkers = {}

local function shieldOf(view: FighterView): ImageLabel?
	local marker = view.root:FindFirstChild(SHIELD_NAME)
	return if marker and marker:IsA("ImageLabel") then marker else nil
end

-- Shows the shield marker on the hero (`art` is its picture, at its size on the canvas), popping in;
-- a hero who already has one keeps it.
function PetMarkers.setShield(view: FighterView, art: EffectArt)
	if shieldOf(view) then
		return
	end
	local rootSize = view.root.Size
	local marker = Instance.new("ImageLabel")
	marker.Name = SHIELD_NAME
	marker.BackgroundTransparency = 1
	marker.Image = art.image
	marker.ResampleMode = BattleLayout.resampleMode()
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromScale(SHIELD_SPOT.X, 1 - SHIELD_SPOT.Y)
	marker.Size = UDim2.fromScale(art.size.X.Scale / rootSize.X.Scale, art.size.Y.Scale / rootSize.Y.Scale)
	marker.ZIndex = 4
	marker.Parent = view.root
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = marker
	TweenService:Create(scale, TweenInfo.new(SHIELD_IN_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- A slow breathing glow, so it reads as active.
	task.delay(SHIELD_IN_TIME, function()
		if marker.Parent then
			local info = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(scale, info, { Scale = 1 + BREATHE }):Play()
		end
	end)
end

-- The hero's shield marker spins away and fades.
function PetMarkers.dropShield(view: FighterView)
	local marker = shieldOf(view)
	if marker == nil then
		return
	end
	marker.Name = "PetShieldGone"
	local info = TweenInfo.new(DROP_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(marker, info, {
		Rotation = DROP_SPIN,
		ImageTransparency = 1,
		Position = marker.Position + UDim2.fromScale(0, marker.Size.Y.Scale * DROP_FALL),
	}):Play()
	task.delay(DROP_TIME, marker.Destroy, marker)
end

-- The hero's shield soaked a hit: the marker jolts, or drops if the shield is gone.
function PetMarkers.soak(view: FighterView, gone: boolean)
	if gone then
		PetMarkers.dropShield(view)
		return
	end
	local marker = shieldOf(view)
	if marker == nil then
		return
	end
	-- It rocks back from the hit and flickers (its size is breathing on its UIScale meanwhile).
	local rock = TweenInfo.new(JOLT_TIME / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	TweenService:Create(marker, rock, { Rotation = JOLT_ROCK }):Play()
	marker.ImageTransparency = JOLT_FLICKER
	TweenService:Create(marker, TweenInfo.new(JOLT_TIME), { ImageTransparency = 0 }):Play()
end

return PetMarkers
