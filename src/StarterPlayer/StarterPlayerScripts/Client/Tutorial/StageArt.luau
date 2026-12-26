--!strict
-- What the onboarding's scenes (GearScene, PickScene, ReadyScene) are drawn with: the entrance
-- film's pieces, comic lettering and bands, and a stage of 960 x 540 fitted to the screen.
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local OpeningFilm = require(script.Parent.OpeningFilm)

local C = Theme.COLORS
local plain = OpeningFilm.kit.plain
local center = Vector2.new(0.5, 0.5)

-- Text on the stage, placed like every other piece. Its UIScale zooms it.
local function words(parent: Instance, name: string, value: string, color: Color3, stroke: number, z: number)
	local label = Theme.text(name, value, color, UDim2.new(), UDim2.new(), parent, {
		strokeThickness = stroke,
		zIndex = z,
	})
	label.AnchorPoint = center
	local zoom = Instance.new("UIScale")
	zoom.Parent = label
	return label, zoom
end

local function layer(parent: Instance, name: string, z: number): Frame
	local frame = plain(parent, name, C.Ink, z)
	frame.BackgroundTransparency = 1
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	return frame
end

-- The slanted comic band behind a big word.
local function band(parent: Instance, name: string, color: Color3, z: number): Frame
	local strip = plain(parent, name, C.White, z)
	strip.Rotation = -3
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(C.Ink, 0.55)),
		ColorSequenceKeypoint.new(0.5, color:Lerp(C.Ink, 0.08)),
		ColorSequenceKeypoint.new(1, color:Lerp(C.Ink, 0.55)),
	})
	shade.Parent = strip
	Theme.stroke(strip, C.Ink, 4)
	for index = 1, 6 do
		local line = plain(strip, "Streak" .. index, C.White, z + 1)
		line.BackgroundTransparency = 0.55
		line.Position = UDim2.fromScale((index * 37 % 100) / 100, index / 7)
		line.Size = UDim2.fromScale(0.16, if index % 2 == 0 then 0.03 else 0.018)
	end
	return strip
end

export type Stage = {
	root: TextButton,
	-- The stage's pieces go in here, placed from its middle (put).
	screen: Frame,
	-- Fits it to the screen and returns how much of the stage shows. Called every frame.
	fit: () -> (number, number),
}

-- A stage over all of `gui`, notches included. Its root takes every tap that nothing on it does.
local function stage(gui: ScreenGui, name: string, z: number): Stage
	gui.ScreenInsets = Enum.ScreenInsets.None
	local root = Instance.new("TextButton")
	root.Name = name
	root.Text = ""
	root.AutoButtonColor = false
	root.BorderSizePixel = 0
	root.BackgroundColor3 = C.Ink
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = z
	root.Parent = gui
	local screen = plain(root, "Screen", C.Ink, 1)
	screen.Position = UDim2.fromScale(0.5, 0.5)
	screen.ClipsDescendants = true
	local zoom = Instance.new("UIScale")
	zoom.Parent = screen
	return {
		root = root,
		screen = screen,
		fit = function()
			local size = root.AbsoluteSize
			local scale = math.max(0.01, math.min(size.X / 960, size.Y / 540))
			local w, h = size.X / scale, size.Y / scale
			zoom.Scale = scale
			screen.Size = UDim2.fromOffset(w + 2, h + 2)
			return w, h
		end,
	}
end

return table.freeze({
	ramp = OpeningFilm.kit.ramp,
	out = OpeningFilm.kit.out,
	flashAt = OpeningFilm.kit.flashAt,
	picture = OpeningFilm.kit.picture,
	plain = plain,
	put = OpeningFilm.kit.put,
	actor = OpeningFilm.kit.actor,
	words = words,
	layer = layer,
	band = band,
	stage = stage,
})
