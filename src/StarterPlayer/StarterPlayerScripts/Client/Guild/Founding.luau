--!strict
-- The banner workshop (docs/GUILDS.md): the cloth, the emblem and its color, with the banner growing beside them. It
-- founds a guild (its name and the price are here too), and later hangs up a new banner for the guild's leader.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBanners = require(ReplicatedStorage.Features.Guild.GuildBanners)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

type Banner = GuildBanners.Banner

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local EMBLEM_COLUMNS = 8

export type Founding = {
	page: GuildKit.Page,
	-- Opens on the guild's own banner instead of a new guild's.
	edit: (banner: Banner) -> (),
	-- Back to a new guild.
	reset: () -> (),
}

local Founding = {}

-- A picked choice has a gold edge.
local function edge(button: GuiObject): (on: boolean) -> ()
	local stroke = SuperheroTheme.stroke(button, C.Ink, 2)
	return function(on: boolean)
		stroke.Color = if on then LOOK.Gold else C.Ink
		stroke.Thickness = if on then 4 else 2
		button.ZIndex = if on then 9 else 8
	end
end

local function choice(name: string, parent: Instance, position: UDim2, size: UDim2, onPick: () -> ()): TextButton
	local made = Instance.new("TextButton")
	made.Name = name
	made.Text = ""
	made.AutoButtonColor = true
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = 8
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	made.Activated:Connect(function()
		SoundPlayer.play("ui_tab")
		onPick()
	end)
	return made
end

function Founding.create(parent: Frame, context: GuildKit.Context): Founding
	local editing = false
	local banner: Banner = table.clone(GuildBanners.DEFAULT)
	local frame = GuildKit.room(parent, "Found", "BANNER WORKSHOP", function()
		context.go(if editing then "Hall" else "Skyline")
	end)
	local setGems = GuildKit.purse(frame, UiIcons.Gem)

	-- The banner on the left, hanging in the light of a projector.
	local stand = MoreKit.frame("Stand", at(0.05, 0.16), at(0.32, 0.8), frame, 6)
	local light = GuildTheme.picture("Light", UiIcons.Guild.Spot, at(0.5, 0.34), at(1.15, 0.8), stand, 6)
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.ImageTransparency = 0.72
	local cloth, showBanner = GuildTheme.banner(at(0.5, 0), at(1, 0.68), stand, 7)
	cloth.AnchorPoint = Vector2.new(0.5, 0)
	local box = GuildKit.input(stand, "NAME YOUR GUILD", at(0, 0.71), at(1, 0.115), 8, GuildConfig.NAME_MOST)
	local button = MoreKit.button("Go", "", at(0, 0.855), at(1, 0.135), stand, "Green", 9)

	-- The choices on the right.
	local board = GuildTheme.card("Board", at(0.41, 0.16), at(0.55, 0.8), frame, 6)
	local marks: { { set: (on: boolean) -> (), isOn: () -> boolean } } = {}
	local update: () -> ()
	local function heading(name: string, y: number)
		text(board, name, name, LOOK.Gold, 0.035, y, 0.6, 0.058, GuildKit.LEFT)
	end
	local function swatches(y: number, key: "cloth" | "ink")
		local count = #GuildBanners.COLORS
		local width = 0.93 / count
		for index, swatch in GuildBanners.COLORS do
			local made = choice(swatch.id, board, at(0.035 + (index - 1) * width, y), at(width - 0.009, 0.1), function()
				banner[key] = swatch.id
				update()
			end)
			made.BackgroundColor3 = swatch.color
			table.insert(marks, {
				set = edge(made),
				isOn = function(): boolean
					return banner[key] == swatch.id
				end,
			})
		end
	end
	heading("BANNER COLOR", 0.04)
	swatches(0.112, "cloth")
	heading("EMBLEM", 0.245)
	local emblems: { ImageLabel } = {}
	local rows = math.ceil(#GuildBanners.EMBLEMS / EMBLEM_COLUMNS)
	local width, height = 0.93 / EMBLEM_COLUMNS, 0.45 / rows
	for index, id in GuildBanners.EMBLEMS do
		local column, row = (index - 1) % EMBLEM_COLUMNS, (index - 1) // EMBLEM_COLUMNS
		local made = choice(
			id,
			board,
			at(0.035 + column * width, 0.317 + row * height),
			at(width - 0.009, height - 0.014),
			function()
				banner.emblem = id
				update()
			end
		)
		made.BackgroundColor3 = LOOK.Pit
		local picture = GuildTheme.emblem(made, 0.5, 0.5, 0.86, 9)
		picture.ImageRectOffset = GuildBanners.offset(id)
		table.insert(emblems, picture)
		table.insert(marks, {
			set = edge(made),
			isOn = function(): boolean
				return banner.emblem == id
			end,
		})
	end
	heading("EMBLEM COLOR", 0.785)
	swatches(0.857, "ink")

	local function gems(): number
		return if context.view then context.view.gems else 0
	end
	local function name(): string
		return (box.Text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
	end
	button.root.Activated:Connect(function()
		if editing then
			SoundPlayer.play("ui_click")
			context.send("Banner", banner)
			context.go("Hall")
			return
		end
		local picked = name()
		if #picked < GuildConfig.NAME_LEAST then
			SoundPlayer.play("ui_error")
			context.toast("GIVE YOUR GUILD A NAME FIRST", false)
		elseif gems() < GuildConfig.FOUND_COST then
			SoundPlayer.play("ui_error")
			context.toast("NOT ENOUGH GEMS", false)
		else
			SoundPlayer.play("ui_click")
			context.ask({
				title = "CREATE IT?",
				text = `{string.upper(picked)}\nFOR {SuperheroTheme.withCommas(GuildConfig.FOUND_COST)} GEMS`,
				yes = "CREATE IT",
				danger = false,
				onYes = function()
					context.send("Found", picked, banner)
				end,
			})
		end
	end)

	update = function()
		showBanner(banner)
		light.ImageColor3 = GuildTheme.bright(banner.cloth)
		local ink = GuildBanners.color(banner.ink)
		for _, picture in emblems do
			picture.ImageColor3 = ink
		end
		for _, mark in marks do
			mark.set(mark.isOn())
		end
		setGems(SuperheroTheme.withCommas(gems()))
		local wrap = box.Parent :: Frame
		wrap.Visible = not editing
		button.setText(
			if editing then "HANG IT UP" else `CREATE  •  {SuperheroTheme.withCommas(GuildConfig.FOUND_COST)} GEMS`
		)
		button.setPalette(MoreKit.PALETTES[if editing or gems() >= GuildConfig.FOUND_COST then "Green" else "Slate"])
	end
	return {
		page = { frame = frame, update = update },
		edit = function(now: Banner)
			editing = true
			banner = table.clone(now)
		end,
		reset = function()
			if editing then
				editing = false
				banner = table.clone(GuildBanners.DEFAULT)
			end
		end,
	}
end

return Founding
