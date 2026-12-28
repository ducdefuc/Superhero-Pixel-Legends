--!strict
-- SHOP > VIP > TOP SPENDERS (docs/VIP_SEASONS.md): the ten places that win a prize when the season ends, the first
-- three on steps with their crowns and the rest in rows, and the player's own place at the bottom. It never shows
-- what anyone spent. The rows come from the server (Server/Shop/VipSeasonService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SeasonLook = require(script.Parent.Parent.UI.SeasonLook)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local VipCrown = require(script.Parent.Parent.UI.VipCrown)
local SeasonKit = require(script.Parent.SeasonKit)

type PlayerView = PlayerDataTypes.PlayerView
type TopRow = VipSeason.TopRow

local COLORS = SuperheroTheme.COLORS
local LEFT, RIGHT = SeasonKit.LEFT, SeasonKit.RIGHT
local at = UDim2.fromScale
local comma = SuperheroTheme.withCommas
local text, icon = SeasonKit.text, SeasonKit.icon

-- The steps, left to right: whose, how wide they are and where each begins and its top is.
local STEPS = { { place = 2, x = 0, y = 0.2 }, { place = 1, x = 0.185, y = 0.085 }, { place = 3, x = 0.37, y = 0.27 } }
local STEP_W, STEPS_END = 0.175, 0.845
local ROWS_X, ROWS_Y, ROW_GAP = 0.56, 0.085, 0.012
local FOOT_Y = 0.865
-- Seconds until the list is asked for again while the page is open, and when no answer came.
local ASK_EVERY, ANSWER_WAIT = 45, 6

export type Callbacks = {
	ask: () -> (),
	howItWorks: () -> (),
}

export type TopSpendersPage = {
	refresh: (view: PlayerView?) -> (),
	-- The server's answer, nil if it couldn't read the list.
	setTop: (top: VipSeason.TopView?) -> (),
	-- Once a second while the page shows.
	clock: () -> (),
}

-- One place, on a step or in a row.
type Shown = { root: Frame, name: TextLabel, crown: ImageLabel?, trim: Color3? }

local TopSpendersPage = {}

local function prizeOf(place: number): Config.Prize
	for _, prize in Config.PRIZES do
		if place <= prize.to then
			return prize
		end
	end
	return Config.PRIZES[#Config.PRIZES]
end

-- The gems a place wins, their picture before them.
local function gems(parent: Instance, amount: number, x: number, w: number): TextLabel
	icon(parent, "Gem", UiIcons.Gem, x + w * 0.09, 0.5, w * 0.16, 0.62)
	return text(parent, "Gems", comma(amount), COLORS.CyanLight, x + w * 0.2, 0.2, w * 0.8, 0.6, RIGHT)
end

function TopSpendersPage.create(page: Frame, callbacks: Callbacks): TopSpendersPage
	local view: PlayerView? = nil
	local top: VipSeason.TopView? = nil
	local failed = false
	local askedAt, waiting = -math.huge, false
	local shownSeason, shownPoints, shownOpen = 0, 0, false

	local title = text(page, "Title", "", COLORS.GoldLight, 0.003, 0.004, 0.5, 0.06, LEFT, 1.6)
	local ends = text(page, "Ends", "", COLORS.OffWhite, 0.6, 0.006, 0.397, 0.055, RIGHT, 1.3)

	local shown: { [number]: Shown } = {}
	local steps: { [number]: ImageLabel } = {}
	for _, step in STEPS do
		local place = step.place
		local color = Config.PLACE_COLORS[place]
		local root = MoreKit.card(`Place{place}`, at(step.x, step.y), at(STEP_W, STEPS_END - step.y), page, 7)
		MoreKit.trim(root, place == 1, if place == 1 then nil else color)
		text(root, "Place", `#{place}`, color, 0.1, 0.035, 0.8, 0.13, nil, 2.2)
		steps[place] = icon(root, "Crown", "", 0.5, 0.405, 0.9, 0.42)
		local name = text(root, "Name", "", COLORS.White, 0.06, 0.65, 0.88, 0.085)
		local plate = MoreKit.plate("Prize", at(0.06, 0.765), at(0.88, 0.185), root, 8)
		gems(plate, prizeOf(place).gems, 0.03, 0.93)
		shown[place] = { root = root, name = name, trim = if place == 1 then nil else color }
	end
	local count = Config.WINNERS - #STEPS
	local tall = (STEPS_END - ROWS_Y - ROW_GAP * (count - 1)) / count
	for index = 1, count do
		local place = #STEPS + index
		local y = ROWS_Y + (index - 1) * (tall + ROW_GAP)
		local root = MoreKit.card(`Place{place}`, at(ROWS_X, y), at(1 - ROWS_X, tall), page, 7)
		text(root, "Place", `#{place}`, COLORS.GoldLight, 0.03, 0.2, 0.11, 0.6, LEFT)
		local crown = VipCrown.create(1, at(0.2, 0.5), at(0.12, 0.92), root, 9)
		local name = text(root, "Name", "", COLORS.White, 0.275, 0.2, 0.4, 0.6, LEFT)
		gems(root, prizeOf(place).gems, 0.69, 0.285)
		shown[place] = { root = root, name = name, crown = crown }
	end

	local foot, footStroke = MoreKit.card("You", at(0, FOOT_Y), at(1, 1 - FOOT_Y), page, 7)
	footStroke.Color = COLORS.Cyan
	MoreKit.trim(foot, false, COLORS.CyanLight)
	local myPlace = text(foot, "Place", "", COLORS.CyanLight, 0.018, 0.24, 0.075, 0.52, LEFT)
	local myCrown = VipCrown.create(1, at(0.128, 0.5), at(0.06, 0.9), foot, 9)
	text(foot, "Name", "YOU", COLORS.White, 0.17, 0.24, 0.07, 0.52, LEFT)
	local note = text(foot, "Note", "", COLORS.OffWhite, 0.255, 0.26, 0.5, 0.48, nil, 1.3)
	local how = MoreKit.button("How", "HOW IT WORKS", at(0.785, 0.15), at(0.2, 0.7), foot, "Blue", 9)
	how.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		callbacks.howItWorks()
	end)

	local function showRow(place: number, row: TopRow?)
		local spot = shown[place]
		spot.name.Text = if row == nil
			then "NOBODY YET"
			elseif row.hidden then "HIDDEN PLAYER"
			elseif row.name then string.upper(row.name)
			else "A PLAYER"
		spot.name.TextColor3 = if row and row.name and not row.hidden then COLORS.White else COLORS.Muted
		local worn = if row and row.look then row.look.vipCrown or 0 else 0
		if spot.crown then
			spot.crown.Visible = worn > 0
			if worn > 0 then
				VipCrown.show(spot.crown, worn)
			end
		end
		local mine = row ~= nil and row.me == true
		MoreKit.trim(spot.root, place == 1 and not mine, if mine then COLORS.CyanLight else spot.trim)
	end

	local function showMine(now: number)
		local pass = view ~= nil and view.passes.VIP ~= nil
		local points = VipSeason.points(view, now)
		local place = if top then top.place else nil
		myPlace.Text = if place then `#{place}` else "-"
		local worn = VipRules.look(view, "crown")
		myCrown.Visible = worn > 0
		if worn > 0 then
			VipCrown.show(myCrown, worn)
		end
		local prize = if place and place <= Config.WINNERS then VipSeason.prizeFor(place, points) else nil
		local least = Config.PRIZES[#Config.PRIZES].least
		note.TextColor3 = COLORS.OffWhite
		if not VipSeason.clock(now).open then
			note.Text = "THE LIST OPENS WHEN THE SEASON STARTS"
		elseif failed then
			note.Text = "THE LIST CAN'T BE READ NOW. TRY AGAIN SOON"
			note.TextColor3 = COLORS.CrimsonLight
		elseif top == nil then
			note.Text = "LOADING..."
		elseif not pass then
			note.Text = "THE VIP PASS PUTS YOU ON THIS LIST"
			note.TextColor3 = COLORS.GoldLight
		elseif points == 0 then
			note.Text = "YOU HAVEN'T SPENT ROBUX THIS SEASON"
		elseif place == nil then
			note.Text = `NOT IN THE TOP {Config.LADDER_SIZE} YET`
		elseif prize then
			note.Text = `YOUR PRIZE RIGHT NOW: {comma(prize.gems)} GEMS`
			note.TextColor3 = COLORS.EmeraldLight
		elseif place <= Config.WINNERS then
			note.Text = `PRIZES START AT R$ {comma(least)}: R$ {comma(least - points)} MORE`
		else
			note.Text = `THE FIRST {Config.WINNERS} WIN A PRIZE`
		end
	end

	local function show()
		local now = VipSeason.now()
		local rows: { [number]: TopRow } = {}
		for _, row in if top then top.rows else {} do
			rows[row.place] = row
		end
		for place = 1, Config.WINNERS do
			showRow(place, rows[place])
		end
		showMine(now)
	end

	local function clock()
		local now = VipSeason.now()
		local seasonClock = VipSeason.clock(now)
		local season = seasonClock.season
		if season ~= shownSeason or seasonClock.open ~= shownOpen then
			shownSeason, shownOpen = season, seasonClock.open
			top, askedAt = nil, -math.huge
			title.Text = `SEASON {season} PRIZES`
			for place, crown in steps do
				SeasonLook.show(crown, VipSeason.look(season, prizeOf(place).crown :: number))
			end
			show()
		end
		ends.Text = SeasonKit.time(now)
		if os.clock() - askedAt > (if waiting then ANSWER_WAIT else ASK_EVERY) then
			askedAt, waiting = os.clock(), true
			callbacks.ask()
		end
	end

	return {
		refresh = function(newView: PlayerView?)
			view = newView
			-- What they just spent can change their place.
			local points = VipSeason.points(view, VipSeason.now())
			if points ~= shownPoints then
				shownPoints = points
				askedAt = -math.huge
			end
			show()
		end,
		setTop = function(newTop: VipSeason.TopView?)
			failed, waiting = newTop == nil, false
			-- An answer from just before the season turned.
			if newTop and newTop.season ~= shownSeason and shownSeason > 0 then
				return
			end
			top = newTop or top
			show()
		end,
		clock = clock,
	}
end

return TopSpendersPage
