--!strict
-- Solo ladder and party navigation. The server owns the run, drop roll and restart clock.
local Client = script.Parent.Parent
local F = game:GetService("ReplicatedStorage").Features
local Config = require(F.Raids.RaidsConfig)
local Defs = require(F.Raids.RaidsDefinitions)
local Rules = require(F.Raids.RaidsRules)
local Data = require(F.PlayerData.PlayerDataTypes)
local Heroes = require(F.Heroes.HeroDefinitions)
local HeroStats = require(F.Heroes.HeroStats)
local Slots = require(F.Heroes.TeamSlots)
local Emblems = require(F.Emblems.EmblemStats)
local Pets = require(F.Pets.PetStats)
local Gear = require(F.Gear.GearDefinitions)
local Stats = require(F.Gear.GearStats)
local GearConfig = require(F.Gear.GearConfig)
local Sheets = require(F.Sprites.SpriteSheets)
local HeroArt = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local Kit = require(Client.UI.MenuKit)
local Theme = require(Client.UI.SuperheroTheme)
local UI = require(Client.WorldBoss.WorldUI)
local C, P = Theme.COLORS, Theme.PALETTES
local scale, commas = UDim2.fromScale, Kit.withCommas
local left = Enum.TextXAlignment.Left
local Menu = {}
type Boss = Defs.Boss
type View = Data.PlayerView
type Callbacks = {
	party: (string, any?, any?) -> (),
	focus: () -> (),
	fight: (string, string, { string }) -> (),
	auto: (boolean) -> (),
	leave: () -> (),
	back: () -> (),
}
export type Menu = {
	open: () -> (),
	close: () -> (),
	data: (View) -> (),
	loaded: (boolean) -> (),
	event: (string, any) -> (),
}

local Panel = require(script.Parent.PartyPanel)
local click, button = Panel.click, Panel.button
local me = game:GetService("Players").LocalPlayer.UserId

local function artwork(parent: Instance, boss: Boss)
	local bg = UI.image(parent, "Map", Sheets.backgrounds[boss.background].image, 0, 0, 1, 1)
	bg.ScaleType = Enum.ScaleType.Crop
	bg.ImageColor3 = Color3.fromRGB(205, 211, 235)
	local sprite = Sheets.enemies[boss.id]
	local pose = UI.image(parent, "Boss", sprite.images[1], 0.04, 0.12, 0.92, 0.70)
	pose.ImageRectSize = sprite.cellSize
	local function frame(k: number)
		local n = sprite.idle[k] - 1
		pose.ImageRectOffset =
			Vector2.new(n % sprite.columns * sprite.cellSize.X, math.floor(n / sprite.columns) * sprite.cellSize.Y)
	end
	frame(1)
	task.spawn(function()
		local i = 1
		while pose:IsDescendantOf(game) and parent.Parent do
			task.wait(0.45)
			if not pose.Parent then
				break
			end
			i = i % #sprite.idle + 1
			frame(i)
		end
	end)
	UI.text(parent, "Name", string.upper(boss.name), 0.035, 0.025, 0.93, 0.135, C.GoldLight)
end

local function rewards(parent: Instance, pay: Rules.Pay, x: number, y: number, w: number, h: number)
	local row = UI.box(parent, "Rewards", x, y, w, h, C.SteelDeep)
	local art = { Icons.Gem, Icons.Scrolls[pay.scroll], Icons.Ore, Icons.Emblem }
	local labels = { "GEMS", string.upper(pay.scroll) .. " XP", "ORE", "TOKENS" }
	for i, n in { pay.gems, pay.scrolls, pay.ore, pay.tokens } do
		local u = (i - 1) / 4
		UI.image(row, labels[i], art[i], u + 0.014, 0.08, 0.08, 0.51)
		UI.text(row, "Amount", tostring(n), u + 0.10, 0.075, 0.132, 0.46, C.White, left)
		UI.text(row, "Currency", labels[i], u + 0.009, 0.62, 0.232, 0.26, C.SteelLight)
	end
end

-- Keep the long boss descriptions and six-stone passive readable even on small phones.
local function notes(parent: Instance, heading: string, sub: string, lines: { { string } })
	local detail = UI.box(parent, "Details", 0.399, 0.015, 0.59, 0.97, C.Steel)
	UI.text(detail, "Heading", heading, 0.034, 0.03, 0.93, 0.098, C.GoldLight, left)
	UI.text(detail, "Subheading", sub, 0.035, 0.15, 0.93, 0.065, C.CyanLight, left)
	local list = UI.list(detail, "Notes", 0.035, 0.25, 0.945, 0.716)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list
	for i, pair in lines do
		for j, line in pair do
			local label = UI.text(
				list,
				if j == 1 then "Section" else "Description",
				line,
				0,
				0,
				0.965,
				0,
				if j == 1 then C.GoldLight else C.OffWhite,
				left
			)
			label.TextScaled = false
			label.TextWrapped = true
			label.Font = if j == 1 then Enum.Font.GothamBold else Enum.Font.GothamMedium
			label.AutomaticSize = Enum.AutomaticSize.Y
			label.LayoutOrder = i * 2 + j
			local function resize()
				label.TextSize = math.clamp(math.floor(list.AbsoluteSize.X / 29), 14, 25)
			end
			resize()
			list:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
		end
	end
end

-- Keep sub-percent chances visible after splitting a rarity across items.
local function percent(chance: number): string
	return string.format("%.6g%%", chance * 100)
end

local function info(parent: Frame, boss: Boss, tier: number, selected: string?, pick: (string?) -> ())
	local odds = Rules.dropChances(boss, tier)
	local difficulty = string.upper(Config.DIFFICULTIES[tier])
	button(
		parent,
		"BossInfo",
		"BOSS INFO",
		0.012,
		0.013,
		0.365,
		0.13,
		if selected then P.SpeedNormal else P.SpeedMax,
		function()
			pick(nil)
		end
	)
	for i, item in boss.items do
		local id = item.id
		local def = Gear[id]
		local color = C.Rarity[def.rarity]
		local row = UI.box(
			parent,
			"Drop" .. i,
			0.012,
			0.17 + (i - 1) * 0.167,
			0.365,
			0.148,
			if id == selected then C.GoldLight else C.SteelDeep,
			if id == selected then C.CyanDeep else C.Inset
		)
		UI.gear(row, id, 0.014, 0.075, 0.14, 0.85)
		UI.text(row, "Piece", string.upper(def.name), 0.182, 0.09, 0.79, 0.38, color, left)
		UI.text(
			row,
			"Chance",
			percent(odds[id]) .. "  •  " .. string.upper(def.rarity),
			0.182,
			0.56,
			0.78,
			0.29,
			C.White,
			left
		)
		click(row, "Inspect", 0, 0, 1, 1, function()
			pick(id)
		end)
	end
	if selected then
		local item = Gear[selected]
		local passive, desc = Stats.describePassive(selected, 1)
		local ability, cast, cd = Stats.describeAbility(selected, 1)
		local lines = {
			{ "BEST S   •   " .. string.upper(item.slot), table.concat(Stats.describe(selected, 1), "    ") },
			{ string.upper(passive or ""), desc or "" },
		}
		if ability then
			table.insert(lines, { string.upper(ability) .. "   •   " .. tostring(cd) .. "s", cast or "" })
		end
		notes(
			parent,
			string.upper(item.name),
			difficulty .. "   •   " .. percent(odds[selected]) .. " PER WIN",
			lines
		)
	else
		notes(
			parent,
			string.upper(boss.name) .. "   •   " .. difficulty,
			boss.title .. "   /   " .. string.upper(boss.origin),
			{
				{ "STORY", boss.story },
				{ "BATTLE TIP", boss.tip },
				{ "TRAIT   /   " .. boss.traitName, boss.trait },
				{ "ULTIMATE   /   " .. boss.specialName, boss.special },
				{ "HALF HP   /   " .. boss.twistName, boss.twist },
			}
		)
	end
end

-- Sort by the same equipped power as the server. Place tanks at the front for BEST TEAM.
local roles: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }
local function bonuses(view: View)
	return Emblems.heroBonuses(view.gear, view.emblems, view.heroes, Pets.equippedPassive(view.pets, view.equippedPet))
end
local function roster(view: View)
	local bonus = bonuses(view)
	local ordered: { string } = {}
	local power: { [string]: number } = {}
	for id, h in view.heroes do
		if Heroes[id] then
			power[id] = HeroStats.power(id, h.level, h.grade, bonus[id], h.ascended)
			table.insert(ordered, id)
		end
	end
	local function stronger(a: string, b: string)
		return if power[a] == power[b] then a < b else power[a] > power[b]
	end
	table.sort(ordered, stronger)
	local best = table.move(ordered, 1, math.min(Config.TEAM_SIZE, #ordered), 1, {})
	table.sort(best, function(a, b)
		local x, y = roles[Heroes[a].role], roles[Heroes[b].role]
		return if x == y then stronger(a, b) else x < y
	end)
	return ordered, power, best
end

local function portrait(icon: ImageLabel, data: View, id: string)
	local art = HeroArt.of(id, data.heroes[id].ascended)
	if art and art.icon.image ~= "" then
		icon.Image = art.icon.image
	else
		Kit.showArt(icon, id, true, false)
	end
end

local function picker(
	root: Frame,
	data: View,
	slot: number,
	team: { string },
	ids: { string },
	powers: { [string]: number },
	choose: (string) -> (),
	best: () -> (),
	action: string?
)
	UI.text(root, "Position", "CHOOSE HERO   /   " .. Slots.NAMES[slot], 0.014, 0.016, 0.58, 0.106, C.GoldLight, left)
	button(root, "Best", action or "BEST TEAM", 0.67, 0.008, 0.315, 0.13, P.AutoOn, best)
	local grid = UI.list(root, "Roster", 0.005, 0.177, 0.99, 0.81)
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.Parent = grid
	local function resize()
		layout.CellSize =
			UDim2.fromOffset(math.floor((grid.AbsoluteSize.X - 32) / 4), math.floor(grid.AbsoluteSize.Y * 0.29))
		grid.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 4)
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
	resize()
	for i, id in ids do
		local hero = Heroes[id]
		local position = table.find(team, id)
		local card = UI.box(
			grid,
			id,
			0,
			0,
			1,
			1,
			if position then C.GoldLight else C.SteelDeep,
			if position then C.CyanDeep else C.Inset
		)
		card.LayoutOrder = i
		local icon = UI.image(card, "Hero", "", 0.01, 0.04, 0.32, 0.92)
		portrait(icon, data, id)
		UI.text(
			card,
			"HeroName",
			string.upper(HeroStats.displayName(id, data.heroes[id].ascended)),
			0.355,
			0.09,
			0.63,
			0.36,
			C.Rarity[hero.rarity],
			left
		)
		UI.text(
			card,
			"Power",
			(if position then Slots.SHORT[position] .. "  " else "") .. commas(powers[id]),
			0.355,
			0.55,
			0.63,
			0.29,
			C.White,
			left
		)
		click(card, "Choose", 0, 0, 1, 1, function()
			choose(id)
		end)
	end
end
local function summary(root: Frame, boss: Boss, result: any)
	local arena = UI.box(root, "Arena", 0.01, 0.018, 0.37, 0.756, C.Steel)
	artwork(arena, boss)
	UI.text(arena, "Difficulty", string.upper(result.difficulty), 0.05, 0.82, 0.9, 0.13, C.GoldLight)
	UI.text(
		root,
		"Record",
		string.format(
			"%ds   •   FALLS %d   •   RAIDS WON %d",
			math.round(result.seconds),
			result.falls,
			result.raidsWon
		),
		0.41,
		0.016,
		0.57,
		0.086,
		C.SteelLight
	)
	if result.won then
		rewards(root, result, 0.405, 0.14, 0.58, 0.205)
		local roll = result.drop or result.pending
		local loot = UI.box(root, "Loot", 0.405, 0.385, 0.58, 0.204, C.SteelDeep)
		if roll then
			local item = Gear[roll.gearId]
			UI.gear(loot, roll.gearId, 0.02, 0.08, 0.14, 0.84)
			UI.text(
				loot,
				"Name",
				string.upper(item.name) .. "   •   " .. Stats.grade(roll.quality),
				0.185,
				0.1,
				0.79,
				0.38,
				C.Rarity[item.rarity],
				left
			)
			local status = if result.pending
				then "HELD UNTIL BAG HAS ROOM"
				elseif result.soldGems > 0 then (if result.autoSold then "AUTO-SOLD" else "BAG FULL • SOLD")
					.. "  +"
					.. result.soldGems
					.. " GEMS"
				else "ADDED TO BAG"
			UI.text(loot, "Delivery", status, 0.185, 0.55, 0.78, 0.31, C.White, left)
		else
			UI.text(loot, "NoDrop", "NO GEAR THIS RUN", 0.05, 0.25, 0.9, 0.5, C.Muted)
		end
		local opened = {}
		for _, key in result.opened do
			local parts = string.split(key, "/")
			table.insert(
				opened,
				string.upper(if parts[1] == boss.id then parts[2] else Defs.byId[parts[1]].name .. " " .. parts[2])
			)
		end
		if #opened > 0 then
			local line = UI.text(
				root,
				"Unlocked",
				"UNLOCKED   " .. table.concat(opened, "  /  "),
				0.402,
				0.609,
				0.59,
				0.084,
				C.EmeraldLight
			)
			line.Font = Enum.Font.GothamBold
			line.TextWrapped = true
		end
	else
		UI.text(root, "Lost", "YOUR TEAM FELL", 0.41, 0.16, 0.57, 0.108, C.GoldLight)
		local tip = UI.text(root, "Tip", boss.tip, 0.418, 0.32, 0.55, 0.33, C.OffWhite)
		tip.TextWrapped = true
		tip.Font = Enum.Font.GothamBold
	end
end

function Menu.create(layer: Frame, callbacks: Callbacks): Menu
	local modal =
		Theme.modal({ name = "Raids", title = "RAIDS", parent = layer, size = scale(0.926, 0.87), showBack = true })
	local root = UI.box(modal.content, "Page", 0, 0, 1, 1)
	root.BackgroundTransparency = 1
	local view: View? = nil
	local team: { string } = {}
	local boss = Defs.BOSSES[1]
	local tier = 1
	local page = "Lobby"
	local party: Panel.Party? = nil
	local parties: { Panel.Party }? = nil
	local invitation: Frame? = nil
	local function dismiss()
		if invitation then
			invitation:Destroy()
			invitation = nil
		end
	end
	local slot = 1
	local selected: string? = nil
	local result: any = nil
	local pending = false
	local auto = false
	local notice = ""
	local countdown: TextLabel? = nil
	local deadline = 0
	local render: () -> ()
	local updatePower: ((View) -> ())? = nil

	local function hide()
		modal.shade.Visible = false
		updatePower = nil
		root:ClearAllChildren()
		countdown = nil
		deadline = 0
		pending = false
		result = nil
	end
	local function send(verb: string, a: any?, b: any?)
		notice = ""
		if verb == "Configure" then
			page = "Party"
		end
		callbacks.party(verb, a, b)
	end
	local function navigate(nextPage: string, index: number?)
		if nextPage == "Auto" and party then
			callbacks.auto(not party.autoRaid)
			return
		end
		if nextPage == "Resume" then
			hide()
			return
		end
		if index then
			slot = index
		end
		page = nextPage
		notice = ""
		render()
	end
	local function leave()
		if pending then
			return
		end
		if party then
			if party.phase == "Fighting" and not result then
				hide()
			else
				send("Leave")
			end
			return
		end
		local finished = result ~= nil
		hide()
		if finished then
			callbacks.leave()
		end
	end
	local function lobby()
		page = "Lobby"
		notice = ""
		selected = nil
		render()
	end
	local function back()
		if pending then
			return
		end
		if party then
			if result then
				if party.leader == me then
					send("Lobby")
				else
					send("Leave")
				end
			elseif page ~= "Party" then
				navigate("Party")
			else
				leave()
			end
		elseif result then
			-- Leaving the old run cancels even a restart already queued on the server.
			callbacks.leave()
			result = nil
			deadline = 0
			lobby()
		elseif page == "Info" and selected then
			selected = nil
			render()
		elseif page ~= "Lobby" then
			lobby()
		else
			hide()
			callbacks.back()
		end
	end
	local function fight()
		if pending or not view or deadline > 0 then
			return
		end
		local ok, why = Rules.open(view.raids, boss.id, tier)
		local ids, reason = Rules.squad(view.heroes, team)
		if not ok or not ids then
			notice = if ok then reason else why
			render()
			return
		end
		pending = true
		notice = "STARTING..."
		render()
		callbacks.fight(boss.id, Config.DIFFICULTIES[tier], ids)
	end
	local function toggle()
		if pending then
			return
		end
		callbacks.auto(not auto)
	end
	local function autoButton(x: number, w: number)
		button(
			root,
			"AutoRaid",
			if auto then "AUTO RAID ON" else "AUTO RAID OFF",
			x,
			0.817,
			w,
			0.156,
			if auto then P.AutoOn else P.AutoOff,
			toggle
		)
	end

	local function showLobby(data: View)
		for i, b in Defs.BOSSES do
			local unlocked = Rules.open(data.raids, b.id, 1)
			local tab = button(
				root,
				b.id,
				string.upper(b.name),
				0.009 + (i - 1) * 0.25,
				0.006,
				0.232,
				0.13,
				if boss == b then P.SpeedMax elseif unlocked then P.SpeedNormal else P.AutoOff,
				function()
					if pending then
						return
					end
					boss = b
					tier = 1
					lobby()
				end
			)
			if not unlocked then
				UI.image(tab.root, "Locked", Icons.Lock, -0.04, -0.11, 0.16, 0.49).ZIndex = 12
			end
		end
		local arena = UI.box(root, "Arena", 0.01, 0.173, 0.37, 0.606, C.Steel)
		artwork(arena, boss)
		UI.text(
			arena,
			"Origin",
			"LV " .. Config.LEVELS[boss.id][tier] .. "   •   " .. string.upper(boss.origin),
			0.025,
			0.824,
			0.95,
			0.125,
			C.White
		)
		button(root, "Info", "BOSS INFO + DROPS", 0.009, 0.817, 0.198, 0.156, P.SpeedNormal, function()
			if pending then
				return
			end
			page = "Info"
			selected = nil
			render()
		end)

		local target = Config.POWERS[boss.id][tier]
		local function step(delta: number)
			if pending then
				return
			end
			tier = (tier - 1 + delta) % #Config.DIFFICULTIES + 1
			lobby()
		end
		button(root, "Previous", "<", 0.406, 0.173, 0.071, 0.132, P.SpeedNormal, function()
			step(-1)
		end)
		button(root, "Next", ">", 0.913, 0.173, 0.071, 0.132, P.SpeedNormal, function()
			step(1)
		end)
		UI.text(root, "Difficulty", string.upper(Config.DIFFICULTIES[tier]), 0.481, 0.171, 0.428, 0.079, C.GoldLight)
		UI.text(root, "Target", "RECOMMENDED   " .. commas(target), 0.481, 0.255, 0.428, 0.053, C.SteelLight)
		rewards(root, Rules.pay(boss, tier), 0.404, 0.338, 0.58, 0.152)
		local chances = Rules.dropChances(boss, tier)
		local total = 0
		for _, chance in chances do
			total += chance
		end
		UI.text(root, "GearOdds", "GEAR   " .. percent(total), 0.404, 0.508, 0.26, 0.061, C.GoldLight, left)
		UI.text(
			root,
			"Wins",
			"RAIDS WON   " .. commas(data.raids.won),
			0.662,
			0.508,
			0.32,
			0.061,
			C.CyanLight,
			Enum.TextXAlignment.Right
		)
		for i = 1, Config.TEAM_SIZE do
			local id = team[i]
			local card = UI.box(root, "Slot" .. i, 0.405 + (i - 1) * 0.073, 0.601, 0.065, 0.123, C.Steel)
			if id then
				portrait(UI.image(card, "Portrait", "", 0, 0, 1, 1), data, id)
			else
				UI.text(card, "Empty", "+", 0, 0, 1, 1, C.GoldLight)
			end
			click(card, "Pick", 0, 0, 1, 1, function()
				if pending then
					return
				end
				if #team < Config.TEAM_SIZE then
					return
				end
				slot = i
				page = "Picker"
				render()
			end)
		end
		local powerLabel = UI.text(root, "Power", "", 0.698, 0.603, 0.29, 0.059, C.White)
		local gap = UI.text(root, "Gap", "", 0.698, 0.672, 0.29, 0.048)
		local function refresh(current: View)
			local power = HeroStats.teamPower(team, current.heroes, bonuses(current))
			powerLabel.Text = "YOUR TEAM   " .. commas(power)
			gap.Text = if power >= target then "POWER TARGET MET" else commas(target - power) .. " POWER SHORT"
			gap.TextColor3 = if power >= target then C.EmeraldLight else C.GoldLight
		end
		refresh(data)
		updatePower = refresh
		local open, reason = Rules.open(data.raids, boss.id, tier)
		local full = #data.gear + #data.raids.pending >= GearConfig.BAG
		local msg = if notice ~= ""
			then notice
			elseif not open then reason
			elseif #team < Config.TEAM_SIZE then "FOUR OWNED HEROES REQUIRED"
			elseif full then "BAG FULL  •  DROPS SELL  •  AUTO STOPS"
			else "TAP A HERO TO CHANGE YOUR TEAM"
		UI.text(
			root,
			"Hint",
			msg,
			0.401,
			0.747,
			0.588,
			0.05,
			if not open or full or notice ~= "" then C.GoldLight else C.SteelLight
		)
		button(
			root,
			"CreateParty",
			"CREATE PARTY",
			0.224,
			0.817,
			0.185,
			0.156,
			if open then P.AutoOn else P.AutoOff,
			function()
				if pending then
					return
				end
				if not open then
					notice = reason
					render()
					return
				end
				send("Create", boss.id, Config.DIFFICULTIES[tier])
			end
		)
		button(root, "FindParty", "FIND PARTY", 0.426, 0.817, 0.17, 0.156, P.SpeedNormal, function()
			if pending then
				return
			end
			parties = nil
			navigate("Browse")
			send("List")
		end)
		autoButton(0.614, 0.176)
		button(
			root,
			"PlaySolo",
			if not open then "LOCKED" elseif pending then "STARTING..." else "PLAY SOLO",
			0.807,
			0.817,
			0.18,
			0.156,
			if open and #team == Config.TEAM_SIZE then P.SpeedMax else P.AutoOff,
			fight
		)
	end

	local function partyPage(p: Panel.Party, data: View)
		if page == "Invite" and p.leader == me then
			modal.titleLabel.Text = "INVITE PLAYERS"
			Panel.inviteList(root, p, send, notice)
		elseif page == "Configure" and p.leader == me then
			modal.titleLabel.Text = "CHOOSE RAID"
			Panel.configure(root, p, data, send)
		elseif page == "PartyPicker" then
			modal.titleLabel.Text = "PLACE YOUR HERO"
			local used = { "", "", "", "" }
			local spot = Panel.spot(p, slot)
			for _, s in p.slots do
				if s.ownerId == me then
					used[s.slot] = s.heroId
				end
			end
			local ids, powers = roster(data)
			local available = {}
			for _, id in ids do
				if not table.find(used, id) then
					table.insert(available, id)
				end
			end
			picker(root, data, slot, used, available, powers, function(id)
				page = "Party"
				send("Place", slot, id)
			end, function()
				if spot then
					page = "Party"
					send("Remove", slot)
				else
					navigate("Party")
				end
			end, if spot then "REMOVE" else "CANCEL")
		elseif page == "Confirm" then
			modal.titleLabel.Text = "LEAVE RAID?"
			UI.text(root, "Warning", "YOU WILL LOSE THIS RAID'S REWARDS", 0.06, 0.166, 0.88, 0.13, C.GoldLight)
			UI.text(root, "Tip", "YOUR HEROES WILL KEEP FIGHTING ON AUTO", 0.07, 0.372, 0.86, 0.077, C.White)
			button(root, "Stay", "KEEP FIGHTING", 0.105, 0.651, 0.378, 0.186, P.AutoOn, hide)
			button(root, "Forfeit", "LEAVE RAID", 0.522, 0.651, 0.369, 0.186, P.PauseActive, function()
				send("Leave")
			end)
		else
			modal.titleLabel.Text = if p.phase == "Fighting" then "RAID IN PROGRESS" else "RAID PARTY"
			Panel.lobby(root, p, notice, send, navigate)
		end
	end

	local function showCountdown()
		local label = countdown
		if label and deadline > 0 then
			task.spawn(function()
				while label.Parent and deadline > 0 do
					local n = math.ceil(deadline - os.clock())
					label.Text = if n > 0 then "NEXT RAID IN " .. n .. "s" else "STARTING..."
					task.wait(0.1)
				end
			end)
		end
	end

	render = function()
		if not modal.shade.Visible then
			return
		end
		root:ClearAllChildren()
		updatePower = nil
		countdown = nil
		local data = view
		if result then
			modal.titleLabel.Text = if result.won then "RAID WON!" else "DEFEAT"
			summary(root, boss, result)
			button(root, "Leave", "LEAVE", 0.01, 0.817, 0.172, 0.156, P.AutoOff, leave)
			local p = party
			if p then
				if p.leader == me then
					button(root, "Lobby", "BACK TO LOBBY", 0.217, 0.817, 0.351, 0.156, P.SpeedNormal, function()
						send("Lobby")
					end)
					button(
						root,
						"PartyAuto",
						if deadline > 0 then "STOP REPEAT" elseif p.autoRaid then "AUTO RAID ON" else "AUTO RAID OFF",
						0.592,
						0.817,
						0.39,
						0.156,
						if deadline > 0 then P.PauseActive else P.AutoOff,
						function()
							callbacks.auto(not p.autoRaid)
						end
					)
				else
					UI.text(root, "Waiting", "WAITING FOR THE LEADER", 0.24, 0.835, 0.704, 0.105, C.CyanLight)
				end
			else
				button(root, "Change", "RAIDS", 0.204, 0.817, 0.176, 0.156, P.SpeedNormal, back)
				autoButton(0.404, 0.273)
				local repeating = deadline > 0
				button(
					root,
					"Again",
					if repeating then "STOP REPEAT" elseif result.won then "PLAY AGAIN" else "RETRY",
					0.695,
					0.817,
					0.29,
					0.156,
					if repeating then P.PauseActive else P.SpeedMax,
					if repeating
						then function()
							callbacks.auto(false)
						end
						else fight
				)
			end
			countdown = UI.text(root, "Notice", notice, 0.398, 0.708, 0.59, 0.074, C.GoldLight)
			showCountdown()
		elseif not data then
			UI.text(root, "Wait", "LOADING RAID DATA...", 0.1, 0.4, 0.8, 0.2, C.White)
		elseif party then
			partyPage(party, data)
		elseif page == "Browse" then
			modal.titleLabel.Text = "FIND PARTY"
			Panel.browser(root, parties, send, notice)
		elseif page == "Info" then
			modal.titleLabel.Text = "BOSS INFO + DROPS"
			info(root, boss, tier, selected, function(id)
				selected = id
				render()
			end)
		else
			if page == "Picker" then
				local ids, powers, best = roster(data)
				modal.titleLabel.Text = "RAID TEAM"
				picker(root, data, slot, team, ids, powers, function(id)
					local old = table.find(team, id)
					if old then
						team[old] = team[slot]
					end
					team[slot] = id
					lobby()
				end, function()
					team = best
					lobby()
				end)
			else
				modal.titleLabel.Text = "RAIDS"
				showLobby(data)
			end
		end
	end
	local function defaultTeam(data: View): { string }
		local saved = Rules.squad(data.heroes, data.raids.squad) or Rules.squad(data.heroes, Slots.members(data.team))
		if saved then
			return saved
		end
		local _, _, best = roster(data)
		return best
	end
	local function open()
		if party then
			UI.show(modal)
			navigate("Party")
			return
		end
		-- Use the latest main team until the player has started a raid.
		if view then
			team = defaultTeam(view)
		end
		UI.show(modal)
		lobby()
	end
	local function data(nextView: View)
		local previous = view
		view = nextView
		auto = nextView.raids.auto
		local valid = Rules.squad(nextView.heroes, team)
		if not valid then
			team = defaultTeam(nextView)
		end
		if not modal.shade.Visible or page ~= "Lobby" or result or pending then
			return
		end
		-- Infinite keeps paying waves behind the menu. Do not destroy a button under a player's finger.
		if
			previous
			and valid
			and updatePower
			and previous.raids.won == nextView.raids.won
			and previous.raids.auto == auto
			and #previous.gear == #nextView.gear
			and #previous.raids.pending == #nextView.raids.pending
		then
			local same = true
			for _, b in Defs.BOSSES do
				if previous.raids.highest[b.id] ~= nextView.raids.highest[b.id] then
					same = false
					break
				end
			end
			if same then
				updatePower(nextView)
				return
			end
		end
		render()
	end
	local function loaded(isRaid: boolean)
		if isRaid then
			dismiss()
		end
		if isRaid or result or pending then
			hide()
		end
	end
	local function event(kind: string, value: any)
		if kind == "RaidParty" then
			local before = party
			party = if value then value else nil
			local current = party
			local chosen = if current then Panel.spot(current, slot) else nil
			if current then
				dismiss()
				if current.phase == "Lobby" then
					if not before or before.phase ~= "Lobby" then
						callbacks.focus()
						hide()
						UI.show(modal)
						navigate("Party")
					elseif page == "PartyPicker" and (not chosen or chosen.ownerId == me) then
						-- Keep an open roster still while teammates change their slots.
						return
					else
						if page == "PartyPicker" then
							page = "Party"
						end
						render()
					end
				elseif current.phase == "Fighting" then
					if not before or before.phase ~= "Fighting" then
						callbacks.focus()
						hide()
					else
						render()
					end
				elseif result then
					render()
				end
			elseif before then
				hide()
				page = "Lobby"
			end
		elseif kind == "RaidParties" then
			parties = value
			if page == "Browse" then
				render()
			end
		elseif kind == "RaidInvite" and not party then
			dismiss()
			invitation = Panel.invite(layer, value, function()
				callbacks.focus()
				UI.show(modal)
				navigate("Browse")
				send("Join", value.id)
			end)
		elseif kind == "RaidInviteSent" and page == "Invite" then
			notice = "INVITED  " .. value
			render()
		elseif kind == "RaidPartyRefused" then
			pending = false
			notice = value
			if party and page ~= "Invite" then
				page = "Party"
			end
			render()
		elseif kind == "RaidResult" then
			if party then
				callbacks.focus()
			end
			result = value
			boss = Defs.byId[value.boss]
			tier = Rules.difficultyIndex(value.difficulty) or 1
			pending = false
			deadline = 0
			notice = ""
			UI.show(modal)
			render()
		elseif kind == "RaidAgain" and result then
			deadline = os.clock() + value
			render()
		elseif kind == "AutoRaid" then
			auto = value
			if not auto then
				deadline = 0
			end
			notice = ""
			render()
		elseif kind == "RaidRefused" or kind == "AutoRaidStopped" then
			pending = false
			deadline = 0
			notice = value
			render()
		end
	end
	local backButton = modal.backButton
	if backButton then
		backButton.root.Activated:Connect(back)
	end
	modal.closeButton.root.Activated:Connect(leave)
	modal.shade.Activated:Connect(leave)
	return { open = open, close = leave, data = data, loaded = loaded, event = event }
end
return Menu
