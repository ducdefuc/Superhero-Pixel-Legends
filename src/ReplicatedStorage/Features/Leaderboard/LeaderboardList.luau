--!strict
-- How the LEADERBOARD page puts one board together from the server's answers (LeaderboardRules.view),
-- on plain data so it can be tested: what to ask for next, names that come later, and a board that
-- changed between two asks. The page sends what `next` says, hands every answer to `answer`, and shows
-- `shown`.
--
-- Rows come LeaderboardConfig.PAGE at a time, each time from the last one already here. When that row
-- isn't the same one anymore, someone's rank moved between the two asks and a player would show
-- twice or not at all, so the board is put together again from the top. The old rows show until the
-- new ones are in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardConfig = require(script.Parent.LeaderboardConfig)
local LeaderboardRules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)

type RowView = LeaderboardRules.RowView
type BoardView = LeaderboardRules.BoardView

-- Rows from the top, the place they reach to and how many the board had.
type Part = { rows: { RowView }, reached: number, total: number }

export type List = {
	board: string,
	shown: Part,
	-- The board being put together from the top, nil when what shows is right.
	fresh: Part?,
	-- Whether a board has come in, and whether the last ask failed (nothing more is asked until
	-- `retry` or `refresh`).
	loaded: boolean,
	failed: boolean,
	you: LeaderboardRules.You?,
	last: number?,
	-- The place asked from, while its answer is on the way.
	asked: number?,
	-- How far down the page wants rows.
	want: number,
	-- Times in a row the board changed while it was put together.
	changes: number,
}

local LeaderboardList = {}

-- A board that keeps changing is shown as it comes after this many tries.
local MOST_CHANGES = 3

-- What makes a row itself: its player, and on the HERO board the hero too.
local function keyOf(row: RowView): string
	return if row.hero then `{row.userId}:{row.hero.heroId}` else tostring(row.userId)
end

local function part(): Part
	return { rows = {}, reached = 0, total = 0 }
end

function LeaderboardList.new(board: string): List
	return {
		board = board,
		shown = part(),
		fresh = part(),
		loaded = false,
		failed = false,
		you = nil,
		last = nil,
		asked = nil,
		want = LeaderboardConfig.PAGE,
		changes = 0,
	}
end

-- The place to ask the server from now, nil for nothing. The list then waits for that answer.
function LeaderboardList.next(list: List): number?
	if list.asked or list.failed then
		return nil
	end
	local into = list.fresh or list.shown
	if into.reached > 0 and into.reached >= math.min(list.want, into.total) then
		return nil
	elseif into.reached == 0 and list.fresh == nil then
		-- An empty board.
		return nil
	end
	list.asked = math.max(into.reached, 1)
	return list.asked
end

-- Fills in the names and pictures that were still missing.
local function fill(into: Part, view: BoardView): boolean
	local faces: { [string]: RowView } = {}
	for _, row in view.rows do
		if row.name then
			faces[keyOf(row)] = row
		end
	end
	local filled = false
	for _, row in into.rows do
		local face = faces[keyOf(row)]
		if row.name == nil and face then
			row.name, row.look, row.hero = face.name, face.look, face.hero
			filled = true
		end
	end
	return filled
end

-- Takes one of the server's answers. Returns whether anything the page shows changed.
function LeaderboardList.answer(list: List, view: BoardView): boolean
	if view.board ~= list.board then
		return false
	end
	local changed = fill(list.shown, view)
	if list.fresh then
		fill(list.fresh, view)
	end
	if list.asked ~= view.from and (list.loaded or view.from ~= 1) then
		return changed
	end
	list.asked = nil
	list.failed = false
	list.you = view.you
	list.last = view.last

	local into = list.fresh or list.shown
	local seen: { [string]: boolean } = {}
	for _, row in into.rows do
		seen[keyOf(row)] = true
	end
	local moved = false
	if view.from > 1 then
		local first, last = view.rows[1], into.rows[#into.rows]
		moved = view.total ~= into.total or first == nil or last == nil or keyOf(first) ~= keyOf(last)
	end
	for index, row in view.rows do
		moved = moved or (index > 1 and seen[keyOf(row)] == true)
	end
	if moved and list.changes < MOST_CHANGES then
		list.changes += 1
		list.fresh = part()
		return true
	end
	for _, row in view.rows do
		if not seen[keyOf(row)] then
			seen[keyOf(row)] = true
			table.insert(into.rows, row)
		end
	end
	into.reached = view.from + #view.rows - 1
	into.total = if #view.rows == 0 then into.reached else view.total
	if list.fresh and into.reached >= math.min(list.want, into.total) then
		list.shown = into
		list.fresh = nil
		list.loaded = true
		list.changes = 0
	end
	return true
end

-- The last ask failed, or its answer never came.
function LeaderboardList.fail(list: List)
	list.asked = nil
	list.failed = true
	if list.loaded then
		list.fresh = nil
	end
end

-- Asks again after a failure.
function LeaderboardList.retry(list: List)
	list.failed = false
end

-- The page scrolled near the end: asks for more rows, if there are any.
function LeaderboardList.more(list: List)
	if list.loaded and list.fresh == nil and list.asked == nil then
		list.want = math.max(list.want, list.shown.reached + LeaderboardConfig.PAGE - 1)
	end
end

-- The board was opened again: reads it anew from the top.
function LeaderboardList.refresh(list: List)
	list.fresh = part()
	list.asked = nil
	list.failed = false
	list.want = LeaderboardConfig.PAGE
	list.changes = 0
end

-- Reads the board anew as far down as it's shown. The HERO board needs it for rows without a name: when
-- a player's card comes in, their other heroes take places too.
function LeaderboardList.reread(list: List)
	local want = list.want
	LeaderboardList.refresh(list)
	list.want = want
end

-- Where to ask again from for the rows still without a name: one place per page of them.
function LeaderboardList.nameless(list: List): { number }
	local places: { number } = {}
	for index, row in list.shown.rows do
		local from = (index - 1) // LeaderboardConfig.PAGE * LeaderboardConfig.PAGE + 1
		if row.name == nil and places[#places] ~= from then
			table.insert(places, from)
		end
	end
	return places
end

return LeaderboardList
