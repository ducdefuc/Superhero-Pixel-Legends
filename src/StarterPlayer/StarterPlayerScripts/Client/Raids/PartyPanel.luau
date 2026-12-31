--!strict
-- Same-server raid browser, invitation, configure and co-op party lobby screens.
-- All state changes wait for the server view; visual polish matches the redesigned Raids War Room.

local Players = game:GetService("Players")
local Client = script.Parent.Parent
local F = game:GetService("ReplicatedStorage").Features

local Defs = require(F.Raids.RaidsDefinitions)
local Config = require(F.Raids.RaidsConfig)
local Rules = require(F.Raids.RaidsRules)
local Data = require(F.PlayerData.PlayerDataTypes)
local HeroDefs = require(F.Heroes.HeroDefinitions)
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
local Chrome = require(script.Parent.RaidChrome)
local Sound = require(Client.Audio.SoundPlayer)

local C, P = Theme.COLORS, Theme.PALETTES
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right
local scale = UDim2.fromScale
local me = Players.LocalPlayer.UserId

local Panel = {}

type Member = { userId: number, name: string, pet: BattleTypes.BattlePet?, ready: boolean, auto: boolean }
type Spot = { slot: number, ownerId: number, heroId: string, ascended: boolean?, skin: string?, level: number }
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
	rematch: boolean?,
	remaining: number?,
}
export type Send = (string, any?, any?) -> ()

local BOSS_ACCENTS: { [string]: Color3 } = {
	RaidDeceptiveGod = Color3.fromRGB(64, 226, 134),
	RaidMadRobot = Color3.fromRGB(246, 72, 92),
	RaidGauntletTitan = Color3.fromRGB(198, 92, 255),
	RaidDrDemise = Color3.fromRGB(54, 236, 126),
	EmperorGodBoss = Color3.fromRGB(255, 196, 64),
}

local FIGHT_PALETTE = Theme.BUTTONS.Red

local function bossAccent(bossId: string): Color3
	return BOSS_ACCENTS[bossId] or C.Gold
end

local function shortPower(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%dK", math.round(n / 1e3))
	end
	return tostring(math.floor(n))
end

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

-- Crisp borderless boss portrait icon (using dedicated square icon when available)
local function bossIcon(parent: Instance, id: string, x: number, w: number)
	local sprite = Sheets.enemies[id]
	if sprite and sprite.icon and sprite.icon.image ~= "" then
		local ic = Theme.icon("Boss", sprite.icon.image, scale(x, 0.5), scale(w, 0.88), parent, true)
		ic.AnchorPoint = Vector2.new(0, 0.5)
		ic.ZIndex = 8
		return
	end
	if sprite then
		local pose = UI.image(parent, "Boss", sprite.images[1], x, 0.04, w, 0.92)
		local n = sprite.idle[1] - 1
		pose.ImageRectSize = sprite.cellSize
		pose.ImageRectOffset =
			Vector2.new(n % sprite.columns * sprite.cellSize.X, math.floor(n / sprite.columns) * sprite.cellSize.Y)
		pose.ZIndex = 8
	end
end

-- A list of `n` rows, a bit over three of them in sight. A row's place and height are measured in the list's own height,
-- but Roblox takes them as shares of the whole canvas, which grows with the rows.
local ROW, ROW_STEP, ROWS_AIR = 0.285, 0.315, 0.015
local function rowList(root: Frame, n: number): ((i: number, border: Color3?) -> ImageLabel, ScrollingFrame)
	local box = Chrome.plate(root, "ListBox", 0.008, 0.165, 0.984, 0.820, 5)
	local list = UI.list(box, "List", 0.006, 0.01, 0.988, 0.98)
	list.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	list.ScrollBarImageColor3 = C.Gold
	local whole = math.max(1, ROWS_AIR + n * ROW_STEP)
	list.CanvasSize = scale(0, whole)
	return function(i: number, border: Color3?)
		local y = ROWS_AIR + (i - 1) * ROW_STEP
		return (Chrome.tray(list, "Row" .. i, 0.006, y / whole, 0.978, ROW / whole, 6, border or C.Steel))
	end,
		list
end

function Panel.browser(root: Frame, parties: { Party }?, send: Send, notice: string)
	local top = Chrome.plate(root, "BrowserHead", 0.008, 0.012, 0.984, 0.132, 5, {
		sliceScale = 0.64,
		insetX = 8,
		insetY = 6,
	})
	Theme.text(
		"Heading",
		if notice ~= "" then notice else "OPEN PARTIES  •  THIS SERVER",
		C.GoldLight,
		scale(0.016, 0.14),
		scale(0.71, 0.72),
		top,
		{ align = left, strokeThickness = 1.6, zIndex = 8 }
	)
	button(top, "Refresh", "REFRESH", 0.755, 0.10, 0.236, 0.80, P.SpeedNormal, function()
		send("List")
	end)

	if not parties or #parties == 0 then
		local emptyBox = Chrome.plate(root, "EmptyBox", 0.008, 0.165, 0.984, 0.820, 5)
		local ic = Theme.icon("PartyArt", Icons.Heroes, scale(0.5, 0.35), scale(0.18, 0.32), emptyBox, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.ZIndex = 7
		Theme.text(
			"Empty",
			if parties then "NO OPEN PARTIES" else "SEARCHING SERVER...",
			C.White,
			scale(0.10, 0.54),
			scale(0.80, 0.12),
			emptyBox,
			{ strokeThickness = 1.8, zIndex = 7 }
		)
		if parties then
			Theme.text(
				"Tip",
				"CREATE A PARTY FROM ANY RAID OR REFRESH TO CHECK AGAIN",
				C.Muted,
				scale(0.08, 0.68),
				scale(0.84, 0.08),
				emptyBox,
				{ strokeThickness = 1.2, zIndex = 7 }
			)
		end
		return
	end

	local row = rowList(root, #parties)
	for i, p in parties do
		local boss = Defs.byId[p.boss]
		local accent = bossAccent(p.boss)
		local item = row(i, accent)
		local names = {}
		for _, m in p.members do
			table.insert(names, m.name)
		end
		bossIcon(item, p.boss, 0.015, 0.11)
		Theme.text(
			"BossName",
			`{string.upper(boss.name)}  •  {string.upper(p.difficulty)}`,
			C.GoldLight,
			scale(0.135, 0.10),
			scale(0.46, 0.40),
			item,
			{ align = left, strokeThickness = 1.6, zIndex = 8 }
		)
		Theme.text("Members", table.concat(names, "  +  "), C.OffWhite, scale(0.135, 0.54), scale(0.58, 0.32), item, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 8,
		})
		local freePill = Chrome.plaque(item, "FreePill", 0.605, 0.16, 0.148, 0.68, 8, C.Cyan)
		Theme.text("Free", `{p.free} OPEN`, C.CyanLight, scale(0.14, 0.10), scale(0.80, 0.80), freePill, {
			strokeThickness = 1.3,
			zIndex = 9,
		})
		button(item, "Join", "JOIN", 0.770, 0.14, 0.212, 0.72, P.AutoOn, function()
			send("Join", p.id)
		end)
	end
end

-- How far down the list was: an INVITE draws it again, with a `notice`.
local inviteScroll = Vector2.zero

function Panel.inviteList(root: Frame, p: Party, send: Send, notice: string)
	local others = {}
	for _, player in Players:GetPlayers() do
		if not member(p, player.UserId) then
			table.insert(others, player)
		end
	end
	local top = Chrome.plate(root, "InviteHead", 0.008, 0.012, 0.984, 0.132, 5, {
		sliceScale = 0.64,
		insetX = 8,
		insetY = 6,
	})
	Theme.text(
		"Heading",
		if notice ~= "" then notice else "INVITE PLAYERS IN THIS SERVER",
		C.GoldLight,
		scale(0.016, 0.14),
		scale(0.96, 0.72),
		top,
		{ align = left, strokeThickness = 1.6, zIndex = 8 }
	)
	if #others == 0 then
		local emptyBox = Chrome.plate(root, "EmptyBox", 0.008, 0.165, 0.984, 0.820, 5)
		Theme.text(
			"Empty",
			"NO OTHER PLAYERS IN THIS SERVER",
			C.Muted,
			scale(0.10, 0.42),
			scale(0.80, 0.14),
			emptyBox,
			{
				strokeThickness = 1.5,
				zIndex = 7,
			}
		)
		return
	end
	local row, list = rowList(root, #others)
	if notice ~= "" then
		list.CanvasPosition = inviteScroll
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		inviteScroll = list.CanvasPosition
	end)
	for i, player in others do
		local item = row(i, C.SteelDeep)
		Theme.text("DisplayName", player.DisplayName, C.White, scale(0.03, 0.10), scale(0.60, 0.42), item, {
			align = left,
			strokeThickness = 1.6,
			zIndex = 8,
		})
		Theme.text("Username", "@" .. player.Name, C.Muted, scale(0.03, 0.56), scale(0.60, 0.30), item, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 8,
		})
		button(item, "Invite", "INVITE", 0.70, 0.14, 0.275, 0.72, P.AutoOn, function()
			send("Invite", player.UserId)
		end)
	end
end

function Panel.invite(layer: Frame, p: Party, join: () -> ()): Frame
	local inv = Chrome.armorFrame({
		parent = layer,
		name = "RaidInvitation",
		position = scale(0.22, 0.06),
		size = scale(0.56, 0.135),
		sliceId = Chrome.bossFrameId(p.boss),
		sliceScale = 0.68,
		insetPixels = 7,
		zIndex = 90,
		overlayZ = 95,
	})
	local rootFrame = inv.root :: Frame
	local panel = inv.stage
	panel.BackgroundColor3 = C.NavyBottom
	Theme.gradient(panel, C.PlateTop, C.NavyBottom, 0)
	panel.Active = true
	bossIcon(panel, p.boss, 0.02, 0.12)
	Theme.text(
		"Leader",
		`{string.upper(p.members[1].name)} INVITED YOU`,
		C.White,
		scale(0.155, 0.10),
		scale(0.49, 0.40),
		panel,
		{ align = left, strokeThickness = 1.6, zIndex = 92 }
	)
	Theme.text(
		"BossName",
		`{string.upper(Defs.byId[p.boss].name)}  •  {string.upper(p.difficulty)}`,
		C.GoldLight,
		scale(0.155, 0.54),
		scale(0.49, 0.34),
		panel,
		{ align = left, strokeThickness = 1.5, zIndex = 92 }
	)
	local acceptBtn = button(panel, "Accept", "JOIN", 0.665, 0.15, 0.195, 0.70, P.AutoOn, function()
		rootFrame:Destroy()
		join()
	end)
	acceptBtn.root.ZIndex = 93
	local dismissBtn = button(panel, "Dismiss", "X", 0.878, 0.15, 0.100, 0.70, FIGHT_PALETTE, function()
		rootFrame:Destroy()
	end)
	dismissBtn.root.ZIndex = 93
	task.delay(18, function()
		if rootFrame.Parent then
			rootFrame:Destroy()
		end
	end)
	return rootFrame
end

function Panel.configure(root: Frame, p: Party, data: Data.PlayerView, send: Send)
	-- The four raids, under the event's boss while he can be fought (or the party is on him already).
	local bosses = table.clone(Defs.BOSSES)
	local chosen = Defs.byId[p.boss]
	local guest = Rules.eventBoss() or (if chosen and chosen.event then chosen else nil)
	if guest then
		table.insert(bosses, 1, guest)
	end
	local pitch = 0.984 / #bosses
	for i, boss in bosses do
		local accent = bossAccent(boss.id)
		local frame = Chrome.armorFrame({
			parent = root,
			name = boss.id,
			position = scale(0.010, 0.016 + (i - 1) * pitch),
			size = scale(0.980, pitch - 0.026),
			sliceId = Chrome.bossFrameId(boss.id),
			sliceScale = 0.68,
			insetPixels = 7,
			zIndex = 5,
			overlayZ = 14,
		})
		local row = frame.stage
		row.BackgroundColor3 = C.Inset
		Theme.gradient(row, accent:Lerp(C.Track, 0.84), C.Inset, 0)
		bossIcon(row, boss.id, 0.014, 0.105)
		Theme.text("BossName", string.upper(boss.name), C.White, scale(0.130, 0.16), scale(0.24, 0.40), row, {
			align = left,
			strokeThickness = 1.8,
			zIndex = 8,
		})
		Theme.text("Sub", boss.title, C.Muted, scale(0.130, 0.58), scale(0.24, 0.26), row, {
			align = left,
			strokeThickness = 1.2,
			zIndex = 8,
		})
		-- An event boss's SUPER LUCK isn't here: it's solo only.
		for j, diff in Config.DIFFICULTIES do
			local open = Rules.open(data.raids, boss.id, j)
			local selected = p.boss == boss.id and p.difficulty == diff
			local btn = button(
				row,
				diff,
				string.upper(diff),
				0.39 + (j - 1) * 0.200,
				0.18,
				0.186,
				0.64,
				Theme.difficultyButton(j, selected, open),
				function()
					if open then
						send("Configure", boss.id, diff)
					end
				end
			)
			btn.root.Interactable = open
			if not open then
				local lock = Theme.icon("Lock", Icons.Lock, scale(0.06, 0.46), scale(0.16, 0.50), btn.root, true)
				lock.AnchorPoint = Vector2.new(0, 0.5)
				lock.ZIndex = 12
				btn.label.Position = scale(0.24, 0.12)
				btn.label.Size = scale(0.70, 0.64)
			end
		end
	end
end

function Panel.lobby(root: Frame, p: Party, notice: string, send: Send, navigate: (string, number?) -> ())
	local leader = p.leader == me
	local fighting = p.phase == "Fighting"
	local boss = Defs.byId[p.boss]
	local tier = Rules.difficultyIndex(p.difficulty) or 1

	-- Top Boss Banner Header (in hand-pixelled Boss Armor Frame)
	local headerFrame = Chrome.armorFrame({
		parent = root,
		name = "Raid",
		position = scale(0.010, 0.012),
		size = scale(0.620, 0.155),
		sliceId = Chrome.bossFrameId(p.boss),
		sliceScale = 0.68,
		insetPixels = 7,
		zIndex = 5,
		overlayZ = 12,
	})
	local header = headerFrame.stage
	local mapBg = UI.image(header, "Map", Sheets.backgrounds[boss.background].image, 0, 0, 1, 1)
	mapBg.ScaleType = Enum.ScaleType.Crop
	mapBg.ImageTransparency = 0.58
	mapBg.ZIndex = 6

	bossIcon(header, p.boss, 0.018, 0.125)
	Theme.text(
		"BossName",
		`{string.upper(boss.name)}  •  {string.upper(p.difficulty)}`,
		C.GoldLight,
		scale(0.155, 0.10),
		scale(0.82, 0.44),
		header,
		{ align = left, strokeThickness = 2.0, zIndex = 8 }
	)
	local pwrIc = Theme.icon("PwrIc", Icons.Power, scale(0.155, 0.72), scale(0.055, 0.34), header, true)
	pwrIc.AnchorPoint = Vector2.new(0, 0.5)
	pwrIc.ZIndex = 8
	Theme.text(
		"Power",
		`{shortPower(Config.POWERS[boss.id][tier])}+ RECOMMENDED`,
		C.CyanLight,
		scale(0.215, 0.56),
		scale(0.75, 0.32),
		header,
		{ align = left, strokeThickness = 1.4, zIndex = 8 }
	)

	if leader and not fighting then
		button(root, "Configure", "CHANGE", 0.645, 0.020, 0.162, 0.138, P.SpeedNormal, function()
			navigate("Configure")
		end)
		local invite = button(
			root,
			"Invite",
			"INVITE",
			0.820,
			0.020,
			0.170,
			0.138,
			if p.free > 0 and #p.members < Config.PARTY_SIZE then P.AutoOn else P.AutoOff,
			function()
				navigate("Invite")
			end
		)
		invite.root.Interactable = p.free > 0 and #p.members < Config.PARTY_SIZE
	else
		local leadBox = Chrome.plate(root, "LeaderBox", 0.645, 0.012, 0.345, 0.155, 5, {
			sliceScale = 0.62,
			insetX = 8,
			insetY = 6,
		})
		Theme.text("Lbl", "PARTY LEADER", C.Muted, scale(0.06, 0.12), scale(0.88, 0.30), leadBox, {
			strokeThickness = 1.2,
			zIndex = 8,
		})
		Theme.text("Leader", p.members[1].name, C.CyanLight, scale(0.06, 0.46), scale(0.88, 0.44), leadBox, {
			strokeThickness = 1.6,
			zIndex = 8,
		})
	end

	-- Left Column: 4-Player Party Roster + Selectable Pets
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
		local row = Chrome.tray(
			root,
			"Member" .. i,
			0.010,
			0.190 + (i - 1) * 0.136,
			0.478,
			0.120,
			6,
			if picked then C.Gold elseif m.ready then C.Emerald else C.Steel
		)
		Theme.text(
			"Name",
			m.name,
			if m.userId == me then C.CyanLight else C.White,
			scale(0.04, 0.08),
			scale(0.51, 0.44),
			row,
			{ align = left, strokeThickness = 1.5, zIndex = 8 }
		)
		local status = if fighting then (if m.auto then "AUTO" else "MANUAL") elseif m.ready then "READY" else "WAITING"
		if i == 1 then
			status = "LEAD  •  " .. status
		end
		Theme.text(
			"Status",
			status,
			if m.ready then C.EmeraldLight else C.Muted,
			scale(0.04, 0.56),
			scale(0.51, 0.32),
			row,
			{ align = left, strokeThickness = 1.2, zIndex = 8 }
		)
		local pet = m.pet
		if pet then
			offered = true
			local sprite = Sheets.pets[pet.petId]
			if sprite then
				local pImg = Theme.icon("Pet", sprite.portrait.image, scale(0.57, 0.5), scale(0.13, 0.86), row, true)
				pImg.AnchorPoint = Vector2.new(0, 0.5)
				pImg.ZIndex = 8
			end
			Theme.text(
				"PetName",
				string.upper(Pets[pet.petId].name),
				C.GoldLight,
				scale(0.71, 0.10),
				scale(0.27, 0.36),
				row,
				{ align = left, strokeThickness = 1.3, zIndex = 8 }
			)
			Theme.text(
				"Grade",
				`{PetStats.grade(pet.quality)} +{pet.stars or 0}{if picked then " ★" else ""}`,
				if picked then C.EmeraldLight else C.OffWhite,
				scale(0.71, 0.54),
				scale(0.27, 0.34),
				row,
				{ align = left, strokeThickness = 1.2, zIndex = 8 }
			)
			if leader and not fighting then
				click(row, "ChoosePet", 0, 0, 1, 1, function()
					send("Pet", m.userId)
				end)
			end
		else
			Theme.text("NoPet", "NO PET", C.Muted, scale(0.68, 0.28), scale(0.29, 0.44), row, {
				align = right,
				strokeThickness = 1.2,
				zIndex = 8,
			})
		end
	end
	if #p.members == 1 then
		local waitBox = Chrome.tray(root, "WaitSlot", 0.010, 0.326, 0.478, 0.120, 6)
		Theme.text("Wait", "WAITING FOR A TEAMMATE...", C.Muted, scale(0.05, 0.24), scale(0.90, 0.52), waitBox, {
			strokeThickness = 1.3,
			zIndex = 8,
		})
	end

	-- Right Column: 2×2 Formation Grid (FL | FR | BL | BR) with Chunky Rarity-Framed Portraits
	local canAdd = not represented[me] or free > (if #p.members == 1 then 1 else 0)
	for i = 1, Config.TEAM_SIZE do
		local slot = Panel.spot(p, i)
		local own = slot and slot.ownerId == me
		local hDef = if slot then HeroDefs[slot.heroId] else nil
		local rColor = if hDef then (C.Rarity[hDef.rarity] or C.Steel) else C.SteelDeep
		local card = Chrome.rarityTile(
			root,
			"Slot" .. i,
			0.506 + ((i - 1) % 2) * 0.248,
			0.190 + math.floor((i - 1) / 2) * 0.274,
			0.236,
			0.256,
			6,
			if hDef then hDef.rarity else nil,
			own == true
		)
		local tile = card.plate

		-- Chunky 9-Slice Gold FL / FR / BL / BR Badge
		local posPill = Chrome.slicePill(tile, "PosPill", 0.04, 0.05, 0.24, 0.22, 10, Icons.Slices.Buttons.Gold)
		Theme.text("Code", Slots.SHORT[i], C.White, scale(0.05, 0.04), scale(0.90, 0.72), posPill, {
			strokeThickness = 1.5,
			zIndex = 11,
		})

		if slot then
			Theme.text("Level", `LV {slot.level}`, C.OffWhite, scale(0.28, 0.06), scale(0.68, 0.18), tile, {
				align = right,
				strokeThickness = 1.2,
				zIndex = 8,
			})
			local art = HeroArt.of(slot.heroId, slot.ascended, slot.skin)
			local icon = UI.image(tile, "Portrait", if art then art.icon.image else "", 0.04, 0.28, 0.36, 0.66)
			if icon.Image == "" then
				Kit.showArt(icon, slot.heroId, true, false)
			end
			icon.ZIndex = 8
			Theme.text(
				"HeroName",
				string.upper(Heroes.displayName(slot.heroId, slot.ascended)),
				rColor:Lerp(C.White, 0.25),
				scale(0.42, 0.30),
				scale(0.54, 0.28),
				tile,
				{ align = left, strokeThickness = 1.5, zIndex = 8 }
			)
			local owner = member(p, slot.ownerId)
			Theme.text(
				"Owner",
				if owner then owner.name else "AUTO",
				if own then C.CyanLight else C.OffWhite,
				scale(0.42, 0.62),
				scale(0.54, 0.24),
				tile,
				{ align = left, strokeThickness = 1.2, zIndex = 8 }
			)
		else
			Theme.text(
				"Empty",
				if fighting then "AUTO" elseif canAdd then "+  ADD HERO" else "RESERVED",
				if canAdd then C.CyanLight else C.Muted,
				scale(0.06, 0.38),
				scale(0.88, 0.34),
				tile,
				{ strokeThickness = 1.5, zIndex = 8 }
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
		elseif p.free > 0 then "TAP AN OPEN SLOT TO ADD A HERO"
		elseif p.rematch and not mine then "REMATCH REQUESTED • READY UP OR LEAVE"
		elseif not mine then "CHECK YOUR TEAM AND TAP READY"
		elseif not ready then "WAITING FOR EVERYONE TO READY UP"
		elseif leader then "EVERYONE IS READY!"
		else "WAITING FOR THE LEADER TO START"
	Theme.text("Hint", hint, C.GoldLight, scale(0.010, 0.742), scale(0.980, 0.056), root, {
		strokeThickness = 1.4,
		zIndex = 8,
	})

	button(root, "LeaveParty", "LEAVE PARTY", 0.010, 0.822, 0.172, 0.150, P.Leave, function()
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
			if p.autoRaid then "AUTO: ON" else "AUTO: OFF",
			0.200,
			0.822,
			0.258,
			0.150,
			if p.autoRaid then P.AutoOn else P.AutoOff,
			function()
				navigate("Auto")
			end
		)
	else
		Theme.text(
			"Repeat",
			if p.autoRaid then "AUTO: ON" else "AUTO: OFF",
			if p.autoRaid then C.EmeraldLight else C.Muted,
			scale(0.200, 0.852),
			scale(0.265, 0.080),
			root,
			{ strokeThickness = 1.4, zIndex = 8 }
		)
	end

	if fighting then
		button(root, "Continue", "BACK TO FIGHT", 0.515, 0.822, 0.475, 0.150, P.AutoOn, function()
			navigate("Resume")
		end)
	else
		local tick = button(
			root,
			"Ready",
			if mine then "UNREADY" else "READY",
			0.480,
			0.822,
			if leader then 0.228 else 0.510,
			0.150,
			if not represented[me] then P.AutoOff elseif mine then P.SpeedNormal else P.AutoOn,
			function()
				send("Ready", not mine)
			end
		)
		tick.root.Interactable = represented[me] == true
		if leader then
			local start = button(
				root,
				"Start",
				if p.rematch then "REMATCH" else "START RAID",
				0.725,
				0.822,
				0.265,
				0.150,
				if not ready or petNeeded then P.AutoOff elseif p.rematch then P.AutoOn else FIGHT_PALETTE,
				function()
					send("Start")
				end
			)
			start.root.Interactable = ready and not petNeeded
		end
	end
end

return Panel
