--!strict
-- The pieces the shop's two VIP season pages share (SeasonRewardsPage, TopSpendersPage): text, the season's time in
-- words, and a window over the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale
local DAY, HOUR, MINUTE = 86400, 3600, 60

export type Popup = {
	plate: Frame,
	setTitle: (title: string) -> (),
	show: () -> (),
	hide: () -> (),
	isOpen: () -> boolean,
}

local SeasonKit = {
	LEFT = Enum.TextXAlignment.Left,
	RIGHT = Enum.TextXAlignment.Right,
	-- The Infinity Gems' color in the VIP tab.
	INFINITY = Color3.fromRGB(255, 170, 236),
}

function SeasonKit.text(
	parent: Instance,
	name: string,
	content: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	align: Enum.TextXAlignment?,
	stroke: number?
): TextLabel
	return SuperheroTheme.text(name, content, color, at(x, y), at(w, h), parent, {
		align = align,
		strokeThickness = stroke or 1.5,
		zIndex = 9,
	})
end

-- A picture with its middle at (x, y).
function SeasonKit.icon(
	parent: Instance,
	name: string,
	image: string,
	x: number,
	y: number,
	w: number,
	h: number
): ImageLabel
	local made = SuperheroTheme.icon(name, image, at(x, y), at(w, h), parent, false)
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.ZIndex = 9
	return made
end

local function many(count: number, word: string): string
	return if count == 1 then `1 {word}` else `{count} {word}S`
end

-- "ENDS IN 12 DAYS", or when the first season starts.
function SeasonKit.time(now: number): string
	local clock = VipSeason.clock(now)
	local left = math.max(0, (if clock.open then clock.endsAt else clock.startsAt) - now)
	local words = if left >= DAY
		then many(left // DAY, "DAY")
		elseif left >= HOUR then many(left // HOUR, "HOUR")
		else many(math.max(1, left // MINUTE), "MINUTE")
	return `{if clock.open then "ENDS" else "STARTS"} IN {words}`
end

-- A window over the shop, closed until it's shown. `size` is its share of the shop's own; it sits a bit high, for the
-- shop's message line under it.
function SeasonKit.popup(parent: Instance, name: string, size: UDim2): Popup
	local layer = Instance.new("TextButton")
	layer.Name = name
	layer.Text = ""
	layer.AutoButtonColor = false
	layer.BackgroundColor3 = COLORS.Ink
	layer.BackgroundTransparency = 0.25
	layer.BorderSizePixel = 0
	layer.Size = at(1, 1)
	layer.Visible = false
	layer.ZIndex = 21
	layer.Parent = parent
	local plate = MoreKit.card("Plate", at(0.5, 0.47), size, layer, 21)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	SuperheroTheme.cardBevel(plate, UiIcons.Slices.Raid.Gold, 22, 0.6)
	plate.Active = true
	local title = SuperheroTheme.text("Title", "", COLORS.GoldLight, at(0.12, 0.035), at(0.76, 0.1), plate, {
		strokeThickness = 2,
		zIndex = 23,
	})
	local close = MoreKit.button("Close", "X", at(0.985, 0.025), at(0.1, 0.11), plate, "Red", 24)
	close.root.AnchorPoint = Vector2.new(1, 0)
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = close.root

	local function hide()
		layer.Visible = false
	end
	local function closeIt()
		SoundPlayer.play("ui_modal_close")
		hide()
	end
	close.root.Activated:Connect(closeIt)
	layer.Activated:Connect(closeIt)
	return {
		plate = plate,
		setTitle = function(text: string)
			title.Text = text
		end,
		show = function()
			layer.Visible = true
			SoundPlayer.play("ui_modal_open")
		end,
		hide = hide,
		isOpen = function(): boolean
			return layer.Visible
		end,
	}
end

return SeasonKit
