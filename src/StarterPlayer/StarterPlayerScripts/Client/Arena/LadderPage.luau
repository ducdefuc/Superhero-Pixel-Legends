--!strict
-- The arena's LADDER tab: the season's top players by points, a stone tablet each, with the team they defend with.
-- The first three have a wreath in gold, silver and bronze. A tap on a player shows their team up close (PlayerWindow).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale
local PAGE = ArenaConfig.LADDER_PAGE
-- Seconds a page is kept before it's asked for again when the tab opens.
local KEEP = 30
local MEDALS = ArenaTheme.MEDALS

-- `show` gets the server's answer (nil: it couldn't be read).
export type LadderPage = ArenaKit.Page & { show: (page: ArenaTeams.Ladder?) -> () }

local LadderPage = {}

local function buildRow(list: MoreKit.List, order: number, context: ArenaKit.Context): (place: ArenaTeams.Place?) -> ()
	local root = ArenaTheme.card(`Place{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6, 0.28)
	root.LayoutOrder = order
	local laurel = ArenaTheme.laurel(root, 0.043, 0.5, 0.86, C.White, 8)
	local number = ArenaKit.text(root, "Number", "", C.White, 0.008, 0.27, 0.07, 0.46)
	local picture = MenuKit.portrait("Picture", at(0.085, 0.12), at(0.76, 0.76), root, true)
	picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
	picture.ZIndex = 8
	local name = ArenaKit.text(root, "Name", "", C.White, 0.165, 0.14, 0.32, 0.38, ArenaKit.LEFT)
	local about = ArenaKit.text(root, "About", "", LOOK.Dust, 0.165, 0.56, 0.32, 0.28, ArenaKit.LEFT)
	local showTeam = ArenaKit.teamRow(root, at(0.5, 0.13), at(0.28, 0.74), 8, true)
	local crest, showCrest = ArenaKit.rankBadge(root, at(0.79, 0.5), at(0.06, 0.9), 8)
	crest.AnchorPoint = Vector2.new(0, 0.5)
	local points = ArenaKit.text(root, "Points", "", LOOK.Gold, 0.855, 0.27, 0.125, 0.46, ArenaKit.RIGHT)
	local shown: ArenaTeams.Place? = nil
	ArenaKit.veil(root, 12, function()
		if shown and shown.card then
			context.showPlayer({ card = shown.card, points = shown.points })
		else
			context.toast("THEIR TEAM CAN'T BE READ RIGHT NOW", false)
		end
	end)
	return function(place: ArenaTeams.Place?)
		shown = place
		root.Visible = place ~= nil
		if place == nil then
			return
		end
		local card = place.card
		local you = place.userId == Players.LocalPlayer.UserId
		number.Text = `#{place.place}`
		local medal = MEDALS[place.place]
		number.TextColor3 = medal or LOOK.Sand
		laurel.Visible = medal ~= nil
		laurel.ImageColor3 = medal or C.White
		PlayerPortrait.showHero(picture, if card then card.icon else nil)
		name.Text = if you then `@{Players.LocalPlayer.Name}` elseif card then `@{card.name}` else "A HERO"
		local standing = ArenaRules.rankFor(place.points)
		local rank = ArenaRules.rankAt(standing)
		showCrest(standing)
		about.Text = if card then `LEVEL {card.level}  •  {rank.name}` else rank.name
		about.TextColor3 = rank.color:Lerp(C.White, 0.35)
		showTeam(if card then card.team else nil)
		points.Text = `{SuperheroTheme.withCommas(place.points)} PTS`
		ArenaTheme.trim(root, you)
	end
end

function LadderPage.create(parent: Frame, context: ArenaKit.Context): LadderPage
	local frame = MoreKit.frame("Ladder", at(0, 0), at(1, 1), parent, 6)
	local info = ArenaTheme.card("Info", at(0, 0), at(1, 0.125), frame, 6, 0.28)
	local you = ArenaKit.text(info, "You", "", LOOK.Gold, 0.02, 0.22, 0.42, 0.56, ArenaKit.LEFT)
	local list = MoreKit.list(frame, at(0, 0.145), at(1, 0.855), context.scale, 0.085, 46, 78)
	local rows: { (place: ArenaTeams.Place?) -> () } = {}
	for index = 1, PAGE do
		rows[index] = buildRow(list, index, context)
		rows[index](nil)
	end
	list.layout()
	local message = ArenaKit.text(frame, "Message", "LOADING...", LOOK.Dust, 0.05, 0.5, 0.9, 0.07)

	local from = 1
	local total = 0
	local askedAt = -math.huge
	local function ask(start: number)
		from = start
		askedAt = os.clock()
		context.send("Ladder", start)
	end
	local function turn(by: number)
		local start = from + by * PAGE
		if start < 1 or start > math.max(total, 1) then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		ask(start)
	end
	local back = MoreKit.button("Back", "<", at(0.62, 0.12), at(0.06, 0.76), info, "Stone", 9)
	local range = ArenaKit.text(info, "Range", "", C.OffWhite, 0.69, 0.24, 0.22, 0.52)
	local on = MoreKit.button("On", ">", at(0.925, 0.12), at(0.06, 0.76), info, "Stone", 9)
	back.root.Activated:Connect(function()
		turn(-1)
	end)
	on.root.Activated:Connect(function()
		turn(1)
	end)

	local function show(page: ArenaTeams.Ladder?)
		if page == nil then
			-- Tried again the next time the tab opens.
			askedAt = -math.huge
			message.Text = "THE LADDER CAN'T BE READ RIGHT NOW. TRY AGAIN SOON"
			message.Visible = true
			return
		end
		from, total = page.from, page.total
		for index, row in rows do
			row(page.places[index])
		end
		list.frame.CanvasPosition = Vector2.zero
		message.Text = "NOBODY IS ON THE LADDER YET. BE THE FIRST"
		message.Visible = total == 0
		you.Text = if page.you then `YOU ARE #{page.you}` else `TOP {ArenaConfig.LADDER_SIZE} OF THE SEASON`
		range.Text = if total > 0 then `{from} - {math.min(from + PAGE - 1, total)} OF {total}` else ""
		back.setPalette(if from > 1 then BUTTONS.Stone else BUTTONS.Disabled)
		on.setPalette(if from + PAGE <= total then BUTTONS.Stone else BUTTONS.Disabled)
	end
	return {
		frame = frame,
		update = function() end,
		opened = function()
			if os.clock() - askedAt > KEEP then
				ask(1)
			end
		end,
		show = show,
	}
end

return LadderPage
