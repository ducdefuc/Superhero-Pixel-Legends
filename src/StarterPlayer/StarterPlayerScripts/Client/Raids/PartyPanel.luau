--!strict
-- Same-server raid browser, invitation and formation screens. All changes wait for the server view.
local Players = game:GetService("Players")
local Client = script.Parent.Parent
local F = game:GetService("ReplicatedStorage").Features
local Defs = require(F.Raids.RaidsDefinitions)
local Config = require(F.Raids.RaidsConfig)
local Rules = require(F.Raids.RaidsRules)
local Data = require(F.PlayerData.PlayerDataTypes)
local HeroArt = require(F.Sprites.HeroArt)
local Icons = require(F.UI.UiIcons)
local Sheets = require(F.Sprites.SpriteSheets)
local Heroes = require(F.Heroes.HeroStats)
local Slots = require(F.Heroes.TeamSlots)
local Pets = require(F.Pets.PetDefinitions)
local PetStats = require(F.Pets.PetStats)
local BattleTypes = require(F.Battle.BattleTypes)
local Kit = require(Client.UI.MenuKit)
local Theme = require(Client.UI.SuperheroTheme)
local UI = require(Client.WorldBoss.WorldUI)
local Sound = require(Client.Audio.SoundPlayer)
local C, P = Theme.COLORS, Theme.PALETTES
local left = Enum.TextXAlignment.Left
local scale = UDim2.fromScale
local me = Players.LocalPlayer.UserId
local Panel = {}
type Member = { userId: number, name: string, pet: BattleTypes.BattlePet?, ready: boolean, auto: boolean }
type Spot = { slot: number, ownerId: number, heroId: string, ascended: boolean?, level: number }
export type Party = {
	id: number,
	leader: number,
	boss: string,
	difficulty: string,
	phase: string,
	slots: { Spot },
	members: { Member },
	free: number,
	petOwner: number?,
	autoRaid: boolean,
	remaining: number?,
}
export type Send = (string, any?, any?) -> ()
local function click(parent: Instance, name: string, x: number, y: number, w: number, h: number, fn: () -> ())
	local tap = Kit.blankButton(name, C.White, scale(x, y), scale(w, h), parent)
	tap.BackgroundTransparency = 1
	tap.ZIndex = 10
	tap.Activated:Connect(function()
		Sound.play("ui_click")
		fn()
	end)
end

local function button(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	palette: Theme.ButtonPalette,
	fn: () -> ()
)
	local btn = UI.button(parent, name, value, x, y, w, h, palette)
	btn.root.Activated:Connect(function()
		Sound.play("ui_click")
		fn()
	end)
	return btn
end

Panel.button, Panel.click = button, click

local function member(p: Party, id: number): Member?
	for _, m in p.members do
		if m.userId == id then
			return m
		end
	end
	return nil
end

function Panel.spot(p: Party, index: number): Spot?
	for _, s in p.slots do
		if s.slot == index then
			return s
		end
	end
	return nil
end

local function bossIcon(parent: Instance, id: string, x: number, w: number)
	local sprite = Sheets.enemies[id]
	local pose = UI.image(parent, "Boss", sprite.images[1], x, 0.02, w, 0.96)
	local n = sprite.idle[1] - 1
	pose.ImageRectSize = sprite.cellSize
	pose.ImageRectOffset =
		Vector2.new(n % sprite.columns * sprite.cellSize.X, math.floor(n / sprite.columns) * sprite.cellSize.Y)
end

local function rowList(root: Frame, n: number)
	local list = UI.list(root, "List", 0.008, 0.185, 0.984, 0.8)
	local function resize()
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(list.AbsoluteSize.Y * n * 0.327) + 3)
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	return function(i: number)
		return UI.box(list, "Row" .. i, 0.008, 0.015 + (i - 1) * 0.327, 0.966, 0.295, C.SteelDeep)
	end
end

function Panel.browser(root: Frame, parties: { Party }?, send: Send, notice: string)
	UI.text(
		root,
		"Heading",
		if notice ~= "" then notice else "OPEN PARTIES   /   THIS SERVER",
		0.01,
		0.018,
		0.69,
		0.095,
		C.GoldLight,
		left
	)
	button(root, "Refresh", "REFRESH", 0.732, 0.005, 0.25, 0.13, P.SpeedNormal, function()
		send("List")
	end)
	if not parties or #parties == 0 then
		UI.image(root, "PartyArt", Icons.Heroes, 0.423, 0.233, 0.154, 0.273)
		UI.text(
			root,
			"Empty",
			if parties then "NO OPEN PARTIES" else "LOOKING FOR PARTIES...",
			0.09,
			0.554,
			0.82,
			0.1,
			C.White
		)
		if parties then
			UI.text(
				root,
				"Tip",
				"GO BACK TO CREATE ONE OR REFRESH TO CHECK AGAIN",
				0.05,
				0.70,
				0.9,
				0.065,
				C.SteelLight
			)
		end
		return
	end
	local row = rowList(root, #parties)
	for i, p in parties do
		local item = row(i)
		local names = {}
		for _, m in p.members do
			table.insert(names, m.name)
		end
		bossIcon(item, p.boss, 0, 0.123)
		UI.text(
			item,
			"BossName",
			string.upper(Defs.byId[p.boss].name .. "  /  " .. p.difficulty),
			0.14,
			0.095,
			0.46,
			0.344,
			C.GoldLight,
			left
		)
		UI.text(item, "Members", table.concat(names, "  +  "), 0.14, 0.56, 0.58, 0.285, C.White, left)
		UI.text(item, "Free", p.free .. " FREE", 0.61, 0.14, 0.133, 0.28, C.CyanLight)
		button(item, "Join", "JOIN", 0.762, 0.172, 0.214, 0.652, P.AutoOn, function()
			send("Join", p.id)
		end)
	end
end

function Panel.inviteList(root: Frame, p: Party, send: Send, notice: string)
	local others = {}
	for _, player in Players:GetPlayers() do
		if not member(p, player.UserId) then
			table.insert(others, player)
		end
	end
	UI.text(
		root,
		"Heading",
		if notice ~= "" then notice else "INVITE A PLAYER IN THIS SERVER",
		0.012,
		0.025,
		0.97,
		0.095,
		C.GoldLight,
		left
	)
	if #others == 0 then
		UI.text(root, "Empty", "NO OTHER PLAYERS TO INVITE", 0.12, 0.402, 0.76, 0.113, C.SteelLight)
	end
	local row = rowList(root, #others)
	for i, player in others do
		local item = row(i)
		UI.text(item, "DisplayName", player.DisplayName, 0.04, 0.095, 0.58, 0.37, C.White, left)
		UI.text(item, "Username", "@" .. player.Name, 0.04, 0.55, 0.58, 0.26, C.SteelLight, left)
		button(item, "Invite", "INVITE", 0.68, 0.145, 0.29, 0.69, P.AutoOn, function()
			send("Invite", player.UserId)
		end)
	end
end

function Panel.invite(layer: Frame, p: Party, join: () -> ()): Frame
	local panel = UI.box(layer, "RaidInvitation", 0.184, 0.093, 0.632, 0.16, C.GoldLight, C.Inset)
	panel.ZIndex = 90
	panel.Active = true
	bossIcon(panel, p.boss, 0.015, 0.13)
	UI.text(panel, "Leader", p.members[1].name .. " invited you", 0.155, 0.115, 0.48, 0.344, C.White, left)
	UI.text(
		panel,
		"BossName",
		string.upper(Defs.byId[p.boss].name .. "  /  " .. p.difficulty),
		0.155,
		0.546,
		0.48,
		0.27,
		C.GoldLight,
		left
	)
	button(panel, "Accept", "JOIN", 0.655, 0.14, 0.188, 0.684, P.AutoOn, function()
		panel:Destroy()
		join()
	end)
	button(panel, "Dismiss", "X", 0.866, 0.14, 0.106, 0.684, P.PauseActive, function()
		panel:Destroy()
	end)
	task.delay(18, function()
		if panel.Parent then
			panel:Destroy()
		end
	end)
	return panel
end

function Panel.configure(root: Frame, p: Party, data: Data.PlayerView, send: Send)
	for i, boss in Defs.BOSSES do
		local row = UI.box(root, boss.id, 0.012, 0.014 + (i - 1) * 0.25, 0.975, 0.217, C.SteelDeep)
		bossIcon(row, boss.id, 0.002, 0.112)
		UI.text(row, "BossName", string.upper(boss.name), 0.123, 0.30, 0.243, 0.36, C.White, left)
		for j, diff in Config.DIFFICULTIES do
			local open = Rules.open(data.raids, boss.id, j)
			local selected = p.boss == boss.id and p.difficulty == diff
			local btn = button(
				row,
				diff,
				if open then string.upper(diff) else "LOCKED",
				0.38 + (j - 1) * 0.205,
				0.18,
				0.188,
				0.64,
				if not open then P.AutoOff elseif selected then P.SpeedMax else P.SpeedNormal,
				function()
					if open then
						send("Configure", boss.id, diff)
					end
				end
			)
			btn.root.Interactable = open
		end
	end
end

function Panel.lobby(root: Frame, p: Party, notice: string, send: Send, navigate: (string, number?) -> ())
	local leader = p.leader == me
	local fighting = p.phase == "Fighting"
	local boss = Defs.byId[p.boss]
	local header = UI.box(root, "Raid", 0.01, 0.009, 0.61, 0.151, C.SteelDeep)
	bossIcon(header, p.boss, 0.005, 0.124)
	UI.text(
		header,
		"BossName",
		string.upper(boss.name .. "   /   " .. p.difficulty),
		0.145,
		0.079,
		0.832,
		0.435,
		C.GoldLight,
		left
	)
	local tier = Rules.difficultyIndex(p.difficulty) or 1
	UI.text(
		header,
		"Power",
		"RECOMMENDED   " .. Kit.withCommas(Config.POWERS[boss.id][tier]),
		0.145,
		0.58,
		0.83,
		0.3,
		C.SteelLight,
		left
	)
	if leader and not fighting then
		button(root, "Configure", "CHANGE", 0.641, 0.018, 0.157, 0.132, P.SpeedNormal, function()
			navigate("Configure")
		end)
		local invite = button(
			root,
			"Invite",
			"INVITE",
			0.817,
			0.018,
			0.169,
			0.132,
			if p.free > 0 and #p.members < Config.PARTY_SIZE then P.AutoOn else P.AutoOff,
			function()
				navigate("Invite")
			end
		)
		invite.root.Interactable = p.free > 0 and #p.members < Config.PARTY_SIZE
	else
		UI.text(root, "Leader", "LEADER   /   " .. p.members[1].name, 0.646, 0.042, 0.335, 0.078, C.CyanLight)
	end
	local ready = #p.members >= 2 and p.free == 0
	local mine = false
	local offered = false
	local represented = {}
	for _, s in p.slots do
		represented[s.ownerId] = true
	end
	local free = p.free
	for i, m in p.members do
		if not represented[m.userId] then
			free -= 1
		end
		if not m.ready then
			ready = false
		end
		if m.userId == me then
			mine = m.ready
		end
		local picked = p.petOwner == m.userId
		local row = UI.box(
			root,
			"Member" .. i,
			0.011,
			0.197 + (i - 1) * 0.135,
			0.478,
			0.116,
			if picked then C.GoldLight else C.SteelDeep,
			if picked then C.CyanDeep else C.Inset
		)
		UI.text(row, "Name", m.name, 0.027, 0.073, 0.53, 0.41, if m.userId == me then C.CyanLight else C.White, left)
		local status = if fighting then (if m.auto then "AUTO" else "MANUAL") elseif m.ready then "READY" else "WAITING"
		if i == 1 then
			status = "LEAD  /  " .. status
		end
		UI.text(row, "Status", status, 0.025, 0.558, 0.53, 0.32, if m.ready then C.EmeraldLight else C.SteelLight, left)
		local pet = m.pet
		if pet then
			offered = true
			local sprite = Sheets.pets[pet.petId]
			if sprite then
				UI.image(row, "Pet", sprite.portrait.image, 0.57, 0.047, 0.124, 0.906)
			end
			UI.text(row, "PetName", string.upper(Pets[pet.petId].name), 0.696, 0.094, 0.288, 0.352, C.GoldLight)
			UI.text(
				row,
				"Grade",
				PetStats.grade(pet.quality) .. "  +" .. (pet.stars or 0) .. (if picked then "  PICKED" else ""),
				0.685,
				0.55,
				0.309,
				0.327,
				C.White
			)
			if leader and not fighting then
				click(row, "ChoosePet", 0, 0, 1, 1, function()
					send("Pet", m.userId)
				end)
			end
		else
			UI.text(row, "NoPet", "NO PET", 0.683, 0.29, 0.30, 0.4, C.SteelLight)
		end
	end
	if #p.members == 1 then
		UI.text(root, "Wait", "WAITING FOR A TEAMMATE", 0.02, 0.428, 0.454, 0.077, C.SteelLight)
	end
	local canAdd = not represented[me] or free > (if #p.members == 1 then 1 else 0)
	for i = 1, Config.TEAM_SIZE do
		local slot = Panel.spot(p, i)
		local own = slot and slot.ownerId == me
		local tile = UI.box(
			root,
			"Slot" .. i,
			0.511 + ((i - 1) % 2) * 0.247,
			0.197 + math.floor((i - 1) / 2) * 0.27,
			0.23,
			0.251,
			if own then C.CyanLight else C.SteelDeep
		)
		UI.text(
			tile,
			"Position",
			Slots.NAMES[i] .. (if slot then "   LV " .. slot.level else ""),
			0.046,
			0.043,
			0.903,
			0.202,
			C.SteelLight,
			left
		)
		if slot then
			local owner = member(p, slot.ownerId)
			local art = HeroArt.of(slot.heroId, slot.ascended)
			local icon = UI.image(tile, "Portrait", if art then art.icon.image else "", 0.032, 0.255, 0.335, 0.67)
			if icon.Image == "" then
				Kit.showArt(icon, slot.heroId, true, false)
			end
			UI.text(
				tile,
				"HeroName",
				string.upper(Heroes.displayName(slot.heroId, slot.ascended)),
				0.405,
				0.288,
				0.565,
				0.24,
				C.GoldLight,
				left
			)
			UI.text(
				tile,
				"Owner",
				if owner then owner.name else "AUTO",
				0.405,
				0.614,
				0.565,
				0.227,
				if own then C.CyanLight else C.White,
				left
			)
		else
			UI.text(
				tile,
				"Empty",
				if fighting then "AUTO" elseif canAdd then "+  ADD" else "RESERVED",
				0.065,
				0.36,
				0.87,
				0.394,
				if canAdd then C.CyanLight else C.SteelLight
			)
		end
		if not fighting and (own or (not slot and canAdd)) then
			click(tile, "Pick", 0, 0, 1, 1, function()
				navigate("PartyPicker", i)
			end)
		end
	end
	local petNeeded = offered and not p.petOwner
	local hint = if notice ~= ""
		then notice
		elseif fighting then "LEAVING FORFEITS YOUR REWARD"
		elseif petNeeded then (if leader
			then "TAP A MEMBER'S PET TO SELECT IT"
			else "WAITING FOR THE LEADER TO PICK A PET")
		elseif #p.members < 2 then "INVITE A PLAYER OR WAIT FOR SOMEONE TO JOIN"
		elseif p.free > 0 then "TAP AN OPEN SLOT TO ADD A HERO  /  ONE PER PLAYER MINIMUM"
		elseif not mine then "CHECK YOUR TEAM AND TAP READY"
		elseif not ready then "WAITING FOR EVERYONE TO READY UP"
		elseif leader then "EVERYONE IS READY"
		else "WAITING FOR THE LEADER TO START"
	UI.text(root, "Hint", hint, 0.012, 0.737, 0.975, 0.055, C.GoldLight)
	button(root, "LeaveParty", "LEAVE", 0.012, 0.823, 0.172, 0.147, P.PauseActive, function()
		if fighting then
			navigate("Confirm")
		else
			send("Leave")
		end
	end)
	if leader then
		button(
			root,
			"PartyAuto",
			if p.autoRaid then "AUTO RAID ON" else "AUTO RAID OFF",
			0.206,
			0.823,
			0.257,
			0.147,
			if p.autoRaid then P.AutoOn else P.AutoOff,
			function()
				navigate("Auto")
			end
		)
	else
		UI.text(
			root,
			"Repeat",
			if p.autoRaid then "AUTO RAID ON" else "AUTO RAID OFF",
			0.203,
			0.853,
			0.265,
			0.075,
			C.SteelLight
		)
	end
	if fighting then
		button(root, "Continue", "BACK TO FIGHT", 0.52, 0.823, 0.464, 0.147, P.SpeedMax, function()
			navigate("Resume")
		end)
	else
		local tick = button(
			root,
			"Ready",
			if mine then "UNREADY" else "READY",
			0.491,
			0.823,
			if leader then 0.218 else 0.49,
			0.147,
			if mine or not represented[me] then P.AutoOff else P.AutoOn,
			function()
				send("Ready", not mine)
			end
		)
		tick.root.Interactable = represented[me] == true
		if leader then
			local start = button(
				root,
				"Start",
				"START",
				0.731,
				0.823,
				0.253,
				0.147,
				if ready and not petNeeded then P.SpeedMax else P.AutoOff,
				function()
					send("Start")
				end
			)
			start.root.Interactable = ready and not petNeeded
		end
	end
end

return Panel
