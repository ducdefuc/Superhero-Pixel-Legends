--!strict
-- MORE > REWARDS: three tabs. DAILY is the 7-day login calendar, QUESTS today's quests and this
-- week's, each set with its all-done bonus, ACHIEVEMENTS the achievements by category. Claims go to the server (`claim`); the
-- page shows what the player's data says (setData) and counts down to the next day (tick).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MoreKit = require(script.Parent.MoreKit)

type RewardsView = PlayerDataTypes.RewardsView

local COLORS = SuperheroTheme.COLORS

-- Asks the server to claim: ("ClaimDaily"), ("ClaimQuest", id or nil for all), ("ClaimAchievement",
-- id or nil for all).
export type Claim = (action: string, id: string?) -> ()

type DayCard = {
	root: Frame,
	stroke: UIStroke,
	tag: TextLabel,
	check: ImageLabel,
	-- A hero day's rarity, the picture that goes through the heroes it can give (tick), and the next one,
	-- loading unseen: the picture only changes to a loaded one.
	rarity: string?,
	portrait: ImageLabel?,
	upcoming: ImageLabel?,
}

export type RewardsPage = {
	root: Frame,
	tabs: MoreKit.TabBar,
	pages: { Frame },
	view: RewardsView?,
	-- DAILY.
	dayCards: { DayCard },
	dailyTitle: TextLabel,
	dailyClaim: SuperheroTheme.ArcadeButton,
	dailyStatus: TextLabel,
	-- QUESTS: rebuilt when the day's or week's quests change (questKey). The daily ones, then the
	-- weekly ones, each under a header with its count and ending with its bonus row.
	questList: MoreKit.List,
	questRows: { [string]: MoreKit.ProgressRow },
	bonusRow: MoreKit.ProgressRow?,
	weekBonusRow: MoreKit.ProgressRow?,
	dailyCount: TextLabel,
	weeklyCount: TextLabel,
	questKey: string,
	questTimer: TextLabel,
	questClaimAll: SuperheroTheme.ArcadeButton,
	-- ACHIEVEMENTS.
	achievementRows: { [string]: MoreKit.ProgressRow },
	categoryCounts: { [string]: TextLabel },
	achievementFooter: TextLabel,
	achievementClaimAll: SuperheroTheme.ArcadeButton,
	claim: Claim,
	scale: UIScale,
}

local RewardsPage = {}

-- The tabs' places in the tab bar. Each has a red dot while something in it can be claimed.
local DAILY_TAB = 1
local QUESTS_TAB = 2
local ACHIEVEMENTS_TAB = 3

-- List places in the QUESTS tab: the daily header, its rows and bonus, then the weekly ones.
local DAILY_ORDER = 0
local WEEKLY_ORDER = 100

-- Seconds each hero stays on a hero day's card.
local HERO_SECONDS = 2

-- Seconds as "3D 05H" (or MoreKit.duration under a day).
local function longDuration(seconds: number): string
	if seconds < RewardsConfig.DAY_SECONDS then
		return MoreKit.duration(seconds)
	end
	local total = math.floor(seconds)
	return string.format("%dD %02dH", total // RewardsConfig.DAY_SECONDS, (total % RewardsConfig.DAY_SECONDS) // 3600)
end

-- A hero day's art: its rarity's light and rays, with a hero in front (the hub's gift until the first one
-- has loaded). Returns the hero's picture and the next one's.
local function heroPicture(card: Frame, rarity: string): (ImageLabel, ImageLabel)
	local glow = MoreKit.frame("Glow", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), card, 7)
	glow.ClipsDescendants = true
	SuperheroTheme.styleRarityGlow(glow, rarity, true)
	local rays =
		SuperheroTheme.icon("Rays", UiIcons.Pets.Sunburst, UDim2.fromScale(0.5, 0.4), UDim2.fromScale(1.7, 1.1), glow)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.ImageColor3 = COLORS.Rarity[rarity]
	rays.ImageTransparency = 0.55
	rays.ZIndex = 7
	local function picture(name: string, image: string): ImageLabel
		local made = SuperheroTheme.icon(name, image, UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.94, 0.42), card)
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.ZIndex = 8
		return made
	end
	local upcoming = picture("NextHero", "")
	-- Not quite unseen, or it wouldn't load.
	upcoming.ImageTransparency = 0.996
	return picture("Hero", UiIcons.MoreMenu.Rewards), upcoming
end

local function buildDaily(page: RewardsPage, parent: Frame)
	page.dailyTitle = SuperheroTheme.text(
		"Title",
		"LOGIN CALENDAR",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.02),
		UDim2.fromScale(0.9, 0.1),
		parent,
		{ strokeThickness = 2, zIndex = 7 }
	)
	SuperheroTheme.text(
		"Rule",
		"ONE CLAIM A DAY. MISS A DAY AND NOTHING IS LOST: THE CALENDAR WAITS FOR YOU.",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.13),
		UDim2.fromScale(0.9, 0.06),
		parent,
		{ strokeThickness = 1.2, zIndex = 7 }
	)
	local row = MoreKit.frame("Days", UDim2.fromScale(0.01, 0.23), UDim2.fromScale(0.98, 0.46), parent, 6)
	local count = #RewardsConfig.DAILY
	local gap = 0.012
	local width = (1 - gap * (count - 1)) / count
	for day, reward in RewardsConfig.DAILY do
		local card, stroke =
			MoreKit.card(`Day{day}`, UDim2.fromScale((day - 1) * (width + gap), 0), UDim2.fromScale(width, 1), row, 7)
		SuperheroTheme.text(
			"Day",
			`DAY {day}`,
			COLORS.White,
			UDim2.fromScale(0.08, 0.04),
			UDim2.fromScale(0.84, 0.15),
			card,
			{ strokeThickness = 1.6, zIndex = 8 }
		)
		local portrait: ImageLabel?, upcoming: ImageLabel? = nil, nil
		local top, bottom, tint = "", "", COLORS.GoldLight
		if reward.hero then
			portrait, upcoming = heroPicture(card, reward.hero)
			top, bottom, tint = string.upper(reward.hero), "HERO", COLORS.Rarity[reward.hero]
		else
			-- One thing a day: "2,000" over "GEMS", "x1 LUCKY" over "RECRUIT".
			local part = MoreKit.rewardParts(reward)[1]
			local words = string.split(part.name, " ")
			bottom = table.remove(words) :: string
			top = table.concat({ part.amount, table.unpack(words) }, " ")
			local icon =
				SuperheroTheme.icon("Icon", part.icon, UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.68, 0.34), card)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.ZIndex = 8
		end
		for index, line in { top, bottom } do
			SuperheroTheme.text(
				`Line{index}`,
				line,
				if index == 1 then tint else COLORS.White,
				UDim2.fromScale(0.06, 0.48 + index * 0.12),
				UDim2.fromScale(0.88, 0.11),
				card,
				{ strokeThickness = 1.3, zIndex = 9 }
			)
		end
		local tag = SuperheroTheme.text(
			"Tag",
			"",
			COLORS.EmeraldLight,
			UDim2.fromScale(0.04, 0.86),
			UDim2.fromScale(0.92, 0.11),
			card,
			{ strokeThickness = 1.3, zIndex = 8 }
		)
		local check =
			SuperheroTheme.icon("Check", UiIcons.Check, UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.7, 0.4), card)
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.ZIndex = 9
		check.Visible = false
		table.insert(page.dayCards, {
			root = card,
			stroke = stroke,
			tag = tag,
			check = check,
			rarity = reward.hero,
			portrait = portrait,
			upcoming = upcoming,
		})
	end
	page.dailyClaim = MoreKit.button(
		"Claim",
		"CLAIM TODAY'S REWARD",
		UDim2.fromScale(0.3, 0.74),
		UDim2.fromScale(0.4, 0.14),
		parent,
		"Green",
		8
	)
	page.dailyClaim.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		page.claim("ClaimDaily", nil)
	end)
	page.dailyStatus = SuperheroTheme.text(
		"Status",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.1, 0.9),
		UDim2.fromScale(0.8, 0.08),
		parent,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
end

local function buildQuests(page: RewardsPage, parent: Frame)
	page.questList = MoreKit.list(parent, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.85), page.scale, 0.085, 38, 74)
	page.dailyCount = MoreKit.header(page.questList, "DAILY QUESTS", DAILY_ORDER)
	page.weeklyCount = MoreKit.header(page.questList, "WEEKLY QUESTS", WEEKLY_ORDER)
	page.questTimer = SuperheroTheme.text(
		"Timer",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.01, 0.9),
		UDim2.fromScale(0.74, 0.07),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 7 }
	)
	page.questClaimAll = MoreKit.button(
		"ClaimAll",
		"CLAIM ALL",
		UDim2.fromScale(0.76, 0.87),
		UDim2.fromScale(0.24, 0.13),
		parent,
		"Green",
		8
	)
	page.questClaimAll.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		page.claim("ClaimQuest", nil)
	end)
end

local function buildAchievements(page: RewardsPage, parent: Frame)
	local list = MoreKit.list(parent, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.85), page.scale, 0.085, 38, 74)
	local order = 0
	for _, category in RewardsConfig.CATEGORIES do
		order += 1
		page.categoryCounts[category] = MoreKit.header(list, category, order)
		for _, entry in RewardsConfig.ACHIEVEMENTS do
			if entry.category == category then
				order += 1
				local id = entry.id
				page.achievementRows[id] = MoreKit.progressRow(
					list,
					order,
					MoreKit.MEASURE_ICONS[entry.measure] or UiIcons.Star,
					entry.text,
					entry.reward,
					function()
						SoundPlayer.play("ui_click")
						page.claim("ClaimAchievement", id)
					end
				)
			end
		end
	end
	list.layout()
	page.achievementFooter = SuperheroTheme.text(
		"Footer",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.01, 0.9),
		UDim2.fromScale(0.6, 0.07),
		parent,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 7 }
	)
	page.achievementClaimAll = MoreKit.button(
		"ClaimAll",
		"CLAIM ALL",
		UDim2.fromScale(0.76, 0.87),
		UDim2.fromScale(0.24, 0.13),
		parent,
		"Green",
		8
	)
	page.achievementClaimAll.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		page.claim("ClaimAchievement", nil)
	end)
end

function RewardsPage.create(parent: Frame, scale: UIScale, claim: Claim): RewardsPage
	local root = MoreKit.frame("Rewards", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), parent, 6)
	local page: RewardsPage
	local pages: { Frame } = {}
	local tabs = MoreKit.tabBar(
		root,
		{ "DAILY", "QUESTS", "ACHIEVEMENTS" },
		UDim2.fromScale(0, 0.005),
		UDim2.fromScale(1, 0.1),
		function(index)
			SoundPlayer.play("ui_tab")
			for other, frame in pages do
				frame.Visible = other == index
			end
		end
	)
	for index = 1, 3 do
		local frame = MoreKit.frame(`Page{index}`, UDim2.fromScale(0, 0.13), UDim2.fromScale(1, 0.87), root, 6)
		frame.Visible = index == 1
		pages[index] = frame
	end
	page = {
		root = root,
		tabs = tabs,
		pages = pages,
		view = nil,
		dayCards = {},
		dailyTitle = nil :: any,
		dailyClaim = nil :: any,
		dailyStatus = nil :: any,
		questList = nil :: any,
		questRows = {},
		bonusRow = nil,
		weekBonusRow = nil,
		dailyCount = nil :: any,
		weeklyCount = nil :: any,
		questKey = "",
		questTimer = nil :: any,
		questClaimAll = nil :: any,
		achievementRows = {},
		categoryCounts = {},
		achievementFooter = nil :: any,
		achievementClaimAll = nil :: any,
		claim = claim,
		scale = scale,
	}
	buildDaily(page, pages[1])
	buildQuests(page, pages[2])
	buildAchievements(page, pages[3])
	tabs.select(1)
	return page
end

-- Shows tab `index` (1 DAILY, 2 QUESTS, 3 ACHIEVEMENTS).
function RewardsPage.showTab(page: RewardsPage, index: number)
	page.tabs.select(index)
	for other, frame in page.pages do
		frame.Visible = other == index
	end
end

-- The tab with something to claim first (DAILY if nothing is), for opening the page.
function RewardsPage.bestTab(page: RewardsPage): number
	local view = page.view
	if view == nil or not view.dailyClaimed then
		return 1
	end
	for _, quest in view.quests do
		local entry = RewardsConfig.questById[quest.id]
		if entry and not quest.claimed and quest.progress >= entry.goal then
			return 2
		end
	end
	for _, quest in view.weekly do
		local entry = RewardsConfig.weeklyById[quest.id]
		if entry and not quest.claimed and quest.progress >= entry.goal then
			return 2
		end
	end
	if view.claimable > 0 then
		return 3
	end
	return 1
end

local function rebuildQuests(page: RewardsPage, view: RewardsView)
	for _, row in page.questRows do
		row.root:Destroy()
	end
	table.clear(page.questRows)
	if page.bonusRow then
		page.bonusRow.root:Destroy()
	end
	if page.weekBonusRow then
		page.weekBonusRow.root:Destroy()
	end
	-- One set's rows after its header (at `first`), then its bonus row.
	local function addSet(
		quests: { { id: string, progress: number, claimed: boolean } },
		byId: { [string]: RewardsConfig.Quest },
		first: number,
		bonusText: string,
		bonus: RewardsConfig.Reward
	): MoreKit.ProgressRow
		for index, quest in quests do
			local entry = byId[quest.id]
			if entry then
				local id = quest.id
				page.questRows[id] = MoreKit.progressRow(
					page.questList,
					first + index,
					MoreKit.MEASURE_ICONS[entry.stat] or UiIcons.Star,
					entry.text,
					entry.reward,
					function()
						SoundPlayer.play("ui_click")
						page.claim("ClaimQuest", id)
					end
				)
			end
		end
		local row = MoreKit.progressRow(
			page.questList,
			first + #quests + 1,
			UiIcons.MoreMenu.Rewards,
			bonusText,
			bonus,
			function()
				SoundPlayer.play("ui_click")
				page.claim("ClaimQuest", nil)
			end
		)
		-- The bonus is paid with the last quest's claim, so it has no button of its own.
		row.claim.root.Visible = false
		return row
	end
	page.bonusRow = addSet(
		view.quests,
		RewardsConfig.questById,
		DAILY_ORDER,
		"BONUS: CLAIM EVERY DAILY QUEST",
		RewardsConfig.QUEST_BONUS
	)
	page.weekBonusRow = addSet(
		view.weekly,
		RewardsConfig.weeklyById,
		WEEKLY_ORDER,
		"BONUS: CLAIM EVERY WEEKLY QUEST",
		RewardsConfig.WEEKLY_BONUS
	)
	page.questList.layout()
end

function RewardsPage.setData(page: RewardsPage, view: RewardsView)
	page.view = view

	-- DAILY: days before dailyNext are claimed this time round; if today's was claimed, dailyNext is
	-- tomorrow's.
	page.dailyTitle.Text = if view.dailyClaimed
		then `LOGIN CALENDAR  -  DAY {(view.dailyNext - 2) % #RewardsConfig.DAILY + 1} OF {#RewardsConfig.DAILY} CLAIMED`
		else `LOGIN CALENDAR  -  DAY {view.dailyNext} OF {#RewardsConfig.DAILY}`
	for day, card in page.dayCards do
		local claimed = day < view.dailyNext and not (view.dailyNext == 1 and not view.dailyClaimed)
		if view.dailyNext == 1 and view.dailyClaimed then
			-- Day 7 was claimed today: the whole week shows claimed until tomorrow.
			claimed = true
		end
		local isToday = day == view.dailyNext and not view.dailyClaimed
		local isTomorrow = day == view.dailyNext and view.dailyClaimed
		claimed = claimed and not isTomorrow
		card.check.Visible = claimed
		card.root.BackgroundTransparency = if claimed then 0.45 else 0
		card.stroke.Color = if isToday then COLORS.Gold elseif isTomorrow then COLORS.Cyan else COLORS.Steel
		card.stroke.Thickness = if isToday then 3 else 2
		MoreKit.trim(
			card.root,
			isToday,
			if isTomorrow then COLORS.CyanLight elseif claimed then COLORS.EmeraldLight else nil
		)
		if card.rarity and not (isToday or isTomorrow or claimed) then
			SuperheroTheme.rarityTrim(card.root:FindFirstChild("Bevel") :: ImageLabel, card.rarity)
		end
		card.tag.Text = if isToday then "TODAY!" elseif isTomorrow then "TOMORROW" elseif claimed then "CLAIMED" else ""
		card.tag.TextColor3 = if isToday then COLORS.GoldLight else COLORS.EmeraldLight
	end
	page.dailyClaim.root.Visible = not view.dailyClaimed
	-- Once claimed, the countdown takes the button's place, clear of the "+2,000 GEMS" message at the bottom.
	page.dailyStatus.Position = UDim2.fromScale(0.1, if view.dailyClaimed then 0.77 else 0.9)
	page.tabs.setNotify(DAILY_TAB, not view.dailyClaimed)

	-- QUESTS: rebuilt when the day's or week's quests change.
	local ids = {}
	for _, quest in view.quests do
		table.insert(ids, quest.id)
	end
	for _, quest in view.weekly do
		table.insert(ids, quest.id)
	end
	local key = `{view.day}:{view.week}:{table.concat(ids, ",")}`
	if key ~= page.questKey then
		page.questKey = key
		rebuildQuests(page, view)
	end
	local ready = 0
	-- One set's rows; returns how many are claimed.
	local function showSet(
		quests: { { id: string, progress: number, claimed: boolean } },
		byId: { [string]: RewardsConfig.Quest }
	): number
		local claimedCount = 0
		for _, quest in quests do
			local entry = byId[quest.id]
			local row = page.questRows[quest.id]
			if entry and row then
				row.set(quest.progress, entry.goal, quest.claimed)
				if quest.claimed then
					claimedCount += 1
				elseif quest.progress >= entry.goal then
					ready += 1
				end
			end
		end
		return claimedCount
	end
	local dailyClaimed = showSet(view.quests, RewardsConfig.questById)
	local weeklyClaimed = showSet(view.weekly, RewardsConfig.weeklyById)
	page.dailyCount.Text = `{dailyClaimed} / {#view.quests}`
	page.weeklyCount.Text = `{weeklyClaimed} / {#view.weekly}`
	if page.bonusRow then
		page.bonusRow.set(dailyClaimed, #view.quests, view.questBonus)
		page.bonusRow.claim.root.Visible = false
	end
	if page.weekBonusRow then
		page.weekBonusRow.set(weeklyClaimed, #view.weekly, view.weekBonus)
		page.weekBonusRow.claim.root.Visible = false
	end
	page.questClaimAll.root.Visible = ready > 0
	page.tabs.setNotify(QUESTS_TAB, ready > 0)

	-- ACHIEVEMENTS.
	local claimedTotal, readyTotal = 0, 0
	local perCategory: { [string]: { number } } = {}
	for _, entry in RewardsConfig.ACHIEVEMENTS do
		local progress = view.achievements[entry.id] or 0
		local claimed = table.find(view.achievementsClaimed, entry.id) ~= nil
		local row = page.achievementRows[entry.id]
		if row then
			row.set(progress, entry.goal, claimed)
		end
		local counts = perCategory[entry.category] or { 0, 0 }
		perCategory[entry.category] = counts
		counts[2] += 1
		if claimed then
			claimedTotal += 1
			counts[1] += 1
		elseif progress >= entry.goal then
			readyTotal += 1
		end
	end
	for category, label in page.categoryCounts do
		local counts = perCategory[category] or { 0, 0 }
		label.Text = `{counts[1]} / {counts[2]}`
	end
	page.achievementFooter.Text = `ACHIEVEMENTS CLAIMED {claimedTotal} / {#RewardsConfig.ACHIEVEMENTS}`
	page.achievementClaimAll.root.Visible = readyTotal > 0
	page.tabs.setNotify(ACHIEVEMENTS_TAB, readyTotal > 0)
end

-- Updates the countdowns to the next day (`now`: the server's time) and the hero days' pictures.
function RewardsPage.tick(page: RewardsPage, now: number)
	local heroes = SummonOdds.heroesByRarity(nil, now)
	for _, card in page.dayCards do
		local pool = if card.rarity then heroes[card.rarity] else nil
		if pool and card.portrait and card.upcoming then
			local image = SpriteSheets.heroes[pool[now // HERO_SECONDS % #pool + 1]].card.image
			if card.upcoming.Image ~= image then
				if card.upcoming.IsLoaded then
					card.portrait.Image = card.upcoming.Image
				end
				card.upcoming.Image = image
			end
		end
	end
	local left = MoreKit.duration(RewardsConfig.secondsToNextDay(now))
	local view = page.view
	page.dailyStatus.Text = if view and view.dailyClaimed
		then `CLAIMED! NEXT REWARD IN {left}`
		else "YOUR DAILY REWARD IS READY!"
	page.questTimer.Text =
		`NEW DAILY QUESTS IN {left}  -  WEEKLY IN {longDuration(RewardsConfig.secondsToNextWeek(now))}`
end

return RewardsPage
