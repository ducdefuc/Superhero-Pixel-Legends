--!strict
-- PICK YOUR TEAM, after the free recruits: four spots on the arena floor that the player's heroes
-- land on, and everyone they recruited in a row below. The places are the Heroes menu's (front on
-- the right); taking a hero off leaves the others where they stand.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = ReplicatedStorage.Features
local EmblemStats = require(Features.Emblems.EmblemStats)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local HeroStats = require(Features.Heroes.HeroStats)
local Icons = require(Features.UI.UiIcons)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Sheets = require(Features.Sprites.SpriteSheets)
local TeamSlots = require(Features.Heroes.TeamSlots)
local Client = script.Parent.Parent
local Kit = require(Client.UI.MenuKit)
local Sound = require(Client.Audio.SoundPlayer)
local Theme = require(Client.UI.SuperheroTheme)
local Art = require(script.Parent.StageArt)

local C = Theme.COLORS
local put, plain, picture, words = Art.put, Art.plain, Art.picture, Art.words
local ramp, out, flashAt = Art.ramp, Art.out, Art.flashAt
local center = Vector2.new(0.5, 0.5)
local floor = Sheets.backgrounds.Infinite

type View = PlayerDataTypes.PlayerView

local FEET, TALL = 66, 168
local LAND = 0.18
local ROSTER_Y, ROSTER_H = 160, 80

local PickScene = {}

export type Scene = {
	-- The server turned the team down.
	refused: () -> (),
}

-- The pictures the heroes stand in, to load while they're still being revealed.
function PickScene.images(view: View): { string }
	local images = { floor.image, Icons.ShockwaveRing }
	for id in view.heroes do
		local sheet = Sheets.heroes[id]
		if sheet then
			table.insert(images, sheet.images[1])
		end
	end
	return images
end

-- `joined` gets a hero as they land on a spot; `send` the four, front first, once TO BATTLE is tapped.
function PickScene.play(
	gui: ScreenGui,
	view: View,
	shake: boolean,
	flashes: boolean,
	joined: (string) -> (),
	send: ({ string }) -> ()
): Scene
	local stage = Art.stage(gui, "PickScene", 40)
	local root, screen = stage.root, stage.screen
	local map = picture(screen, "City", floor.image, 1)
	map.Visible = true
	local shade = plain(screen, "Shade", C.Ink, 2)
	shade.BackgroundTransparency = 0.42

	local strip = Art.band(screen, "Band", C.Cobalt, 3)
	local title, titleZoom = words(screen, "Title", "PICK YOUR TEAM", C.White, 5, 6)
	Theme.gradient(title, C.White, C.GoldLight)
	title.Rotation = -3
	put(title, 0, -224, 560, 56)
	local status = words(screen, "Status", "", C.White, 3, 6)
	put(status, 0, -166, 620, 24)
	local power, powerZoom = words(screen, "Power", "", C.GoldLight, 3, 6)
	put(power, 0, -136, 420, 26)

	local heroes = {}
	for _, id in Kit.heroOrder() do
		if view.heroes[id] then
			table.insert(heroes, id)
		end
	end
	local chosen = TeamSlots.padded({})
	local nextSlot = TeamSlots.firstOpen(chosen)
	local locked = false
	local powerNow, powerAt, powerFrom, powerTo = 0, 0, 0, 0
	local bonuses = EmblemStats.heroBonuses(view.gear, view.emblems, view.heroes)
	local update: () -> ()

	-- The four spots.
	type Spot = {
		x: number,
		actor: any,
		hero: string,
		at: number,
		ring: ImageLabel,
		wave: ImageLabel,
		plus: TextLabel,
		name: TextLabel,
		shadow: Frame,
	}
	local spots: { Spot } = {}
	for index = 1, TeamSlots.SIZE do
		local x = ((TeamSlots.SIZE + 1) / 2 - index) * 206
		local ring = picture(screen, "Spot" .. index, Icons.ShockwaveRing, 4)
		ring.Visible = true
		local wave = picture(screen, "Wave" .. index, Icons.ShockwaveRing, 5)
		local shadow = plain(screen, "Shadow" .. index, Color3.new(), 5)
		shadow.BackgroundTransparency = 0.5
		Theme.corner(shadow, 60)
		put(shadow, x - 4, FEET - 2, 104, 14)
		local plus = words(screen, "Plus" .. index, "+", C.White, 4, 6)
		local name = words(screen, "Name" .. index, "", C.White, 2, 9)
		put(name, x, FEET + 20, 196, 19)
		local place = words(
			screen,
			"Place" .. index,
			TeamSlots.NAMES[index],
			if index <= 2 then C.GoldLight else C.CyanLight,
			2,
			9
		)
		put(place, x, FEET + 39, 150, 14)
		local spot: Spot = {
			x = x,
			actor = nil,
			hero = TeamSlots.OPEN,
			at = 0,
			ring = ring,
			wave = wave,
			plus = plus,
			name = name,
			shadow = shadow,
		}
		spots[index] = spot
		local hit = Instance.new("TextButton")
		hit.Name = "Slot" .. index
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.AnchorPoint = center
		hit.ZIndex = 12
		hit.Parent = screen
		put(hit, x, -10, 196, 200)
		hit.Activated:Connect(function()
			if locked then
				return
			end
			chosen[index] = TeamSlots.OPEN
			nextSlot = index
			Sound.play("ui_click")
			update()
		end)
	end

	-- Everyone recruited.
	local picks = {}
	local gap = math.min(96, 930 / #heroes)
	for index, id in heroes do
		local color = C.Rarity[HeroDefinitions[id].rarity] or C.Gold
		local button = Instance.new("TextButton")
		button.Name = id
		button.Text = ""
		button.AutoButtonColor = false
		button.BorderSizePixel = 0
		button.AnchorPoint = center
		button.BackgroundColor3 = C.White
		button.ZIndex = 8
		button.Parent = screen
		put(button, (index - (#heroes + 1) / 2) * gap, ROSTER_Y, gap - 10, ROSTER_H)
		Theme.gradient(button, color:Lerp(C.Ink, 0.35), color:Lerp(C.Ink, 0.75))
		local edge = Theme.stroke(button, color, 3)
		Theme.rarityStroke(edge, HeroDefinitions[id].rarity, color)
		local face = Kit.portrait("Portrait", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.96), button, false)
		face.AnchorPoint = center
		face.ZIndex = 9
		Kit.showArt(face, id, true, false)
		local check =
			Theme.icon("Check", Icons.Check, UDim2.fromScale(0.84, 0.14), UDim2.fromOffset(32, 32), button, true)
		check.AnchorPoint = center
		check.ZIndex = 11
		local zoom = Instance.new("UIScale")
		zoom.Parent = button
		local pick = { id = id, face = face, edge = edge, check = check, zoom = zoom, color = color, at = 0 }
		table.insert(picks, pick)
		button.Activated:Connect(function()
			if locked then
				return
			end
			pick.at = os.clock()
			local slot = table.find(chosen, id)
			if slot then
				chosen[slot] = TeamSlots.OPEN
				nextSlot = slot
			elseif nextSlot then
				chosen[nextSlot] = id
				nextSlot = TeamSlots.firstOpen(chosen)
			else
				Sound.play("ui_error")
				status.Text = "TAP A HERO ON THE TEAM TO SWAP THEM OUT"
				return
			end
			Sound.play("ui_click")
			update()
		end)
	end

	local quick = Theme.arcadeButton({
		name = "QuickPick",
		text = "QUICK PICK",
		position = UDim2.new(0.5, -186, 0.5, 234),
		size = UDim2.fromOffset(240, 52),
		anchor = center,
		palette = Theme.BUTTONS.Cyan,
		parent = screen,
		zIndex = 8,
	})
	local go = Theme.arcadeButton({
		name = "Fight",
		text = "TO BATTLE",
		position = UDim2.new(0.5, 126, 0.5, 234),
		size = UDim2.fromOffset(340, 52),
		anchor = center,
		palette = Theme.BUTTONS.Disabled,
		parent = screen,
		zIndex = 8,
	})
	local goZoom = Instance.new("UIScale")
	goZoom.Parent = go.root

	local ready = false
	function update()
		local now = os.clock()
		local filled = TeamSlots.count(chosen)
		ready = filled == TeamSlots.SIZE
		status.Text = if ready
			then "YOUR TEAM IS READY!"
			else `TAP {TeamSlots.SIZE - filled} {if filled > 0 then "MORE " else ""}HERO{if filled
					== TeamSlots.SIZE - 1
				then ""
				else "ES"} TO JOIN THE FIGHT`
		status.TextColor3 = if ready then C.EmeraldLight else C.White
		go.setPalette(if ready then Theme.BUTTONS.Green else Theme.BUTTONS.Disabled)
		go.root.Interactable = ready
		local landing = 0
		for index, spot in spots do
			local id = chosen[index]
			if id == spot.hero then
				continue
			end
			spot.hero = id
			if spot.actor then
				spot.actor.label:Destroy()
				spot.actor = nil
			end
			if id ~= TeamSlots.OPEN then
				spot.actor = Art.actor(screen, "Hero" .. index, Sheets.heroes[id], false, 7)
				-- QUICK PICK drops them in one after another.
				spot.at = now + landing * 0.09
				landing += 1
				joined(id)
				spot.name.Text = string.upper(HeroDefinitions[id].name)
				spot.name.TextColor3 = (C.Rarity[HeroDefinitions[id].rarity] or C.Gold):Lerp(C.White, 0.45)
			end
		end
		for _, pick in picks do
			local on = table.find(chosen, pick.id) ~= nil
			pick.check.Visible = on
			Theme.rarityStroke(
				pick.edge,
				if on then nil else HeroDefinitions[pick.id].rarity,
				if on then C.EmeraldLight else pick.color
			)
			pick.edge.Thickness = if on then 5 else 3
			pick.face.ImageColor3 = if on then Color3.fromRGB(120, 130, 150) else C.White
		end
		powerFrom, powerAt = powerNow, now
		powerTo = if filled > 0 then HeroStats.teamPower(chosen, view.heroes, bonuses) else 0
	end
	quick.root.Activated:Connect(function()
		if not locked then
			chosen = table.clone(TeamSlots.padded(view.team))
			nextSlot = TeamSlots.firstOpen(chosen)
			Sound.play("prog_auto_best")
			update()
		end
	end)
	go.root.Activated:Connect(function()
		if locked or not ready then
			return
		end
		locked = true
		go.setText("GET READY!")
		Sound.play("prog_banner_slam")
		send(table.clone(chosen))
	end)
	update()

	local started = os.clock()
	local thudded: { [Spot]: number } = {}
	local function draw()
		local now = os.clock()
		local t = now - started
		local w, h = stage.fit()
		local wide = math.max(w, h * 16 / 9) * 1.06
		local jolt = 0
		for _, spot in spots do
			if spot.actor and shake then
				jolt = math.max(jolt, 5 * flashAt(now, spot.at + LAND, 0.22))
			end
		end
		screen.Position = UDim2.new(0.5, math.sin(now * 91) * jolt, 0.5, math.cos(now * 77) * jolt)
		put(map, 0, 0, wide, wide * 9 / 16)
		put(shade, 0, 0, w + 60, h + 60)
		put(strip, 0, -222, w + 160, 74 * out(ramp(t, 0, 0.16)))
		titleZoom.Scale = 1 + 0.9 * (1 - out(ramp(t, 0.06, 0.16)))

		local beat = 0.5 + 0.5 * math.sin(now * 5)
		for index, spot in spots do
			local filled = spot.actor ~= nil
			local active = nextSlot == index
			spot.shadow.Visible = filled
			spot.name.Visible = filled
			spot.plus.Visible = not filled
			spot.ring.ImageColor3 = if filled then C.EmeraldLight elseif active then C.GoldLight else C.Muted
			spot.ring.ImageTransparency = if filled then 0.35 elseif active then 0.15 * beat else 0.5
			local wider = if active and not filled then 12 * beat else 0
			put(spot.ring, spot.x, FEET, 158 + wider, 46 + wider / 3)
			put(spot.plus, spot.x, FEET - 58, 60, if active then 62 + 12 * beat else 54)
			spot.plus.TextColor3 = if active then C.GoldLight else C.Muted
			spot.wave.Visible = false
			if filled then
				local since = now - spot.at
				local fall = ramp(since, 0, LAND)
				local sheet = Sheets.heroes[spot.hero]
				-- They land in their attack pose, then stand.
				local frame = if since < LAND + 0.4
					then sheet.attack
					else sheet.idle[(t * 2.6 + index * 0.7) // 1 % #sheet.idle + 1]
				spot.actor.label.Visible = since >= 0
				spot.actor.pose(frame)
				spot.actor.stand(spot.x, FEET - 190 * (1 - fall * fall), TALL)
				local wave = ramp(since, LAND, 0.4)
				spot.wave.Visible = wave > 0 and wave < 1
				spot.wave.ImageColor3 = C.White
				put(spot.wave, spot.x, FEET, 120 + 170 * out(wave), 36 + 50 * out(wave))
				spot.wave.ImageTransparency = if flashes then wave else 0.5 + wave / 2
				if since >= LAND and thudded[spot] ~= spot.at then
					thudded[spot] = spot.at
					Sound.play("ult_arm_lock", { pitch = 0.75 + index * 0.06, volume = 0.6 })
				end
			end
		end
		for _, pick in picks do
			pick.zoom.Scale = 1 - 0.12 * flashAt(now, pick.at, 0.2)
		end
		powerNow = powerFrom + (powerTo - powerFrom) * out(ramp(now, powerAt, 0.45))
		power.Text = `TEAM POWER  {Theme.withCommas(math.round(powerNow))}`
		power.Visible = powerTo > 0
		powerZoom.Scale = 1 + 0.18 * flashAt(now, powerAt + 0.4, 0.2)
		goZoom.Scale = if ready and not locked then 1 + 0.03 * math.sin(now * 5) else 1
	end
	task.spawn(function()
		while gui.Parent and root.Parent do
			draw()
			RunService.PreRender:Wait()
		end
	end)

	return {
		refused = function()
			locked = false
			go.setText("TO BATTLE")
			update()
			status.Text = "TEAM CHANGED. PICK FOUR HEROES AGAIN."
		end,
	}
end

return PickScene
