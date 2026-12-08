--!strict
-- Where things go on the battle screen, as fractions of the 16:9 canvas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

-- The hero cards bar along the bottom: 60 of the canvas's grid pixels, so the scene above it can be
-- moved up by a whole number of pixels and stay on the pixel grid.
local CARD_BAR_HEIGHT = 60 / SpriteSheets.canvasPixels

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

return BattleLayout
