--!strict
-- FIREWORKS, the New Year window's first page (docs/NEW_YEAR_EVENT.md): a tap anywhere in the sky, or SHOOT, sends a
-- firework up there (or 10, or 50), and holding on keeps them coming. A rocket goes up at once; what it bursts into is the
-- server's answer (NewYearService), which is there by the time it's up. A lucky one turns golden on its way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local EventPanels = require(script.Parent.EventPanels)
local FireworkSky = require(script.Parent.FireworkSky)
local Moments = require(script.Parent.Moments)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

type RewardId = NewYearConfig.RewardId
type View = PlayerDataTypes.NewYearView

local C = Theme.COLORS
local at = UDim2.fromScale
local rgb = Color3.fromRGB

-- Seconds between two shots of each count (NewYearConfig.SHOTS) while the finger stays down, how long it has to stay
-- down for that, and the least between two taps: the server takes 12 a second.
local HOLD_EVERY = { [1] = 0.17, [10] = 0.75, [50] = 1.7 }
local HOLD_AFTER, TAP_EVERY = 0.32, 0.1
-- With more fireworks than this at once a rocket stands for a few of them. And seconds between two rockets of a shot.
local ROCKETS, STAGGER = 25, 0.085
-- Seconds until a shot the server never answered is given up on, and how long the sum of what was won stays.
local GIVE_UP, TALLY_TIME = 8, 2.4
-- Seconds from a lucky burst to its moment.
local AFTER_LUCKY = 1.7

-- One rocket's part of a shot.
type Slot = {
	rocket: FireworkSky.Rocket?,
	show: FireworkSky.Show?,
	size: number,
	amount: number,
	reward: RewardId,
	special: boolean,
}
type Volley = { count: number, each: number, slots: { Slot } }
-- What the server answers a shot with (NewYearProgress.Shot).
export type Shot = { sizes: { number }, reward: RewardId, amount: number, specials: { Moments.Special } }

export type Page = {
	show: () -> (),
	hide: () -> (),
	step: (dt: number) -> (),
	setData: (view: View) -> (),
	-- Whether paid random items are restricted for the player: there are no packs then.
	setRestricted: (restricted: boolean) -> (),
	-- The server said no to a pack.
	refused: (why: string) -> (),
}

export type Callbacks = {
	-- The reveals' layer, and what shows a won hero there.
	layer: Frame,
	showHero: Moments.ShowHero,
	-- A hero's skills and numbers, or with `skin` in it, and the words on its art.
	showDetails: (heroId: string, words: string, skin: string?) -> (),
	onBuyPack: (packId: string) -> (),
}

local FireworksPage = {}

local rng = Random.new()
local COLORS = FireworkSky.COLORS
local KINDS = { "peony", "peony", "ring", "crown", "willow", "star" }

local function color(): Color3
	return COLORS[rng:NextInteger(1, #COLORS)]
end

-- What a rocket bursts into. `crowd`: how many go up with it, which makes the small ones smaller and quieter.
local function showOf(size: number, special: boolean, crowd: number): FireworkSky.Show
	if special then
		return {
			parts = {
				{ kind = "crown", color = C.Gold, size = 1.35 },
				{ kind = "peony", color = rgb(255, 88, 160), size = 1, after = 0.12 },
				{ kind = "ring", color = C.Cyan, size = 1.2, after = 0.24 },
				{ kind = "star", color = C.PurpleLight, size = 0.85, after = 0.36 },
				{ kind = "year", color = C.GoldLight, size = 0.8, after = 0.55 },
			},
			seconds = 2.3,
			light = 1.2,
			shake = 3,
			volume = 0.95,
			pitch = 0.72,
		}
	elseif size >= 3 then
		return {
			parts = {
				{ kind = "willow", color = C.Gold, size = 1.2 },
				{ kind = "peony", color = color(), size = 0.85, after = 0.1 },
				{ kind = "year", color = C.White, size = 0.65, after = 0.3 },
			},
			seconds = 2.3,
			light = 1,
			shake = 1.6,
			volume = 0.75,
			pitch = 0.82,
		}
	elseif size == 2 then
		return {
			parts = {
				{ kind = "crown", color = color(), size = 0.82 },
				{ kind = "ring", color = color(), size = 0.56, after = 0.14 },
			},
			seconds = 2.05,
			light = 0.65,
			shake = 0.6,
			volume = 0.5,
			pitch = 1,
		}
	end
	local small = if crowd > 10 then 0.8 else 1
	return {
		parts = {
			{ kind = KINDS[rng:NextInteger(1, #KINDS)], color = color(), size = rng:NextNumber(0.42, 0.56) * small },
		},
		seconds = 1.75,
		light = 0.34 * small,
		volume = if crowd > 1 then 0.24 else 0.34,
		pitch = 1.3,
	}
end

function FireworksPage.create(parent: Frame, callbacks: Callbacks): Page
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NewYear") :: RemoteEvent
	local page = MoreKit.frame("Fireworks", at(0, 0), at(1, 1), parent, 1)
	page.ClipsDescendants = true
	page.Visible = false
	local sky = FireworkSky.create(page)
	local pickReward: (id: RewardId) -> ()
	local panels = EventPanels.create(page, {
		onBuy = callbacks.onBuyPack,
		onPick = function(id: RewardId)
			pickReward(id)
		end,
		showDetails = callbacks.showDetails,
	})

	-- Top left, beside each other so that the great clock shows under them: how many there are, when the next one
	-- comes, and more of them.
	local purse = MoreKit.frame("Fireworks", at(0.022, 0.075), at(0.215, 0.13), page, 12)
	purse.BackgroundColor3 = C.Ink
	purse.BackgroundTransparency = 0.12
	Theme.corner(purse, 4)
	local purseRim = Theme.stroke(purse, C.Gold, 2)
	local purseZoom = Instance.new("UIScale")
	purseZoom.Parent = purse
	local rocket = Theme.icon("Icon", Icons.NewYear.Firework, at(0.03, 0.5), at(1.05, 1.05), purse, false)
	rocket.AnchorPoint = Vector2.new(0, 0.5)
	rocket.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rocket.ZIndex = 13
	local amount = Theme.text("Amount", "0", C.White, at(0.36, 0.04), at(0.6, 0.62), purse, {
		align = Enum.TextXAlignment.Left,
		strokeThickness = 2.6,
		zIndex = 13,
	})
	local nextOne = Theme.text("Next", "", C.GoldLight, at(0.36, 0.62), at(0.6, 0.32), purse, {
		align = Enum.TextXAlignment.Left,
		strokeThickness = 1.4,
		zIndex = 13,
	})
	local more = MoreKit.button("More", "GET MORE", at(0.248, 0.09), at(0.16, 0.1), page, "Green", 12)
	more.root.Activated:Connect(function()
		panels.packs()
	end)

	-- Top right: how long the event runs, and what can be in one.
	local ends = MoreKit.frame("Ends", at(0.76, 0.09), at(0.215, 0.062), page, 12)
	ends.BackgroundColor3 = C.Ink
	ends.BackgroundTransparency = 0.12
	Theme.corner(ends, 4)
	local clock =
		Theme.text("Clock", "", C.White, at(0.05, 0.08), at(0.9, 0.84), ends, { strokeThickness = 1.6, zIndex = 13 })
	local prizes = MoreKit.button("Prizes", "PRIZES", at(0.76, 0.165), at(0.215, 0.09), page, "Cobalt", 12)

	-- Along the bottom, over the crowd: how many at once, SHOOT, and what they pay.
	local bar = MoreKit.frame("Bar", at(0, 0.79), at(1, 0.21), page, 12)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = C.Ink
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.35),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	fade.Parent = bar
	local function heading(text: string, x: number)
		Theme.text("Heading", text, C.OffWhite, at(x, 0.1), at(0.3, 0.22), bar, { strokeThickness = 1.6, zIndex = 13 })
	end
	heading("FIREWORKS PER SHOT", 0.022)
	heading("YOUR REWARD", 0.678)
	local countButtons: { [number]: Theme.ArcadeButton } = {}
	for index, shots in NewYearConfig.SHOTS do
		local x = 0.022 + (index - 1) * 0.102
		countButtons[shots] = MoreKit.button(`Shots{shots}`, `{shots}`, at(x, 0.36), at(0.096, 0.5), bar, "Cobalt", 13)
	end
	local shoot = MoreKit.button("Shoot", "SHOOT!", at(0.5, 0.52), at(0.31, 0.84), bar, "Green", 14)
	shoot.root.AnchorPoint = Vector2.new(0.5, 0.5)
	local shootZoom = Instance.new("UIScale")
	shootZoom.Parent = shoot.root
	local rewardButtons: { [RewardId]: Theme.ArcadeButton } = {}
	for index, id in NewYearConfig.REWARDS do
		local x = 0.678 + (index - 1) * 0.102
		local made = MoreKit.button(id, NewYearConfig.NAME[id], at(x, 0.36), at(0.096, 0.5), bar, "Cobalt", 13)
		-- The picture over its name.
		local icon = Theme.icon("Icon", EventPanels.REWARD_ICONS[id], at(0.5, 0.3), at(0.56, 0.56), made.face, false)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.ZIndex = 4
		made.label.Position = at(0.06, 0.52)
		made.label.Size = at(0.88, 0.32)
		if id == "emblemTokens" then
			made.setText("EMBLEMS")
		end
		rewardButtons[id] = made
	end

	-- What the last shots won together, over SHOOT; and the word on how it works until the first one.
	local tally = Theme.text(
		"Tally",
		"",
		C.GoldLight,
		at(0.25, 0.565),
		at(0.5, 0.095),
		page,
		{ strokeThickness = 3, zIndex = 13 }
	)
	local tallyZoom = Instance.new("UIScale")
	tallyZoom.Parent = tally
	local hint = Theme.text(
		"Hint",
		"TAP THE SKY!",
		C.White,
		at(0.25, 0.4),
		at(0.5, 0.11),
		page,
		{ strokeThickness = 3, zIndex = 10 }
	)
	local hintZoom = Instance.new("UIScale")
	hintZoom.Parent = hint

	local view: View? = nil
	local restricted = false
	local count = NewYearConfig.SHOTS[1]
	local shown, elapsed = false, 0
	-- Shots the server hasn't answered, by their number, and how many fireworks they are.
	local waiting: { [number]: Volley } = {}
	local owed, lastId = 0, 0
	local shotAt = 0
	-- While the finger is down: since when, and where in the sky (nil for SHOOT).
	local heldAt: number? = nil
	local heldPlace: Vector2? = nil
	-- What lucky fireworks held and hasn't been shown. Nothing is shot meanwhile.
	local lucky: { Moments.Special } = {}
	local tallySum, tallyAt, tallyReward = 0, -math.huge, NewYearConfig.REWARDS[1]
	local paintAt = 0

	-- The fireworks there are now, and the seconds to the next one (0: no more come).
	local function have(): (number, number)
		local own = view
		if own == nil then
			return 0, 0
		end
		local now = workspace:GetServerTimeNow()
		local free, since = own.free, own.at
		if own.entered then
			free, since = NewYearConfig.refill(free, since, now)
		end
		local left = math.max(0, free + own.bought - owed)
		if free >= NewYearConfig.FULL then
			return left, 0
		end
		return left, math.clamp(math.ceil(since + NewYearConfig.EVERY - now), 1, NewYearConfig.EVERY)
	end

	local function paint()
		local left, wait = have()
		amount.Text = Theme.withCommas(left)
		nextOne.Text = if wait > 0 then `+1 IN {wait}S` else "FULL"
		purseRim.Color = if left > 0 then C.Gold else C.Crimson
		clock.Text = `ENDS IN {EventClock.short(EventClock.left(NewYearConfig.EVENT))}`
		shoot.setPalette(MoreKit.PALETTES[if left > 0 then "Green" else "Slate"])
		shoot.setText(if left > 0 then "SHOOT!" else `NEXT IN {wait}S`)
		more.root.Visible = not restricted
	end
	local function paintPicks()
		for shots, button in countButtons do
			button.setPalette(MoreKit.PALETTES[if shots == count then "Gold" else "Cobalt"])
		end
		local own = view
		for id, button in rewardButtons do
			button.setPalette(MoreKit.PALETTES[if own and own.reward == id then "Gold" else "Cobalt"])
		end
	end

	local function punch(zoom: UIScale, size: number)
		zoom.Scale = size
		TweenService:Create(zoom, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local function toast(text: string, tint: Color3)
		sky.say(Vector2.new(0.5, 0.6), text, nil, tint, 0.075)
	end

	local function won(slot: Slot, place: Vector2, crowd: number)
		if slot.amount <= 0 then
			return
		end
		local now = os.clock()
		if now - tallyAt > TALLY_TIME or tallyReward ~= slot.reward then
			tallySum = 0
		end
		tallySum += slot.amount
		tallyAt, tallyReward = now, slot.reward
		tally.Text = `+{Theme.withCommas(tallySum)} {NewYearConfig.NAME[slot.reward]}`
		punch(tallyZoom, if slot.size > 1 then 1.3 else 1.12)
		if slot.size > 1 then
			SoundPlayer.play(if slot.size > 2 then "prog_gems_clink" else "battle_loot_pop")
		end
		-- With a whole barrage in the sky only the bigger ones say what they were.
		if crowd <= 10 or slot.size > 1 then
			local tint = if slot.size > 2 then C.GoldLight elseif slot.size == 2 then C.CyanLight else C.White
			local text = `+{Theme.withCommas(slot.amount)}`
			sky.say(place, text, EventPanels.REWARD_ICONS[slot.reward], tint, 0.05 + 0.014 * slot.size)
		end
	end

	local function playLucky()
		local specials = lucky
		lucky = {}
		if #specials > 0 then
			heldAt = nil
			Moments.play(callbacks.layer, specials, callbacks.showHero, function() end)
		end
	end

	-- Sends the shot off, and its rockets up: to `place`, or all over the sky.
	local function fire(place: Vector2?)
		local now = os.clock()
		if #lucky > 0 or now - shotAt < TAP_EVERY then
			return
		end
		local left, wait = have()
		if left < 1 then
			if heldAt == nil or now - shotAt > 1 then
				shotAt = now
				SoundPlayer.play("ui_error")
				punch(purseZoom, 1.12)
				toast(`NEXT FIREWORK IN {wait}S`, C.CrimsonLight)
			end
			heldAt = nil
			return
		end
		shotAt = now
		lastId += 1
		local id = lastId
		local number = math.min(count, left)
		local each = math.ceil(number / ROCKETS)
		local volley: Volley = { count = number, each = each, slots = {} }
		local rockets = math.ceil(number / each)
		waiting[id] = volley
		owed += number
		remote:FireServer("Shoot", count, id)
		hint.Visible = false
		punch(shootZoom, 0.93)
		SoundPlayer.play("atk_throw_heavy", { volume = 0.4, pitch = 1.2 })
		-- Side by side over the whole sky, in any order.
		local lanes = table.create(rockets, 0)
		for index = 1, rockets do
			lanes[index] = 0.08 + 0.84 * (index - 0.5) / rockets
		end
		rng:Shuffle(lanes)
		for index = 1, rockets do
			local slot: Slot = {
				rocket = nil,
				show = nil,
				size = 1,
				amount = 0,
				reward = NewYearConfig.REWARDS[1],
				special = false,
			}
			local to = Vector2.new(
				if rockets == 1 then rng:NextNumber(0.16, 0.84) else lanes[index],
				rng:NextNumber(0.13, 0.46)
			)
			-- The first one goes where the tap was.
			if place and index == 1 then
				to = place
			end
			table.insert(volley.slots, slot)
			slot.rocket = sky.launch(to, (index - 1) * STAGGER, function()
				return slot.show
			end, function(burstAt: Vector2)
				won(slot, burstAt, rockets)
				if slot.special then
					SoundPlayer.play("summon_burst_mythic", { force = true })
					task.delay(AFTER_LUCKY, playLucky)
				end
			end)
		end
		task.delay(GIVE_UP, function()
			if waiting[id] then
				waiting[id] = nil
				owed -= number
			end
		end)
		paint()
	end

	local function answered(shot: Shot?, id: number, new: View?)
		local volley = waiting[id]
		if volley then
			waiting[id] = nil
			owed -= volley.count
		end
		if new then
			view = new
		end
		if shot == nil then
			return
		end
		if volley and shown then
			local holds: { [number]: boolean } = {}
			for _, special in shot.specials do
				holds[special.index] = true
			end
			for index, size in shot.sizes do
				local slot = volley.slots[math.min(math.ceil(index / volley.each), #volley.slots)]
				slot.size = math.max(slot.size, size)
				slot.reward = shot.reward
				if holds[index] then
					slot.special = true
				else
					slot.amount += NewYearConfig.AMOUNT[shot.reward] * NewYearConfig.SIZES[size].times
				end
			end
			local led = false
			for _, slot in volley.slots do
				-- One rocket is the lucky one, also in the rare case that there were two.
				slot.special = slot.special and not led
				led = led or slot.special
				slot.show = showOf(slot.size, slot.special, #volley.slots)
				if slot.special and slot.rocket then
					sky.makeSpecial(slot.rocket)
					SoundPlayer.play("summon_incoming_alert", { force = true })
				end
			end
		end
		for _, special in shot.specials do
			table.insert(lucky, special)
		end
		if #shot.specials > 0 and not (volley and shown) then
			playLucky()
		end
	end

	remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
		if kind == "Shot" and typeof(a) == "table" then
			answered(a, tonumber(b) or 0, c)
		elseif kind == "Refused" then
			answered(nil, tonumber(b) or 0, nil)
			if shown and typeof(a) == "string" then
				SoundPlayer.play("ui_error")
				toast(a, C.CrimsonLight)
			end
		end
	end)

	-- Where in the sky a tap was: never behind the roofs or half outside.
	local function placeOf(input: InputObject): Vector2
		local size = page.AbsoluteSize
		local spot = Vector2.new(input.Position.X, input.Position.Y) - page.AbsolutePosition
		return Vector2.new(math.clamp(spot.X / size.X, 0.08, 0.92), math.clamp(spot.Y / size.Y, 0.12, 0.5))
	end
	local function pressed(input: InputObject): boolean
		local kind = input.UserInputType
		return kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch
	end
	sky.tap.InputBegan:Connect(function(input: InputObject)
		if pressed(input) then
			local place = placeOf(input)
			heldAt, heldPlace = os.clock(), place
			fire(place)
		end
	end)
	sky.tap.InputChanged:Connect(function(input: InputObject)
		if heldAt and heldPlace then
			heldPlace = placeOf(input)
		end
	end)
	shoot.root.InputBegan:Connect(function(input: InputObject)
		if pressed(input) then
			heldAt, heldPlace = os.clock(), nil
			fire(nil)
		end
	end)
	-- A gamepad's button, which has no press of its own.
	shoot.root.Activated:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Gamepad1 then
			fire(nil)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if heldAt and pressed(input) then
			heldAt, heldPlace = nil, nil
		end
	end)

	for shots, button in countButtons do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			count = shots
			paintPicks()
		end)
	end
	pickReward = function(id: RewardId)
		local own = view
		if own and own.reward ~= id then
			own.reward = id
			remote:FireServer("Pick", id)
			paintPicks()
		end
	end
	for id, button in rewardButtons do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			pickReward(id)
		end)
	end
	prizes.root.Activated:Connect(function()
		local own = view
		panels.prizes(if own then own.reward else NewYearConfig.REWARDS[1])
	end)
	paintPicks()

	return {
		show = function()
			shown = true
			page.Visible = true
			hint.Visible = true
			sky.preload()
			remote:FireServer("Enter")
			paint()
		end,
		hide = function()
			if not shown then
				return
			end
			shown = false
			page.Visible = false
			heldAt = nil
			tally.Text = ""
			panels.close()
			sky.clear()
			-- A lucky rocket was still on its way.
			playLucky()
		end,
		step = function(dt: number)
			elapsed += dt
			sky.step(math.min(dt, 0.1))
			panels.step(dt)
			local since = heldAt
			if since and os.clock() - since > HOLD_AFTER and os.clock() - shotAt >= HOLD_EVERY[count] then
				local near = heldPlace
				fire(
					if near
						then Vector2.new(
							math.clamp(near.X + rng:NextNumber(-0.08, 0.08), 0.06, 0.94),
							math.clamp(near.Y + rng:NextNumber(-0.07, 0.07), 0.1, 0.52)
						)
						else nil
				)
			end
			hintZoom.Scale = 1 + 0.05 * math.sin(elapsed * 4)
			local over = os.clock() - tallyAt - TALLY_TIME
			tally.TextTransparency = math.clamp(over / 0.4, 0, 1)
			local stroke = tally:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = tally.TextTransparency
			end
			if elapsed >= paintAt then
				paintAt = elapsed + 0.1
				paint()
			end
		end,
		setData = function(new: View)
			view = new
			if shown then
				paint()
			end
			paintPicks()
		end,
		setRestricted = function(is: boolean)
			restricted = is
			if is then
				panels.close()
			end
			paint()
		end,
		refused = function(why: string)
			panels.close()
			toast(why, C.CrimsonLight)
		end,
	}
end

return FireworksPage
