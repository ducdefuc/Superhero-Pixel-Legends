--!strict
local Features = game:GetService("ReplicatedStorage").Features
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Icons = require(Features.UI.UiIcons)
local Bosses = require(Features.WorldBoss.WorldBossDefinitions)
local Gear = require(Features.Gear.GearDefinitions)
local Stats = require(Features.Gear.GearStats)
local UI = require(script.Parent.WorldUI)
local C, P = Theme.COLORS, Theme.PALETTES
local scale = UDim2.fromScale
local commas = Kit.withCommas
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right
local Sheets = require(Features.Sprites.SpriteSheets)
local Config = require(Features.WorldBoss.WorldBossConfig)
local Rules = require(Features.WorldBoss.WorldBossRules)

type State = {
	window: number,
	boss: string,
	hp: number,
	damage: number,
	open: boolean,
	fell: boolean,
	now: number,
	endsAt: number,
	you: { damage: number, rank: number?, paid: number? },
	top: { { name: string, userId: number, damage: number } },
}
type Result = { window: number, boss: string, damage: number, total: number, ending: string }
type Callbacks = { watch: (boolean, number?) -> (), fight: (number) -> (), back: () -> (), leave: () -> () }
export type Menu = {
	open: () -> (),
	close: () -> (),
	loaded: () -> (),
	state: (State) -> (),
	result: (Result) -> (),
	refused: (string) -> (),
	paid: (any) -> (),
}
local WorldBossMenu = {}

local function clock(seconds: number): string
	local n = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d:%02d", n // 3600, n // 60 % 60, n % 60)
end

local function short(damage: number): string
	return if damage >= 1e6 then `{damage / 1e6}M` else `{damage / 1000}K`
end

local function rankText(s: State): string
	if s.you.rank then
		return `#{s.you.rank}`
	end
	if s.you.damage == 0 then
		return "--"
	end
	return if #s.top >= Config.BOARD_SIZE then `{Config.BOARD_SIZE}+` else "UPDATING"
end

local function nextBag(damage: number): string
	for _, step in Config.BAG_STEPS do
		if damage < step.damage then
			return "NEXT BAG AT " .. short(step.damage)
		end
	end
	return "MAX DAMAGE REWARD"
end

-- Preserve the scroll position across ten-second updates, even when ranks change.
local function board(parent: Frame)
	local card = UI.box(parent, "Leaderboard", 0, 0, 1, 0.425, C.Steel)
	UI.text(card, "Title", "TOP DAMAGE  •  ALL SERVERS", 0.02, 0.02, 0.96, 0.15, C.CyanLight)
	local list = UI.list(card, "Ranks", 0.015, 0.19, 0.97, 0.63)
	local empty = UI.text(card, "Empty", "BE THE FIRST TO STRIKE!", 0.06, 0.4, 0.88, 0.18, C.Muted)
	local mine = UI.text(card, "YourRank", "", 0.03, 0.84, 0.94, 0.14, C.GoldLight)
	local last: number? = nil
	return function(s: State)
		if last ~= s.window then
			list.CanvasPosition = Vector2.zero
		end
		last = s.window
		empty.Visible = #s.top == 0
		mine.Text = "YOUR RANK   " .. rankText(s)
		local height = math.max(1, #s.top / 4)
		-- CanvasSize scale is relative to the list parent, not the viewport.
		list.CanvasSize = scale(0, list.Size.Y.Scale * height)
		for index, row in s.top do
			local own = index == s.you.rank
			local name = "Row" .. index
			local r = list:FindFirstChild(name) :: Frame?
			if not r then
				r = UI.box(list, name, 0, 0, 1, 1)
				UI.text(r, "Rank", "#" .. index, 0.01, 0.1, 0.13, 0.8, if index <= 3 then C.GoldLight else C.Muted)
				UI.text(r, "Player", "", 0.16, 0.1, 0.44, 0.8, C.White, left)
				UI.text(r, "Damage", "", 0.61, 0.1, 0.37, 0.8, C.White, right)
			end
			r.Position = scale(0, (index - 1) / (4 * height))
			r.Size = UDim2.new(1, -8, 0.235 / height, 0)
			r.BackgroundColor3 = if own then C.CyanDeep elseif index % 2 == 1 then C.PlateTop else C.PlateBottom
			local player = r:FindFirstChild("Player") :: TextLabel
			player.Text = row.name
			player.TextColor3 = if own then C.GoldLight else C.White
			local amount = r:FindFirstChild("Damage") :: TextLabel
			amount.Text = commas(row.damage)
		end
		for i = #s.top + 1, Config.BOARD_SIZE do
			local row = list:FindFirstChild("Row" .. i)
			if not row then
				break
			end
			row:Destroy()
		end
	end
end

local function rewards(parent: Frame)
	UI.text(parent, "Rewards", "LOOT BAGS WHEN HE FALLS  •  HALF IF HE ESCAPES", 0, 0.439, 1, 0.062, C.GoldLight)
	local function tile(name: string, title: string, x: number, y: number)
		local cell = UI.box(parent, name, x, y, 0.49, 0.232, C.Steel, C.PlateBottom)
		UI.text(cell, "Heading", title, 0.02, 0.04, 0.96, 0.24, C.SteelLight)
		return cell
	end
	local steps = tile("Thresholds", "TOTAL DAMAGE", 0, 0.515)
	for i, step in Config.BAG_STEPS do
		local dx = 1 / #Config.BAG_STEPS
		UI.text(steps, "Goal", short(step.damage), (i - 1) * dx + 0.009, 0.36, dx - 0.018, 0.21)
		UI.text(steps, "Bags", tostring(step.bags), (i - 1) * dx, 0.64, dx, 0.27, C.GoldLight)
	end
	local extra = tile("Bonuses", "TOP 10 BONUS", 0.51, 0.515)
	for i, name in { "#1", "#2", "#3", "#4-10" } do
		UI.text(extra, "Place", name, (i - 1) * 0.25, 0.36, 0.25, 0.21)
		UI.text(extra, "Bags", "+" .. Config.TOP_EXTRA[i], (i - 1) * 0.25, 0.64, 0.25, 0.27, C.GoldLight)
	end
	local contents = tile("Contents", "EVERY BAG", 0, 0.767)
	for i, reward in
		{ { Icons.Gem, Config.BAG_GEMS }, { Icons.Ore, Config.BAG_ORE }, { Icons.Emblem, Config.BAG_EMBLEM_TOKENS } }
	do
		local x = (i - 1) / 3
		UI.image(contents, "Icon", reward[1] :: string, x, 0.3, 1 / 3, 0.34)
		UI.text(contents, "Count", commas(reward[2] :: number), x, 0.69, 1 / 3, 0.22, C.White)
	end
	local odds = tile("Odds", "+ 1 PIECE", 0.51, 0.767)
	for i, entry in Config.PIECE_ODDS do
		UI.text(
			odds,
			entry.rarity,
			string.format("%g%%", entry.chance * 100),
			(i - 1) / 3,
			0.33,
			1 / 3,
			0.21,
			C.Rarity[entry.rarity]
		)
	end
	return UI.button(odds, "ViewGear", "VIEW GEAR & ODDS", 0.04, 0.59, 0.92, 0.37, P.SpeedNormal)
end

-- Each rarity roll is split evenly across the pieces in that boss's pool.
local function drops(parent: Frame)
	local selector = UI.box(parent, "Drops", 0.015, 0.02, 0.424, 0.96, C.Steel)
	local detail = UI.box(parent, "Detail", 0.46, 0.02, 0.54, 0.96, C.Steel)
	local title = UI.text(detail, "Name", "", 0.04, 0.04, 0.92, 0.09, C.GoldLight)
	local meta = UI.text(detail, "Slot", "", 0.04, 0.15, 0.92, 0.066)
	local stats = UI.text(detail, "Stats", "", 0.04, 0.24, 0.92, 0.063, C.EmeraldLight)
	local passive = UI.text(detail, "Passive", "", 0.04, 0.36, 0.92, 0.07, C.CyanLight, left)
	local desc = UI.text(detail, "Effect", "", 0.04, 0.45, 0.92, 0.19, C.OffWhite, left)
	local ability = UI.text(detail, "Ability", "", 0.04, 0.68, 0.92, 0.07, C.GoldLight, left)
	local body = UI.text(detail, "Cast", "", 0.04, 0.76, 0.92, 0.2, C.OffWhite, left)
	for _, label in { desc, body } do
		label.TextWrapped = true
		label.Font = Enum.Font.GothamBold
	end
	return function(boss: Bosses.Boss)
		for _, child in selector:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		UI.text(selector, "Bag", string.upper(boss.bagName), 0.03, 0.023, 0.94, 0.07, C.GoldLight)
		local chosen: Frame? = nil
		for i, entry in Config.PIECE_ODDS do
			local y = 0.115 + (i - 1) * 0.292
			local pieces = (boss.pieces :: any)[entry.rarity] :: { string }
			UI.text(
				selector,
				"Rate",
				string.upper(entry.rarity) .. "  " .. string.format("%g%%", entry.chance * 100),
				0.02,
				y,
				0.96,
				0.06,
				C.Rarity[entry.rarity]
			)
			for j, id in pieces do
				local x = 0.042 + (j - 1) * 0.482
				local card = UI.box(selector, "Pick" .. id, x, y + 0.073, 0.43, 0.193, nil, C.PlateTop)
				UI.gear(card, id, 0.04, 0.08, 0.42, 0.84)
				local chance = entry.chance / #pieces
				UI.text(card, "Chance", string.format("%g%%", chance * 100), 0.5, 0.18, 0.48, 0.35, C.GoldLight)
				UI.text(card, "Each", "EACH", 0.5, 0.54, 0.48, 0.25, C.OffWhite)
				local tap = Kit.blankButton("Select", C.Ink, scale(0, 0), scale(1, 1), card)
				tap.BackgroundTransparency = 1
				tap.ZIndex = 10
				local function selectPiece()
					if chosen then
						chosen.BackgroundColor3 = C.PlateTop
					end
					chosen = card
					card.BackgroundColor3 = C.CyanDeep
					local def = Gear[id]
					title.Text = string.upper(def.name)
					meta.Text = string.upper(def.rarity .. "  •  " .. def.slot .. "  •  BEST S")
					meta.TextColor3 = C.Rarity[def.rarity]
					stats.Text = table.concat(Stats.describe(id, 1), "   ")
					local p, d = Stats.describePassive(id, 1)
					passive.Text = string.upper(p or "")
					desc.Text = d or ""
					local a, b, cd = Stats.describeAbility(id, 1)
					ability.Text = if a then string.upper(a) .. `  •  {cd}s` else "PASSIVE ONLY"
					body.Text = b or ""
				end
				tap.Activated:Connect(selectPiece)
				if i == 1 and j == 1 then
					selectPiece()
				end
			end
		end
	end
end

local function resultPage(parent: Frame)
	local art = UI.image(parent, "Boss", "", 0.02, 0.06, 0.28, 0.67)
	local name = UI.text(parent, "BossName", "", 0.01, 0.73, 0.3, 0.09, C.GoldLight)
	local ending = UI.text(parent, "Ending", "", 0.32, 0.02, 0.66, 0.11, C.CyanLight)
	local values = {}
	for i, caption in { "THIS FIGHT", "YOUR TOTAL", "YOUR RANK", "YOUR BAGS" } do
		local item = UI.box(
			parent,
			caption,
			0.32 + (i - 1) % 2 * 0.34,
			0.17 + ((i - 1) // 2) * 0.245,
			0.32,
			0.218,
			C.Steel,
			C.PlateBottom
		)
		UI.text(item, "Heading", caption, 0.03, 0.08, 0.94, 0.29, C.SteelLight)
		values[i] = UI.text(item, "Value", "--", 0.035, 0.45, 0.93, 0.44, C.GoldLight)
	end
	local note = UI.text(parent, "Note", "", 0.32, 0.663, 0.66, 0.105, C.OffWhite)
	local again = UI.button(parent, "Again", "FIGHT AGAIN", 0.32, 0.81, 0.38, 0.16, P.AutoOn)
	local leave = UI.button(parent, "Leave", "LEAVE", 0.72, 0.81, 0.26, 0.16, P.AutoOff)
	local function update(result: Result, s: State?, payout: any?)
		local boss = Bosses.byId[result.boss]
		local sprite = Sheets.enemies[boss.id]
		art.Image = if sprite.card then sprite.card.image else ""
		name.Text = string.upper(boss.name)
		local ends: { [string]: string } =
			{ Fell = "BOSS DEFEATED!", Time = "TIME'S UP!", Closed = "WINDOW CLOSED", Defeated = "YOUR TEAM FELL" }
		ending.Text = ends[result.ending] or "FIGHT OVER"
		values[1].Text = commas(result.damage)
		values[2].Text = commas(result.total)
		values[3].Text = if s then rankText(s) else "..."
		values[4].Text = if s
			then tostring(Rules.bagsFor(result.total, s.you.rank, s.fell or (s.open and s.now < s.endsAt)))
			else "..."
		note.Text = if s
				and not s.open
				and not s.fell
			then "HALF REWARDS • ROUNDED UP"
			else "ESTIMATE • FINAL RANK COUNTS"
		if payout then
			if payout.rank then
				values[3].Text = "#" .. payout.rank
			end
			values[4].Text = tostring(payout.bags)
			note.Text = if payout.fell then "PAID TO BAG" else "ESCAPED • HALF PAID TO BAG"
		end
	end
	return again, leave, update
end

function WorldBossMenu.create(layer: Frame, callbacks: Callbacks): Menu
	local modal = Theme.modal({
		name = "WorldBoss",
		title = "WORLD BOSS",
		parent = layer,
		size = scale(0.926, 0.854),
		showBack = true,
	})
	local root = modal.content
	local lobby = UI.box(root, "Lobby", 0, 0, 1, 1)
	lobby.BackgroundTransparency = 1
	local arena = UI.box(lobby, "Arena", 0.014, 0, 0.454, 1, C.Steel)
	local backdrop = UI.image(arena, "Backdrop", Sheets.backgrounds.BossRush.image, 0, 0, 1, 0.41)
	backdrop.ScaleType = Enum.ScaleType.Crop
	backdrop.ImageColor3 = Color3.fromRGB(180, 184, 218)
	local pose = UI.image(arena, "Idle", "", 0.006, 0.014, 0.37, 0.39)
	local name = UI.text(arena, "Name", "", 0.36, 0.035, 0.62, 0.105, C.GoldLight)
	local status = UI.text(arena, "State", "LOADING...", 0.37, 0.155, 0.6, 0.067, C.EmeraldLight)
	local countdown = UI.text(arena, "Countdown", "", 0.37, 0.265, 0.6, 0.06, C.White)
	local timer = UI.text(arena, "Clock", "", 0.37, 0.315, 0.6, 0.086, C.CyanLight)
	local bar = UI.box(arena, "SharedHP", 0.035, 0.431, 0.93, 0.075, C.Steel, C.Track)
	local fill = UI.box(bar, "Health", 0, 0, 0, 1, nil, C.White)
	Theme.gradient(fill, C.CrimsonLight, C.CrimsonDeep, 90)
	local hp = UI.text(bar, "Value", "", 0.02, 0.08, 0.96, 0.84)
	local damage = UI.text(arena, "Damage", "", 0.03, 0.528, 0.94, 0.068, C.GoldLight)
	local bags = UI.text(arena, "Bags", "", 0.023, 0.607, 0.954, 0.063, C.EmeraldLight)
	local rules = UI.text(
		arena,
		"Rules",
		`Fight as often as you like. Damage adds up across all servers. He hits your whole team harder every {Config.RAMP_EVERY}s.`,
		0.04,
		0.681,
		0.92,
		0.127,
		C.OffWhite
	)
	rules.TextWrapped = true
	rules.Font = Enum.Font.GothamBold
	local fight = UI.button(arena, "Fight", "FIGHT", 0.034, 0.837, 0.53, 0.132, P.AutoOn)
	local intel = UI.button(arena, "Intel", "BOSS INTEL", 0.583, 0.837, 0.382, 0.132, P.SpeedNormal)
	local side = UI.box(lobby, "Standings", 0.487, 0, 0.513, 1)
	side.BackgroundTransparency = 1
	local updateBoard = board(side)
	local gear = rewards(side)
	local preview = UI.box(root, "Gear", 0, 0, 1, 1)
	local showDrops = drops(preview)
	local info = UI.box(root, "Intel", 0.02, 0, 0.98, 1, C.Steel)
	local tip = UI.text(info, "Tip", "", 0.055, 0.145, 0.89, 0.215, C.White)
	tip.Font = Enum.Font.GothamBold
	tip.TextWrapped = true
	local kit = UI.text(info, "Kit", "", 0.04, 0.035, 0.92, 0.085, C.GoldLight)
	UI.text(info, "Heading", "NEXT UP", 0.04, 0.395, 0.92, 0.09, C.CyanLight)
	local upcoming = {}
	for i = 1, 2 do
		local card = UI.box(info, "Next" .. i, 0.03 + (i - 1) * 0.48, 0.52, 0.46, 0.415, C.Steel, C.PlateBottom)
		upcoming[i] = {
			art = UI.image(card, "Portrait", "", 0.02, 0.07, 0.38, 0.86),
			name = UI.text(card, "Name", "", 0.41, 0.18, 0.56, 0.26, C.GoldLight),
			time = UI.text(card, "Clock", "", 0.41, 0.55, 0.56, 0.2, C.White),
		}
	end
	local summary = UI.box(root, "Summary", 0.02, 0, 0.98, 1)
	summary.BackgroundTransparency = 1
	local again, leave, updateResult = resultPage(summary)
	local notice = UI.text(root, "Notice", "", 0.08, 0.63, 0.84, 0.16, C.GoldLight)
	notice.BackgroundColor3 = C.Ink
	notice.BackgroundTransparency = 0.05
	notice.Visible = false
	notice.ZIndex = 20
	local state: State? = nil
	local result: Result? = nil
	local payout: any = nil
	local pending = false
	local received = 0
	local page = lobby
	local function display(target: Frame)
		page = target
		for _, p in { lobby, info, preview, summary } do
			p.Visible = p == target
		end
		modal.titleLabel.Text = if target == preview
			then "BAG GEAR"
			elseif target == info then "BOSS INTEL"
			elseif target == summary then "FIGHT RESULT"
			else "WORLD BOSS"
		if modal.backButton then
			modal.backButton.root.Visible = target ~= summary
		end
	end
	local function now(s: State)
		return s.now + (os.clock() - received)
	end
	local function canFight(s: State?)
		return s ~= nil and s.open and not s.fell and now(s) < s.endsAt and not pending
	end
	local function tickUI()
		local s = state
		local live = canFight(s)
		local button = if result then again else fight
		button.root.Interactable = live
		button.setPalette(if live then P.AutoOn else P.AutoOff)
		button.setText(
			if pending
				then "STARTING..."
				elseif not s then "LOADING..."
				elseif live then (if result then "FIGHT AGAIN" else "FIGHT")
				elseif s.fell then "DEFEATED"
				else "ESCAPED"
		)
		if result and s and s.open and now(s) >= s.endsAt then
			s.open = false
			updateResult(result, s, payout)
		end
		if not s or result then
			return
		end
		local remaining = s.endsAt - now(s)
		local up = s.open and remaining > 0 and not s.fell
		status.Text = if s.fell then "DEFEATED!" elseif up then "UP NOW" else "ESCAPED"
		status.TextColor3 = if up then C.EmeraldLight else C.CrimsonLight
		countdown.Text = if up then "ESCAPES IN" else "NEXT WORLD BOSS IN"
		timer.Text = clock(remaining)
		for i, slot in upcoming do
			slot.time.Text = "IN " .. clock(Rules.windowStart(s.window + i) - now(s))
		end
		local sprite = Sheets.enemies[s.boss]
		local index = sprite.idle[if up then math.floor(os.clock() * 2) % 2 + 1 else 1] - 1
		pose.ImageRectOffset =
			Vector2.new(index % sprite.columns * sprite.cellSize.X, index // sprite.columns * sprite.cellSize.Y)
		pose.ImageColor3 = if up then C.White else C.Muted
	end
	local function refresh(s: State)
		local current = result
		if not modal.shade.Visible or (current and current.window ~= s.window) then
			return
		end
		if state and (s.now < state.now or s.window < state.window) then
			return
		end
		local changed = not state or state.window ~= s.window
		state = s
		received = os.clock()
		if current then
			if s.you.paid ~= nil then
				payout = { bags = s.you.paid, fell = s.fell }
			end
			updateResult(current, s, payout)
		else
			local boss = Bosses.byId[s.boss]
			if changed then
				display(lobby)
				local sprite = Sheets.enemies[s.boss]
				pose.Image = sprite.images[1]
				pose.ImageRectSize = sprite.cellSize
				name.Text = string.upper(boss.name)
				tip.Text = boss.tip
				kit.Text = string.upper(boss.traitName .. "  •  " .. boss.specialName .. "  •  " .. boss.twistName)
				for i, slot in upcoming do
					local nextBoss = Rules.bossOf(s.window + i)
					local icon = Sheets.enemies[nextBoss.id].icon
					slot.art.Image = if icon then icon.image else ""
					slot.name.Text = string.upper(nextBoss.name)
				end
			end
			local remaining = math.max(0, s.hp - s.damage)
			fill.Size = scale(remaining / s.hp, 1)
			hp.Text = `{commas(remaining)} / {commas(s.hp)} HP`
			damage.Text = "YOUR DAMAGE   " .. commas(s.you.damage)
			local count = if s.you.paid ~= nil
				then s.you.paid
				else Rules.bagsFor(s.you.damage, s.you.rank, s.fell or s.open)
			bags.Text = `YOUR BAGS  {count}  •  {if s.open then nextBag(s.you.damage) else "EVENT ENDED"}`
			updateBoard(s)
		end
		tickUI()
	end
	local function hide()
		if modal.shade.Visible then
			callbacks.watch(false, nil)
		end
		modal.shade.Visible = false
		pending = false
		result = nil
		state = nil
		notice.Visible = false
	end
	local function close()
		if not modal.shade.Visible or pending then
			return
		end
		local wasResult = result ~= nil
		hide()
		Sound.play("ui_modal_close")
		if wasResult then
			callbacks.leave()
		end
	end
	local function start()
		local s = state
		if s and canFight(s) then
			pending = true
			tickUI()
			Sound.play("ui_click")
			callbacks.fight(s.window)
		end
	end
	local function back()
		if pending then
			return
		end
		if page == preview or page == info then
			display(lobby)
		elseif page == summary then
			close()
		else
			hide()
			callbacks.back()
		end
	end
	if modal.backButton then
		modal.backButton.root.Activated:Connect(back)
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	leave.root.Activated:Connect(close)
	fight.root.Activated:Connect(start)
	again.root.Activated:Connect(start)
	intel.root.Activated:Connect(function()
		if state and not pending then
			display(info)
		end
	end)
	gear.root.Activated:Connect(function()
		if state and not pending then
			showDrops(Bosses.byId[state.boss])
			display(preview)
		end
	end)
	task.spawn(function()
		while root.Parent do
			if modal.shade.Visible then
				tickUI()
			end
			task.wait(0.25)
		end
	end)
	local function show(finished: Result?)
		pending = false
		state = nil
		result = finished
		payout = nil
		if finished then
			display(summary)
			updateResult(finished, nil, nil)
		else
			display(lobby)
			name.Text = ""
			pose.Image = ""
			status.Text = "LOADING..."
			timer.Text = ""
			countdown.Text = ""
			hp.Text = ""
			fill.Size = scale(0, 1)
			damage.Text = ""
			bags.Text = ""
			side.Visible = false
		end
		tickUI()
		UI.show(modal)
		callbacks.watch(true, if finished then finished.window else nil)
	end
	return {
		open = function()
			show(nil)
			Sound.play("ui_modal_open")
		end,
		loaded = function()
			if pending or result then
				hide()
			end
		end,
		close = close,
		result = show,
		state = function(s)
			refresh(s)
			side.Visible = true
		end,
		refused = function(reason)
			pending = false
			if not modal.shade.Visible then
				return
			end
			notice.Text = reason
			notice.Visible = true
			task.delay(3, function()
				notice.Visible = false
			end)
			local r = result
			callbacks.watch(true, if r then r.window else nil)
		end,
		paid = function(p)
			local r = result
			if r and p.window == r.window then
				payout = p
				updateResult(r, state, p)
			end
		end,
	}
end

return WorldBossMenu
