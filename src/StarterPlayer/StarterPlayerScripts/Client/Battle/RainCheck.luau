--!strict
-- Violet Bowmaster's Rain Check: a volley straight up, eight arrows down on whoever is under them,
-- and every one stays stuck in the ground, glowing. They go off together when the battle says so
-- (RainCheck.release, on its DelayedBlast).

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local TweenService = game:GetService("TweenService")

local RainCheck = {}

local FEET = Vector2.new(0.5, 1)
local STUCK = "RainCheckArrows"
local VOLLEY = 0.24
local FIRST = 0.62
local GAP = 0.095
local FALL = 0.15

function RainCheck.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "RainCheck", 2.6)
	-- Its own holder, over the wait for the blast (release clears it).
	-- A volley that ends the wave has no blast to wait for, and the wave's end mustn't clear it early.
	local over = scene.waveOver == true
	local stuck = FX.holder(scene.effectLayer, if over then STUCK .. "Last" else STUCK, if over then 1.75 else 3.4)
	scene.holdPose(1.5)
	local bow = scene.onHero(Vector2.new(0.3, 0.8))
	FX.pop(h, "Nock", p.string, bow, 0.05, { from = 0.4, to = 0.9, time = 0.22, rotation = -50 })
	for i = 1, 5 do
		local t = VOLLEY + 0.045 * (i - 1)
		local tip = bow + UDim2.fromScale(0.05 + 0.055 * i, -0.95)
		FX.throw(h, "Up", p.shot, bow, tip, 0.3, t, function() end)
		FX.pop(h, "String", p.string, bow, t, { from = 0.8, to = 1.05, time = 0.1, rotation = -50 })
	end

	local landed: { [number]: number } = {}
	for i, hit in scene.hits do
		local spot = hit.spot
		local nth = landed[hit.target] or 0
		landed[hit.target] = nth + 1
		local t = FIRST + GAP * (i - 1)
		-- Arrows on the same enemy stand side by side.
		local lean = ((nth * 2) % 5 - 2) * 0.22
		local ground = spot.feet + UDim2.fromScale(spot.width * lean, 0.012 * (nth % 2))
		local tip = UDim2.fromScale(ground.X.Scale, spot.center.Y.Scale)
		FX.after(h, t, function()
			local arrow = FX.image("Fall", p.fall, 5, h)
			arrow.Position = tip - UDim2.fromScale(0.035, 0.62)
			FX.tween(arrow, FALL, { Position = tip }, Enum.EasingStyle.Linear)
			SceneClock.delay(FALL, arrow.Destroy, arrow)
		end)
		FX.after(h, t + FALL, function()
			hit.land()
			local art = FX.image("Arrow", p.row, 4, stuck)
			art.AnchorPoint = FEET
			art.Position = ground
			art.Rotation = lean * 40
			FX.grow(art, 0.5, 0.8, 0.12, Enum.EasingStyle.Back)
			-- It glows on and off until it blows.
			local info = SceneClock.tweenInfo(0.26, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(art, info, { ImageTransparency = 0.35 }):Play()
			-- On the first arrow, so its word is gone when they all blow up.
			if i == 1 then
				scene.impact(FX.middle(scene.targets))
			end
		end)
		FX.pop(h, "Strike", p.stuck, ground, t + FALL, { anchor = FEET, to = 0.75, time = 0.26, zIndex = 5 })
	end
end

-- Takes the waiting arrows away (they went off, or the wave ended before they could).
function RainCheck.clear(layer: Frame)
	for _, child in layer:GetChildren() do
		if child.Name == STUCK then
			child:Destroy()
		end
	end
end

-- The arrows go off under `spots`, the enemies the blast hits.
function RainCheck.release(layer: Frame, p: { [string]: FX.Piece }, spots: { FX.Spot })
	RainCheck.clear(layer)
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "RainCheckBlast", 1.4)
	local x, y = 0, 0
	for i, spot in spots do
		x += spot.feet.X.Scale / #spots
		y += spot.feet.Y.Scale / #spots
		FX.pop(
			h,
			"Blast",
			p.stuck,
			spot.feet,
			0.03 * i,
			{ anchor = FEET, from = 0.4, to = 1.35, time = 0.42, zIndex = 5 }
		)
		FX.pop(
			h,
			"Flash",
			p.strike,
			spot.center,
			0.05 + 0.03 * i,
			{ to = 0.7, time = 0.22, rotation = -90, zIndex = 6 }
		)
	end
	local middle = UDim2.fromScale(x, y)
	FX.pop(h, "Wave", p.wave, middle, 0, { anchor = FEET, from = 0.25, to = 1.35, time = 0.55, zIndex = 3 })
	FX.pop(h, "Bloom", p.bloom, middle, 0.08, { anchor = FEET, from = 0.3, to = 1.15, time = 0.75, zIndex = 4 })
end

return RainCheck
