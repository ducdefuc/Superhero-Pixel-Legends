--!strict
-- Admin mode's TEST LAB bar (owner, 2026-12-11: "a fast way so i can test with a dummy/multiple
-- dummies for all pets and characters 1 by 1"). It opens from the admin panel's TEST LAB button and
-- sits over the battle, under the PAUSE row, while the battle becomes the lab (Server
-- BattleService.lab): the hero or pet it shows against dummies that never attack or fall. The
-- subject fires by itself a moment after it loads; FIRE fires it again, REPEAT keeps firing it.
-- - Top row: < and > step through every hero (by class, then name) or every pet (by rarity, then
--   name), with its portrait, name, place in the list and its ultimate or skill.
-- - Middle row: HEROES or PETS, 1, 3 or 5 dummies, ALLIES (a hero with the save's team behind it),
--   REPEAT, FIRE, ASCEND (the hero ascended or in its base form, whether the save's ascended or not:
--   docs/ASCENSION.md) and EXIT (the battle goes back to the save's checkpoint).
-- - Bottom row, with ALLIES on (owner, 2026-12-15): TEAM IDLE or TEAM ACTIVE (the allies just stand
--   there, so the tested hero is the one to watch, or they fight) and TEAM ASCEND (the allies
--   ascended or in base form).
-- - Keys: left and right step, up and down switch heroes and pets, space fires, R is REPEAT, A is
--   ASCEND, I is TEAM IDLE or ACTIVE, T is TEAM ASCEND and 1, 3 and 5 set the dummies.
-- Everything it does is the server's: it sends ("Lab", command, value) on the Admin remote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type ArcadeButton = SuperheroTheme.ArcadeButton
type Kind = "Hero" | "Pet"

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- The order the lists go in.
local ROLE_ORDER = { "Tank", "Fighter", "Range", "Support" }
local RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
-- The dummy counts on offer.
local DUMMY_COUNTS = { 1, 3, 5 }
-- Steps sent this soon after each other go as one: holding an arrow key doesn't restart the battle
-- for every hero it passes.
local SEND_DELAY = 0.2
-- How long the server's answer stays on the bar.
local MESSAGE_SECONDS = 2.5
local HINT = "KEYS: LEFT/RIGHT NEXT, UP/DOWN HEROES/PETS, SPACE FIRE, R REPEAT, A ASCEND, I/T TEAM, 1 3 5"

-- Buttons that aren't picked or switched on.
local IDLE: SuperheroTheme.ButtonPalette = PALETTES.AutoOff
local CRIMSON: SuperheroTheme.ButtonPalette = {
	top = COLORS.CrimsonLight,
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
}

export type Callbacks = {
	-- A TEST LAB command for the server (AdminService's "Lab"): "Start" (with the spec), "Fire",
	-- "Repeat" (on) or "Exit".
	onCommand: (command: string, value: any?) -> (),
}

export type TestLab = {
	callbacks: Callbacks,
	root: Frame,
	kind: Kind,
	lists: { [Kind]: { string } },
	-- Where each list is at.
	at: { [Kind]: number },
	dummies: number,
	allies: boolean,
	repeats: boolean,
	ascended: boolean,
	-- The allies fight (else they idle), and fight ascended.
	teamActive: boolean,
	teamAscended: boolean,
	-- Counts steps, so only the last of quick ones is sent (SEND_DELAY).
	sendVersion: number,
	messageVersion: number,
	portrait: ImageLabel,
	nameLabel: TextLabel,
	infoLabel: TextLabel,
	hintLabel: TextLabel,
	kindButtons: { [Kind]: ArcadeButton },
	dummyButtons: { [number]: ArcadeButton },
	alliesButton: ArcadeButton,
	repeatButton: ArcadeButton,
	ascendButton: ArcadeButton,
	teamActiveButton: ArcadeButton,
	teamAscendButton: ArcadeButton,
}

local TestLab = {}

local function heroOrder(): { string }
	local ids = {}
	for id in HeroDefinitions do
		table.insert(ids, id)
	end
	table.sort(ids, function(a: string, b: string): boolean
		local ha, hb = HeroDefinitions[a], HeroDefinitions[b]
		local ra, rb = table.find(ROLE_ORDER, ha.role) or 99, table.find(ROLE_ORDER, hb.role) or 99
		if ra ~= rb then
			return ra < rb
		end
		return ha.name < hb.name
	end)
	return ids
end

local function petOrder(): { string }
	local ids = {}
	for id in PetDefinitions do
		table.insert(ids, id)
	end
	table.sort(ids, function(a: string, b: string): boolean
		local pa, pb = PetDefinitions[a], PetDefinitions[b]
		local ra, rb = table.find(RARITY_ORDER, pa.rarity) or 99, table.find(RARITY_ORDER, pb.rarity) or 99
		if ra ~= rb then
			return ra < rb
		end
		return pa.name < pb.name
	end)
	return ids
end

local function subject(lab: TestLab): string
	return lab.lists[lab.kind][lab.at[lab.kind]]
end

-- Shows the subject, and the switches as they are.
local function refresh(lab: TestLab)
	local id = subject(lab)
	local list = lab.lists[lab.kind]
	local place = `{lab.at[lab.kind]}/{#list}`
	if lab.kind == "Hero" then
		local hero = HeroDefinitions[id]
		local ascended = lab.ascended and HeroStats.canAscend(id)
		local sprite = HeroArt.of(id, ascended)
		lab.portrait.Image = if sprite then sprite.icon.image else ""
		lab.nameLabel.Text = string.upper(HeroStats.displayName(id, ascended))
		-- Its ultimate and its passive (or that it has none yet).
		local passive = if hero.passive then hero.passive.name else "no passive"
		local ultimate = HeroStats.ultimateOf(id, ascended).name
		lab.infoLabel.Text = string.upper(
			`HERO {place} | {hero.role} | {hero.rarity}{if ascended then " ASCENDED" else ""} | {ultimate} | {passive}`
		)
		lab.nameLabel.TextColor3 = COLORS.Rarity[hero.rarity] or COLORS.White
	else
		local pet = PetDefinitions[id]
		local sprite = SpriteSheets.pets[id]
		lab.portrait.Image = if sprite then sprite.portrait.image else ""
		lab.nameLabel.Text = string.upper(pet.name)
		lab.infoLabel.Text = string.upper(`PET {place} | {pet.role} | {pet.rarity} | {pet.skill.name}`)
		lab.nameLabel.TextColor3 = COLORS.Rarity[pet.rarity] or COLORS.White
	end
	for kind, button in lab.kindButtons do
		button.setPalette(if kind == lab.kind then PALETTES.Summon else IDLE)
	end
	for count, button in lab.dummyButtons do
		button.setPalette(if count == lab.dummies then PALETTES.SpeedNormal else IDLE)
	end
	-- ALLIES is for heroes: a pet always has the team.
	lab.alliesButton.root.Visible = lab.kind == "Hero"
	lab.alliesButton.setPalette(if lab.allies then PALETTES.AutoOn else IDLE)
	lab.repeatButton.setPalette(if lab.repeats then PALETTES.AutoOn else IDLE)
	-- ASCEND is for heroes that ascend (Rare to Mythic).
	lab.ascendButton.root.Visible = lab.kind == "Hero"
	lab.ascendButton.setPalette(if lab.ascended and HeroStats.canAscend(subject(lab)) then PALETTES.AutoOn else IDLE)
	-- The team's switches, for a hero with ALLIES on.
	local team = lab.kind == "Hero" and lab.allies
	lab.teamActiveButton.root.Visible = team
	lab.teamActiveButton.setText(if lab.teamActive then "TEAM ACTIVE" else "TEAM IDLE")
	lab.teamActiveButton.setPalette(if lab.teamActive then PALETTES.AutoOn else IDLE)
	lab.teamAscendButton.root.Visible = team
	lab.teamAscendButton.setPalette(if lab.teamAscended then PALETTES.AutoOn else IDLE)
end

local function sendStart(lab: TestLab)
	lab.sendVersion += 1
	lab.callbacks.onCommand("Start", {
		kind = lab.kind,
		id = subject(lab),
		dummies = lab.dummies,
		allies = lab.allies,
		repeats = lab.repeats,
		ascended = lab.ascended,
		teamActive = lab.teamActive,
		teamAscended = lab.teamAscended,
	})
end

-- Starts the lab over with what the bar shows, after SEND_DELAY unless another step comes first.
local function sendSoon(lab: TestLab)
	lab.sendVersion += 1
	local version = lab.sendVersion
	task.delay(SEND_DELAY, function()
		if lab.sendVersion == version and lab.root.Visible then
			sendStart(lab)
		end
	end)
end

local function step(lab: TestLab, by: number)
	local list = lab.lists[lab.kind]
	lab.at[lab.kind] = (lab.at[lab.kind] - 1 + by) % #list + 1
	SoundPlayer.play("ui_filter")
	refresh(lab)
	sendSoon(lab)
end

local function setKind(lab: TestLab, kind: Kind)
	if lab.kind == kind then
		return
	end
	lab.kind = kind
	SoundPlayer.play("ui_filter")
	refresh(lab)
	sendSoon(lab)
end

local function setDummies(lab: TestLab, count: number)
	if lab.dummies == count then
		return
	end
	lab.dummies = count
	SoundPlayer.play("ui_click")
	refresh(lab)
	sendSoon(lab)
end

local function fire(lab: TestLab)
	SoundPlayer.play("battle_ult_ready")
	lab.callbacks.onCommand("Fire")
end

local function toggleRepeat(lab: TestLab)
	lab.repeats = not lab.repeats
	SoundPlayer.play(if lab.repeats then "ui_toggle_on" else "ui_toggle_off")
	refresh(lab)
	lab.callbacks.onCommand("Repeat", lab.repeats)
end

local function button(
	parent: Instance,
	name: string,
	text: string,
	x: number,
	y: number,
	width: number,
	height: number,
	palette: SuperheroTheme.ButtonPalette?
): ArcadeButton
	return SuperheroTheme.arcadeButton({
		name = name,
		text = text,
		position = UDim2.fromScale(x, y),
		size = UDim2.fromScale(width, height),
		parent = parent,
		palette = palette or IDLE,
		zIndex = 6,
	})
end

function TestLab.create(menuLayer: Frame, callbacks: Callbacks): TestLab
	local frame = SuperheroTheme.panel({
		name = "TestLab",
		position = UDim2.fromScale(0.5, 0.2),
		size = UDim2.fromScale(0.6, 0.25),
		anchor = Vector2.new(0.5, 0),
		parent = menuLayer,
		rivets = true,
		zIndex = 4,
	})
	local root = frame.root
	root.Visible = false
	local body = frame.body

	-- Top row: <, the subject, >.
	local prev = button(body, "Prev", "<", 0.012, 0.045, 0.07, 0.32, PALETTES.PauseIdle)
	local nextButton = button(body, "Next", ">", 0.918, 0.045, 0.07, 0.32, PALETTES.PauseIdle)
	local portraitWrap = Instance.new("Frame")
	portraitWrap.Name = "PortraitWrap"
	portraitWrap.BackgroundColor3 = COLORS.Inset
	portraitWrap.BorderSizePixel = 0
	portraitWrap.Position = UDim2.fromScale(0.092, 0.045)
	portraitWrap.Size = UDim2.fromScale(0.07, 0.32)
	portraitWrap.ZIndex = 5
	portraitWrap.Parent = body
	SuperheroTheme.corner(portraitWrap, 3)
	SuperheroTheme.stroke(portraitWrap, COLORS.Steel, 1.5)
	local portrait =
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.88, 0.88), portraitWrap)
	portrait.ZIndex = 6
	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.172, 0.03),
		UDim2.fromScale(0.736, 0.19),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 6 }
	)
	local infoLabel = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.172, 0.23),
		UDim2.fromScale(0.736, 0.13),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	)

	-- Middle row: what to test, how many dummies, the switches, FIRE and EXIT.
	local rowY, rowH = 0.4, 0.23
	local heroesButton = button(body, "Heroes", "HEROES", 0.012, rowY, 0.11, rowH)
	local petsButton = button(body, "Pets", "PETS", 0.128, rowY, 0.08, rowH)
	local dummyButtons = {}
	for index, count in DUMMY_COUNTS do
		dummyButtons[count] =
			button(body, `Dummies{count}`, tostring(count), 0.222 + (index - 1) * 0.052, rowY, 0.046, rowH)
	end
	SuperheroTheme.text(
		"DummiesLabel",
		"DUMMIES",
		COLORS.Muted,
		UDim2.fromScale(0.222, rowY + rowH),
		UDim2.fromScale(0.15, 0.08),
		body,
		{ strokeThickness = 1, zIndex = 6 }
	)
	local alliesButton = button(body, "Allies", "ALLIES", 0.39, rowY, 0.1, rowH)
	local repeatButton = button(body, "Repeat", "REPEAT", 0.496, rowY, 0.11, rowH)
	local fireButton = button(body, "Fire", "FIRE!", 0.62, rowY, 0.12, rowH, PALETTES.Summon)
	local ascendButton = button(body, "Ascend", "ASCEND", 0.746, rowY, 0.082, rowH)
	local exitButton = button(body, "Exit", "EXIT", 0.834, rowY, 0.154, rowH, CRIMSON)
	local hintLabel = SuperheroTheme.text(
		"Hint",
		HINT,
		COLORS.Muted,
		UDim2.fromScale(0.39, rowY + rowH),
		UDim2.fromScale(0.6, 0.08),
		body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1, zIndex = 6 }
	)
	-- Bottom row: the team's switches, under ALLIES.
	local teamY, teamH = 0.74, 0.21
	local teamActiveButton = button(body, "TeamActive", "TEAM IDLE", 0.39, teamY, 0.16, teamH)
	local teamAscendButton = button(body, "TeamAscend", "TEAM ASCEND", 0.556, teamY, 0.17, teamH)

	local lab: TestLab = {
		callbacks = callbacks,
		root = root,
		kind = "Hero",
		lists = { Hero = heroOrder(), Pet = petOrder() },
		at = { Hero = 1, Pet = 1 },
		dummies = 3,
		allies = false,
		repeats = false,
		ascended = false,
		teamActive = false,
		teamAscended = false,
		sendVersion = 0,
		messageVersion = 0,
		portrait = portrait,
		nameLabel = nameLabel,
		infoLabel = infoLabel,
		hintLabel = hintLabel,
		kindButtons = { Hero = heroesButton, Pet = petsButton },
		dummyButtons = dummyButtons,
		alliesButton = alliesButton,
		repeatButton = repeatButton,
		ascendButton = ascendButton,
		teamActiveButton = teamActiveButton,
		teamAscendButton = teamAscendButton,
	}
	refresh(lab)

	prev.root.Activated:Connect(function()
		step(lab, -1)
	end)
	nextButton.root.Activated:Connect(function()
		step(lab, 1)
	end)
	heroesButton.root.Activated:Connect(function()
		setKind(lab, "Hero")
	end)
	petsButton.root.Activated:Connect(function()
		setKind(lab, "Pet")
	end)
	for count, dummyButton in dummyButtons do
		dummyButton.root.Activated:Connect(function()
			setDummies(lab, count)
		end)
	end
	alliesButton.root.Activated:Connect(function()
		lab.allies = not lab.allies
		SoundPlayer.play(if lab.allies then "ui_toggle_on" else "ui_toggle_off")
		refresh(lab)
		sendSoon(lab)
	end)
	repeatButton.root.Activated:Connect(function()
		toggleRepeat(lab)
	end)
	local function toggleAscended()
		lab.ascended = not lab.ascended
		SoundPlayer.play(if lab.ascended then "ui_toggle_on" else "ui_toggle_off")
		refresh(lab)
		sendSoon(lab)
	end
	ascendButton.root.Activated:Connect(toggleAscended)
	local function toggleTeamActive()
		lab.teamActive = not lab.teamActive
		SoundPlayer.play(if lab.teamActive then "ui_toggle_on" else "ui_toggle_off")
		refresh(lab)
		sendSoon(lab)
	end
	local function toggleTeamAscended()
		lab.teamAscended = not lab.teamAscended
		SoundPlayer.play(if lab.teamAscended then "ui_toggle_on" else "ui_toggle_off")
		refresh(lab)
		sendSoon(lab)
	end
	teamActiveButton.root.Activated:Connect(toggleTeamActive)
	teamAscendButton.root.Activated:Connect(toggleTeamAscended)
	fireButton.root.Activated:Connect(function()
		fire(lab)
	end)
	exitButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_modal_close")
		TestLab.close(lab)
		callbacks.onCommand("Exit")
	end)

	-- The keys, while the bar shows and nothing else (a text box) has them.
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not root.Visible or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.Left then
			step(lab, -1)
		elseif key == Enum.KeyCode.Right then
			step(lab, 1)
		elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
			setKind(lab, if lab.kind == "Hero" then "Pet" else "Hero")
		elseif key == Enum.KeyCode.Space then
			fire(lab)
		elseif key == Enum.KeyCode.R then
			toggleRepeat(lab)
		elseif key == Enum.KeyCode.A and lab.kind == "Hero" then
			toggleAscended()
		elseif key == Enum.KeyCode.I and lab.kind == "Hero" and lab.allies then
			toggleTeamActive()
		elseif key == Enum.KeyCode.T and lab.kind == "Hero" and lab.allies then
			toggleTeamAscended()
		elseif key == Enum.KeyCode.One then
			setDummies(lab, 1)
		elseif key == Enum.KeyCode.Three then
			setDummies(lab, 3)
		elseif key == Enum.KeyCode.Five then
			setDummies(lab, 5)
		end
	end)

	return lab
end

-- Shows the bar and starts the lab with what it shows.
function TestLab.open(lab: TestLab)
	lab.root.Visible = true
	refresh(lab)
	sendStart(lab)
end

-- Hides the bar (the server ends the lab on EXIT, or ended it already).
function TestLab.close(lab: TestLab)
	lab.root.Visible = false
	lab.sendVersion += 1
end

function TestLab.isOpen(lab: TestLab): boolean
	return lab.root.Visible
end

-- The server's answer to a command, shown in place of the key hint for a moment.
function TestLab.message(lab: TestLab, text: string, ok: boolean)
	lab.messageVersion += 1
	local version = lab.messageVersion
	lab.hintLabel.Text = text
	lab.hintLabel.TextColor3 = if ok then COLORS.GoldLight else COLORS.CrimsonLight
	task.delay(MESSAGE_SECONDS, function()
		if lab.messageVersion == version then
			lab.hintLabel.Text = HINT
			lab.hintLabel.TextColor3 = COLORS.Muted
		end
	end)
end

return TestLab
