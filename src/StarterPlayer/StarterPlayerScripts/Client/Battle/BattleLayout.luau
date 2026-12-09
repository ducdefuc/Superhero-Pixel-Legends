--!strict
-- Where things go on the battle screen, as fractions of the 16:9 canvas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

-- The hero cards bar along the bottom: a sixth of the canvas, a whole number of its grid pixels
-- (canvasPixels is a multiple of 6), so the scene above it can be moved up by that much and stay on
-- the pixel grid.
local CARD_BAR_HEIGHT = (SpriteSheets.canvasPixels // 6) / SpriteSheets.canvasPixels

local BattleLayout = {
	-- The canvas is 16:9, so a width w is as long as a height w * ASPECT.
	ASPECT = 16 / 9,
	CARD_BAR_HEIGHT = CARD_BAR_HEIGHT,
	-- The background is drawn this much higher than the canvas, so its walkway is above the bar.
	SCENE_OFFSET_Y = -CARD_BAR_HEIGHT,
	-- Where fighters' feet are, front row first, on the background's walkway. Team slots take turns:
	-- slots 1 and 3 in front, 2 and 4 behind. The two front slots (often both melee, so at the same
	-- spot along the battle line) then stand apart, and each row's second hero waits further back.
	-- Enemies take turns the same way.
	ROW_FEET_Y = { 0.97 - CARD_BAR_HEIGHT, 0.86 - CARD_BAR_HEIGHT },
}

-- How to scale the battle's grid images. On a screen with at least one screen pixel per grid pixel
-- (the canvas 1080 or more tall) they're blocky, so every grid pixel stays a sharp square. On a
-- smaller screen they have to shrink, and blocky shrinking drops whole rows and columns of pixels
-- (thin lines vanish and flicker as things move), so they're smoothed instead.
function BattleLayout.resampleMode(): Enum.ResamplerMode
	local camera = workspace.CurrentCamera
	local screen = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local canvas = math.min(screen.Y, screen.X / BattleLayout.ASPECT)
	return if canvas >= SpriteSheets.canvasPixels then Enum.ResamplerMode.Pixelated else Enum.ResamplerMode.Default
end

return BattleLayout
