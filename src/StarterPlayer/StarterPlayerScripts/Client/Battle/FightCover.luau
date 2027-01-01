--!strict
-- Covers the stage while a fight that just started waits for its pictures, so nobody sees its map and fighters drop in
-- one by one (owner, 2027-01-01). The server holds the fight meanwhile (BattleConfig.LOAD_HOLD). With everything on
-- the device already, as it mostly is, it never shows.

local TweenService = game:GetService("TweenService")

local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = SuperheroTheme.COLORS
local at = UDim2.fromScale

-- Seconds before it says why it's there: a short wait is only a cut from one fight to the next.
local TELL_AFTER = 0.6
local FADE = 0.25

export type FightCover = {
	-- Waits for these pictures, at most `timeout` seconds. Returns whether they all came. `shown`: false for a wait
	-- that something else covers.
	wait: (images: { string }, timeout: number, shown: boolean) -> boolean,
}

local FightCover = {}

-- `canvas`: the battle's, whose HUD is a layer above it. `zIndex`: over the stage and its words.
function FightCover.new(canvas: Frame, zIndex: number): FightCover
	local layer = PixelCanvas.layer(canvas, "FightCover", zIndex)
	layer.Visible = false
	local cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Position = at(0.5, 0.5)
	-- As far as the stage's own background goes on any screen.
	cover.Size = at(3, 3)
	cover.BackgroundColor3 = C.White
	cover.BorderSizePixel = 0
	cover.Parent = layer
	SuperheroTheme.gradient(cover, C.NavyBottom, C.Ink)
	local told = PixelCanvas.layer(layer, "Told", 2)
	local words = SuperheroTheme.text(
		"Words",
		"GETTING READY",
		C.GoldLight,
		at(0.3, 0.4),
		at(0.4, 0.075),
		told,
		{ strokeThickness = 2.4 }
	)
	words.TextScaled = true
	local bar = SuperheroTheme.meter({
		name = "Bar",
		position = at(0.36, 0.5),
		size = at(0.28, 0.03),
		parent = told,
		fillLight = C.GoldLight,
		fillMain = C.Gold,
	})

	local serial = 0
	local fading: Tween? = nil

	local function show()
		if fading then
			fading:Cancel()
			fading = nil
		end
		told.Visible = false
		cover.BackgroundTransparency = 0
		layer.Visible = true
	end

	local function hide()
		if not layer.Visible or fading then
			return
		end
		told.Visible = false
		local tween = TweenService:Create(cover, TweenInfo.new(FADE), { BackgroundTransparency = 1 })
		fading = tween
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and fading == tween then
				fading = nil
				layer.Visible = false
			end
		end)
		tween:Play()
	end

	local self = {}

	function self.wait(images: { string }, timeout: number, shown: boolean): boolean
		serial += 1
		local mine = serial
		local _, ready = AssetLoader.progress(images)
		if ready >= 1 or not shown then
			hide()
		else
			show()
			local began = os.clock()
			task.spawn(function()
				while serial == mine and layer.Visible and not fading do
					local _, share = AssetLoader.progress(images)
					bar.setValue(share)
					told.Visible = os.clock() - began >= TELL_AFTER
					task.wait()
				end
			end)
		end
		local missing = AssetLoader.need(images, timeout)
		-- A newer fight keeps the cover for itself.
		if serial == mine then
			hide()
		end
		return #missing == 0
	end

	return self
end

return FightCover
