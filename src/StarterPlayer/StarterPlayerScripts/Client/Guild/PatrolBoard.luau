--!strict
-- CITY PATROL, in the MISSIONS room (docs/GUILDS.md): the city at night with the week's trouble spots, a card for the
-- place that's picked, and under the map the way to new places and the heroes who can go, or the street the crew is on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildPatrols = require(ReplicatedStorage.Features.Guild.GuildPatrols)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ArenaKit = require(script.Parent.Parent.Arena.ArenaKit)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

type HeroSave = PlayerDataTypes.HeroSave

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local ART = UiIcons.Guild
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT, RIGHT = GuildKit.LEFT, GuildKit.RIGHT

-- The map picture's own pixels, its roads and the headquarters' door (tools/ui/make_guild_art.py, city_map).
local MAP_WIDE, MAP_HIGH = 256, 134
local HOME = Vector2.new(127, 86)
local MIDDLE_ROAD = 86
-- Where each place stands on its road, and which of the two roads up and down the map leads there.
local SPOTS: { [string]: { x: number, road: number, turn: number } } = {
	Tower = { x = 32, road = 50, turn = 62 },
	Museum = { x = 92, road = 50, turn = 62 },
	Lab = { x = 160, road = 50, turn = 190 },
	Bridge = { x = 228, road = 50, turn = 190 },
	Subway = { x = 30, road = 122, turn = 62 },
	Bank = { x = 88, road = 122, turn = 62 },
	Park = { x = 168, road = 122, turn = 190 },
	Harbor = { x = 228, road = 122, turn = 190 },
}
-- Between two lights of a way, in the map's pixels.
local LIGHT_GAP = 6
local CREW_MOST = 4
-- Hero tiles in the row at once.
local TILES_SHOWN = 6.6
-- Seconds before SEND and COLLECT can be pressed again.
local PRESS_GAP = 1

-- "Locked": the VIPs' patrol, for a player who isn't one.
type State = "Quiet" | "Trouble" | "Locked" | "Done" | "Out" | "Back"

type Pin = {
	marker: ImageLabel,
	scale: UIScale,
	face: ImageLabel,
	word: TextLabel,
	vip: ImageLabel,
	check: ImageLabel,
	sign: Frame,
	signEdge: UIStroke,
	signText: TextLabel,
	lights: { Frame },
}

type Tile = {
	root: Frame,
	show: (heroId: string, hero: HeroSave) -> (),
	pick: (picked: boolean, fits: boolean) -> (),
	heroId: string?,
}

export type Board = {
	frame: Frame,
	update: () -> (),
	clock: () -> (),
	animate: (elapsed: number) -> (),
	opened: () -> (),
}

local PatrolBoard = {}

local ROLE_NAMES: { [string]: string } = {
	Tank = "TANK",
	Fighter = "FIGHTER",
	Range = "RANGED HERO",
	Support = "SUPPORT",
}

local function wantText(want: GuildPatrols.Want): string
	if want.kind == "Level" then
		return `EVERYONE LEVEL {want.count}+`
	elseif want.kind == "Origin" then
		return `{want.count} {string.upper(want.name)} HERO{if want.count == 1 then "" else "ES"}`
	end
	local name = ROLE_NAMES[want.name] or string.upper(want.name)
	return if want.count == 1
		then `1 {name}`
		elseif want.name == "Range" then `{want.count} RANGED HEROES`
		else `{want.count} {name}S`
end

local function wantIcon(want: GuildPatrols.Want): string
	return if want.kind == "Role"
		then UiIcons.Roles[want.name]
		elseif want.kind == "Origin" then UiIcons.Origins[want.name]
		else UiIcons.Star
end

local function hoursText(hours: number): string
	return `{hours} HOUR{if hours == 1 then "" else "S"}`
end

function PatrolBoard.create(page: Frame, context: GuildKit.Context): Board
	local frame = MoreKit.frame("Patrol", at(0, 0), at(1, 1), page, 5)
	local countSign = GuildTheme.sign(at(0.755, 0.03), at(0.165, 0.085), frame, 8, LOOK.Soft)
	local countText = text(countSign, "Count", "", LOOK.Gold, 0.08, 0.2, 0.84, 0.58)

	local picked: string? = nil
	local crew: { string } = {}
	local pressedAt = 0
	local shownWeek, shownBoard, shownBack = 0, 0, 0
	local update: () -> ()

	-- The week's trouble, worked out once a board.
	local offersKey = ""
	local offers: { [string]: GuildPatrols.Offer } = {}
	local function offerAt(placeId: string, week: number, board: number): GuildPatrols.Offer?
		local key = `{week} {board}`
		if key ~= offersKey then
			offersKey, offers = key, GuildPatrols.offers(week, board)
		end
		return offers[placeId]
	end
	local function stateOf(placeId: string): (State, PlayerDataTypes.GuildPatrol?, GuildPatrols.Offer?)
		local view = context.view
		if view == nil then
			return "Quiet", nil, nil
		end
		local now = context.now()
		local patrol = GuildPatrols.at(view.guild.patrols, placeId)
		if patrol then
			return if GuildPatrols.back(patrol, now) then "Back" else "Out", patrol, nil
		end
		local week = GuildRules.clock(now).week
		local offer = offerAt(placeId, week, (GuildPatrols.board(view.guild, week)))
		if offer == nil then
			return "Quiet", nil, nil
		elseif GuildPatrols.done(view.guild, placeId, week) then
			return "Done", nil, offer
		elseif GuildPatrols.forVips(offer.tier) and not GuildPatrols.isVip(view) then
			return "Locked", nil, offer
		end
		return "Trouble", nil, offer
	end
	local function pick(placeId: string)
		if picked ~= placeId then
			picked = placeId
			crew = {}
			update()
		end
	end

	-- The map ------------------------------------------------------------------------------------------------------

	local mapCard = GuildTheme.card("Map", at(0.035, 0.135), at(0.605, 0.5), frame, 6)
	local map =
		GuildTheme.picture("City", ART.CityMap, at(0.008, 0.015), at(0.984, 0.97), mapCard, 6, Enum.ScaleType.Stretch)
	local function onMap(x: number, y: number): UDim2
		return at(x / MAP_WIDE, y / MAP_HIGH)
	end

	-- The way to a place: lights along the roads, from the headquarters' door.
	local function way(name: string, spot: { x: number, road: number, turn: number }): { Frame }
		local corners = {
			HOME,
			Vector2.new(spot.turn, MIDDLE_ROAD),
			Vector2.new(spot.turn, spot.road),
			Vector2.new(spot.x, spot.road),
		}
		local lights: { Frame } = {}
		local left = LIGHT_GAP
		for index = 2, #corners do
			local from, to = corners[index - 1], corners[index]
			local length = (to - from).Magnitude
			while left <= length do
				local spotAt = from:Lerp(to, left / length)
				local light = MoreKit.frame(`{name}Light`, onMap(spotAt.X, spotAt.Y), onMap(2.6, 2.6), map, 8)
				light.AnchorPoint = Vector2.new(0.5, 0.5)
				light.BackgroundTransparency = 0
				light.Visible = false
				table.insert(lights, light)
				left += LIGHT_GAP
			end
			left -= length
		end
		return lights
	end

	local pins: { [string]: Pin } = {}
	for _, place in GuildConfig.PLACES do
		local spot = SPOTS[place.id]
		if spot then
			local base = spot.road - 4
			local marker = GuildTheme.picture("Pin", ART.Pin, onMap(spot.x, base - 21), onMap(22, 25.4), map, 12)
			marker.AnchorPoint = Vector2.new(0.5, 1)
			local scale = Instance.new("UIScale")
			scale.Parent = marker
			local face = MenuKit.portrait("Face", at(0.13, 0.11), at(0.74, 0.62), marker, false)
			face.ZIndex = 13
			local word = text(marker, "Word", "!", C.White, 0.2, 0.12, 0.6, 0.6, nil, 13)
			local vip = GuildKit.icon(marker, "Vip", UiIcons.ShopArt.Passes.VIP, 0.5, 0.42, 0.62, 13)
			local check = GuildKit.icon(marker, "Check", UiIcons.Check, 0.5, 0.42, 0.5, 13)
			local sign = MoreKit.frame("Sign", onMap(spot.x, base + 5), onMap(48, 11), map, 11)
			sign.AnchorPoint = Vector2.new(0.5, 0)
			sign.BackgroundTransparency = 0
			sign.BackgroundColor3 = LOOK.Pit
			SuperheroTheme.corner(sign, 3)
			local signEdge = SuperheroTheme.stroke(sign, C.Ink, 2)
			local signText = text(sign, "Text", "", C.White, 0.05, 0.12, 0.9, 0.76, nil, 12)
			local lights = way(place.id, spot)
			local tap = GuildKit.veil(map, 14, function()
				pick(place.id)
			end)
			tap.Name = `{place.id}Tap`
			tap.AnchorPoint = Vector2.new(0.5, 1)
			tap.Position, tap.Size = onMap(spot.x, base + 1), onMap(46, 40)
			pins[place.id] = {
				marker = marker,
				scale = scale,
				face = face,
				word = word,
				vip = vip,
				check = check,
				sign = sign,
				signEdge = signEdge,
				signText = signText,
				lights = lights,
			}
		end
	end

	local COLORS: { [string]: Color3 } = {
		Trouble = C.CrimsonLight,
		Locked = LOOK.Gold,
		Out = C.CyanLight,
		Back = C.EmeraldLight,
		Done = C.SlateLight,
	}
	local function showPins()
		local view = context.view
		if view == nil then
			return
		end
		local now = context.now()
		for placeId, pin in pins do
			local state, patrol, offer = stateOf(placeId)
			local chosen = picked == placeId
			pin.marker.Visible = state ~= "Quiet"
			-- The VIPs' has a pin of its own, whoever looks.
			local vip = offer ~= nil and state ~= "Done" and GuildPatrols.forVips(offer.tier)
			pin.marker.ImageColor3 = if vip then LOOK.Gold else COLORS[state] or C.White
			pin.word.Visible = state == "Trouble" and not vip
			pin.vip.Visible = vip
			pin.check.Visible = state == "Done"
			pin.face.Visible = patrol ~= nil
			local leader = if patrol then patrol.heroes[1] else nil
			if leader then
				local hero = view.heroes[leader]
				local art = HeroArt.of(leader, hero and hero.ascended, if hero then hero.skin else nil)
				pin.face.Image = if art then art.icon.image else ""
			end
			pin.sign.Visible = state == "Trouble" or state == "Locked" or patrol ~= nil or chosen
			pin.signText.Text = if state == "Back"
				then "BACK!"
				elseif patrol then GuildKit.time(patrol.ends - now)
				elseif offer and state ~= "Done" then hoursText(GuildConfig.PATROLS[offer.tier].hours)
				else "QUIET"
			pin.signText.TextColor3 = if state == "Back" then C.EmeraldLight elseif chosen then LOOK.Gold else C.White
			pin.signEdge.Color = if chosen then LOOK.Gold else C.Ink

			-- The way there: walked so far, or where they'd go.
			local walked = 0
			if patrol then
				local whole = GuildConfig.PATROLS[patrol.tier].hours * 3600
				walked = math.clamp(1 - (patrol.ends - now) / whole, 0, 1)
			end
			for index, light in pin.lights do
				light.Visible = patrol ~= nil or (chosen and state == "Trouble")
				local lit = patrol ~= nil and index <= math.max(math.round(walked * #pin.lights), 1)
				light.BackgroundColor3 = if lit
					then (if state == "Back" then C.EmeraldLight else LOOK.Gold)
					else C.White
				light.BackgroundTransparency = if lit then 0 else 0.55
				light.ZIndex = if lit then 9 else 8
			end
		end
	end

	-- The place's card ---------------------------------------------------------------------------------------------

	local card = GuildTheme.card("Place", at(0.655, 0.135), at(0.31, 0.835), frame, 6)
	local placeName = text(card, "Name", "", LOOK.Gold, 0.05, 0.03, 0.9, 0.075)
	local trouble = text(card, "Trouble", "", LOOK.Words, 0.05, 0.112, 0.9, 0.044)
	local crewLine = text(card, "Crew", "", LOOK.Soft, 0.05, 0.185, 0.9, 0.042)
	local quietText = text(card, "Quiet", "", LOOK.Soft, 0.08, 0.4, 0.84, 0.14)
	local slots: { { root: Frame, show: (hero: PlayerDataTypes.CardHero?) -> (), plus: TextLabel } } = {}
	for index = 1, CREW_MOST do
		local tile = ArenaKit.heroTile(card, `Crew{index}`, at(0, 0.24), at(0.215, 0.2), 8)
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.Parent = tile.frame
		local plus = text(tile.frame, "Open", "+", LOOK.Soft, 0.25, 0.22, 0.5, 0.56, nil, 10)
		GuildKit.veil(tile.frame, 13, function()
			-- Taps on the crew take them out again; on an open place nothing happens.
			if crew[index] then
				table.remove(crew, index)
				update()
			end
		end)
		slots[index] = { root = tile.frame, show = tile.show, plus = plus }
	end
	local wantRows: { { root: Frame, icon: ImageLabel, label: TextLabel, check: ImageLabel, extra: TextLabel } } = {}
	for index = 1, 2 do
		local row = GuildTheme.pit(`Want{index}`, at(0.05, 0.42 + (index - 1) * 0.082), at(0.9, 0.072), card, 8)
		wantRows[index] = {
			root = row,
			icon = GuildKit.icon(row, "Icon", "", 0.07, 0.5, 0.82, 9),
			label = text(row, "Text", "", C.White, 0.14, 0.2, 0.56, 0.6, LEFT, 9),
			check = GuildKit.icon(row, "Check", UiIcons.Check, 0.93, 0.5, 0.74, 9),
			extra = text(row, "Extra", `+{GuildConfig.PATROL_WANT}% LOOT`, LOOK.Soft, 0.71, 0.24, 0.26, 0.52, RIGHT, 9),
		}
	end
	local lootLine = text(card, "Loot", "", C.White, 0.05, 0.605, 0.9, 0.046)
	local lootStrip: Frame? = nil
	local lootShown = ""
	local xpLine = text(card, "Xp", "", C.CyanLight, 0.05, 0.795, 0.9, 0.042)
	local action = MoreKit.button("Action", "", at(0.05, 0.86), at(0.9, 0.11), card, "Green", 10)
	local onAction = function() end
	action.root.Activated:Connect(function()
		onAction()
	end)
	local function setAction(label: string, color: MoreKit.ButtonColor, onPress: () -> ())
		action.setText(label)
		action.setPalette(MoreKit.PALETTES[color])
		onAction = onPress
	end
	-- Sends something once: a second tap before the answer is dropped.
	local function press(name: string, placeId: string, extra: any?)
		if os.clock() - pressedAt >= PRESS_GAP then
			pressedAt = os.clock()
			SoundPlayer.play("ui_click")
			context.send(name, placeId, extra)
		end
	end
	local function refuse(why: string)
		SoundPlayer.play("ui_error")
		context.toast(why, false)
	end

	local function showLoot(placeId: string, tier: number, share: number)
		local valor = GuildConfig.PATROLS[tier].valor
		local bonus = if context.view then GuildClaims.bonus(context.view.guild, valor) else 0
		local key = `{placeId} {tier} {share} {bonus}`
		if key == lootShown and lootStrip then
			lootStrip.Visible = true
			return
		end
		lootShown = key
		if lootStrip then
			lootStrip:Destroy()
		end
		local prize = GuildPatrols.prize(placeId, tier, share)
		local parts = GuildKit.prizeParts(prize, valor, bonus)
		lootStrip = GuildKit.prizeStrip(card, parts, at(0.05, 0.665), at(0.9, 0.12), 9, true)
	end

	local function slotsHere(): (number, number?)
		local guild = context.guild
		return GuildPatrols.slots(if guild then (GuildRules.level(guild.xp)) else 1)
	end
	local function newTrouble(): string
		return GuildKit.time(RewardsConfig.secondsToNextWeek(context.now()))
	end

	local function showCard()
		local view = context.view
		local place = GuildPatrols.place(picked)
		if view == nil or place == nil then
			return
		end
		local state, patrol, offer = stateOf(place.id)
		local tier = if patrol then patrol.tier elseif offer then offer.tier else 1
		local kind = GuildConfig.PATROLS[tier]
		local open, locked = state == "Trouble", state == "Locked"
		local vip = GuildPatrols.forVips(tier)
		local quiet = state == "Quiet" or state == "Done"
		placeName.Text = place.name
		trouble.Text = if quiet then "ALL QUIET" else place.trouble
		trouble.TextColor3 = if open or locked then C.CrimsonLight else LOOK.Words

		local heroes = if patrol then patrol.heroes else crew
		local size = if patrol then #patrol.heroes else kind.heroes
		local left = 0.5 - (size * 0.225 - 0.01) / 2
		for index, slot in slots do
			slot.root.Visible = not quiet and index <= size
			slot.root.Position = at(left + (index - 1) * 0.225, 0.24)
			local heroId = heroes[index]
			local hero = if heroId then view.heroes[heroId] else nil
			slot.plus.Visible = hero == nil
			slot.show(if hero
				then {
					heroId = heroId,
					level = hero.level,
					grade = hero.grade,
					ascended = hero.ascended,
					skin = hero.skin,
				} :: any
				else nil)
		end
		crewLine.Visible = not quiet
		crewLine.TextColor3 = if vip then LOOK.Gold else LOOK.Soft
		crewLine.Text = if open or locked
			then `{if vip then "VIP PATROL: " else ""}{size} HEROES, {hoursText(kind.hours)}`
			elseif state == "Back" then "YOUR PATROL IS BACK"
			elseif patrol then `BACK IN {GuildKit.time(patrol.ends - context.now())}`
			else ""

		local share = if patrol
			then patrol.share
			elseif locked then 100
			elseif offer then GuildPatrols.share(offer, crew, view.heroes)
			else 0
		for index, row in wantRows do
			local want = if offer and not quiet then offer.wants[index] else nil
			row.root.Visible = want ~= nil
			if want then
				local met = GuildPatrols.met(want, crew, size, view.heroes)
				row.icon.Image = wantIcon(want)
				row.label.Text = wantText(want)
				row.label.TextColor3 = if met then C.EmeraldLight else C.White
				row.check.Visible, row.extra.Visible = met, not met and not locked
			end
		end
		lootLine.Visible, xpLine.Visible = not quiet, not quiet
		lootLine.Text = if share >= 100
			then (if locked then "THE LOOT" else "ALL OF THE LOOT")
			elseif open then `{share}% OF THE LOOT`
			else `THEY BRING {share}% OF THE LOOT`
		lootLine.TextColor3 = if share >= 100 then C.EmeraldLight else LOOK.Gold
		xpLine.Text = `EACH HERO GETS {SuperheroTheme.withCommas(kind.heroXp)} XP`
		if not quiet then
			showLoot(place.id, tier, share)
		elseif lootStrip then
			lootStrip.Visible = false
		end
		quietText.Visible = quiet
		quietText.Text =
			`{if state == "Done" then "YOUR PATROL WAS HERE THIS WEEK." else "NO TROUBLE HERE THIS WEEK."}\nNEW PLACES IN {newTrouble()}`
		action.root.Visible = not quiet

		if state == "Back" then
			setAction("COLLECT", "Green", function()
				press("Collect", place.id)
			end)
		elseif patrol then
			setAction("CALL THEM BACK", "Red", function()
				SoundPlayer.play("ui_click")
				context.ask({
					title = "CALL BACK",
					text = "THEY COME HOME NOW, WITHOUT ANY LOOT.",
					yes = "CALL BACK",
					danger = true,
					onYes = function()
						context.send("Recall", place.id)
					end,
				})
			end)
		elseif locked then
			setAction("GET VIP", "Purple", function()
				SoundPlayer.play("ui_click")
				context.buyVip()
			end)
		elseif open then
			local most, nextLevel = slotsHere()
			local missing = size - #crew
			local out = GuildPatrols.out(view.guild.patrols, vip)
			if vip and out > 0 then
				setAction("YOUR VIP PATROL IS OUT", "Slate", function()
					refuse("COLLECT IT OR WAIT UNTIL IT'S BACK")
				end)
			elseif not vip and out >= most then
				setAction("ALL PATROLS ARE OUT", "Slate", function()
					refuse(
						if nextLevel
							then `GUILD LEVEL {nextLevel} LETS YOU SEND ONE MORE`
							else "COLLECT ONE OR WAIT UNTIL IT'S BACK"
					)
				end)
			elseif missing > 0 then
				setAction(
					`PICK {missing} {if #crew > 0 then "MORE " else ""}HERO{if missing == 1 then "" else "ES"}`,
					"Slate",
					function()
						refuse(`THIS PATROL TAKES {size} HEROES`)
					end
				)
			else
				setAction("SEND THEM", "Green", function()
					press("Patrol", place.id, table.clone(crew))
				end)
			end
		end
	end

	-- Under the map: until when these places are, and new ones before that ---------------------------------------------

	local bar = GuildTheme.card("Board", at(0.035, 0.645), at(0.605, 0.082), frame, 6)
	local barText = text(bar, "Text", "", LOOK.Words, 0.03, 0.27, 0.5, 0.46, LEFT, 8)
	local again = MoreKit.button("Refresh", "", at(0.56, 0.1), at(0.425, 0.8), bar, "Blue", 10)
	again.root.Activated:Connect(function()
		local view = context.view
		if view == nil then
			return
		end
		local week = GuildRules.clock(context.now()).week
		local board, left = GuildPatrols.board(view.guild, week)
		if left < 1 then
			refuse(`NEW PLACES IN {newTrouble()}`)
			return
		end
		-- The patrols they'd give up.
		local unsent = 0
		for _, place in GuildConfig.PLACES do
			local offer = offerAt(place.id, week, board)
			local theirs = offer and (not GuildPatrols.forVips(offer.tier) or GuildPatrols.isVip(view))
			unsent += if theirs and not GuildPatrols.done(view.guild, place.id, week) then 1 else 0
		end
		SoundPlayer.play("ui_click")
		context.ask({
			title = "NEW PLACES",
			text = if unsent > 0
				then `YOU HAVEN'T SENT {unsent} PATROL{if unsent == 1 then "" else "S"} YET. NEW ONES TAKE THEIR PLACE!`
				else "ALL PATROLS CAN GO AGAIN, IN NEW PLACES. PATROLS THAT ARE OUT STAY OUT.",
			yes = "REFRESH",
			danger = unsent > 0,
			onYes = function()
				context.send("NewBoard")
			end,
		})
	end)
	local function showBar()
		local view = context.view
		if view == nil then
			return
		end
		local _, left = GuildPatrols.board(view.guild, GuildRules.clock(context.now()).week)
		barText.Text = `NEW PLACES IN {newTrouble()}`
		again.setText(if left > 0 then `REFRESH ({left} FREE)` else "REFRESH USED")
		again.setPalette(MoreKit.PALETTES[if left > 0 then "Blue" else "Slate"])
	end

	-- Under that: who can go, or the crew on its street ---------------------------------------------------------------

	local strip = GuildTheme.card("Strip", at(0.035, 0.737), at(0.605, 0.233), frame, 6)
	local tray = MoreKit.frame("Tray", at(0, 0), at(1, 1), strip, 7)
	text(tray, "Title", "WHO GOES?", LOOK.Gold, 0.02, 0.07, 0.24, 0.16, LEFT)
	text(tray, "Free", "THEY CAN STILL FIGHT", LOOK.Soft, 0.27, 0.09, 0.38, 0.12, LEFT)
	local auto = MoreKit.button("Auto", "AUTO PICK", at(0.71, 0.05), at(0.27, 0.21), tray, "Blue", 10)
	local nobody = text(tray, "Nobody", "NOBODY IS FREE. RECRUIT MORE HEROES", LOOK.Soft, 0.1, 0.5, 0.8, 0.18)
	local row = Instance.new("ScrollingFrame")
	row.Name = "Heroes"
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Position, row.Size = at(0.015, 0.31), at(0.97, 0.64)
	row.ScrollingDirection = Enum.ScrollingDirection.X
	row.ScrollBarThickness = 4
	row.ScrollBarImageColor3 = LOOK.Gold
	row.ZIndex = 8
	row.Parent = tray
	local tiles: { Tile } = {}

	local function offerHere(): GuildPatrols.Offer?
		local state, _, offer = stateOf(picked or "")
		return if state == "Trouble" then offer else nil
	end
	local function toggle(heroId: string)
		local offer = offerHere()
		if offer == nil then
			return
		end
		local place = table.find(crew, heroId)
		if place then
			table.remove(crew, place)
		elseif #crew >= GuildConfig.PATROLS[offer.tier].heroes then
			refuse("THE PATROL IS FULL. TAP A HERO TO TAKE THEM OUT")
			return
		else
			table.insert(crew, heroId)
			SoundPlayer.play("ui_drag_drop")
		end
		update()
	end
	local function newTile(index: number): Tile
		local tile = ArenaKit.heroTile(row, `Hero{index}`, at(0, 0.03), at(1, 0.86), 8)
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.DominantAxis = Enum.DominantAxis.Height
		square.Parent = tile.frame
		local edge = SuperheroTheme.stroke(tile.frame, LOOK.Gold, 3)
		local shade = MoreKit.frame("Shade", at(0, 0), at(1, 1), tile.frame, 12)
		shade.BackgroundColor3, shade.BackgroundTransparency = C.Ink, 0.5
		local fit = GuildKit.icon(tile.frame, "Fits", UiIcons.Check, 0.86, 0.14, 0.32, 13)
		local made: Tile
		made = {
			root = tile.frame,
			heroId = nil,
			show = function(heroId: string, hero: HeroSave)
				made.heroId = heroId
				tile.show({
					heroId = heroId,
					level = hero.level,
					grade = hero.grade,
					ascended = hero.ascended,
					skin = hero.skin,
				} :: any)
			end,
			pick = function(on: boolean, fits: boolean)
				edge.Enabled, shade.Visible = on, on
				fit.Visible = fits
			end,
		}
		GuildKit.veil(tile.frame, 14, function()
			if made.heroId then
				toggle(made.heroId)
			end
		end)
		return made
	end
	auto.root.Activated:Connect(function()
		local offer, view = offerHere(), context.view
		if offer and view then
			SoundPlayer.play("prog_auto_best")
			crew = GuildPatrols.pick(offer, view, context.now())
			update()
		end
	end)

	local streetView = MoreKit.frame("Street", at(0.008, 0.035), at(0.984, 0.93), strip, 6)
	streetView.ClipsDescendants = true
	GuildTheme.picture("Houses", ART.Street, at(0, 0), at(1, 1), streetView, 6, Enum.ScaleType.Crop)
	local walkers: { GuildKit.Figure } = {}
	for index = 1, CREW_MOST do
		walkers[index] = GuildKit.figure(streetView, 0.5, 0.87, 0.135, 8, false, index * 0.31)
	end
	local streetText = text(streetView, "Text", "", C.White, 0.25, 0.42, 0.5, 0.2, nil, 9)

	local function showStrip()
		local view = context.view
		if view == nil then
			return
		end
		local offer = offerHere()
		tray.Visible, streetView.Visible = offer ~= nil, offer == nil
		if offer == nil then
			local state, patrol = stateOf(picked or "")
			local heroes = if patrol then patrol.heroes else {}
			streetText.Text = if patrol
				then ""
				elseif state == "Locked" then "ONLY VIPS PATROL HERE"
				else "ALL QUIET IN THE STREETS"
			for index, walker in walkers do
				local heroId = heroes[index]
				local hero = if heroId then view.heroes[heroId] else nil
				-- The first one leads, on the right.
				walker.holder.Position = at(0.5 + ((#heroes + 1) / 2 - index) * 0.17, 0.87)
				walker.showHero(if hero then { heroId = heroId, ascended = hero.ascended, skin = hero.skin } else nil)
			end
			return
		end
		-- Those the place asks for come first.
		local first: { string }, rest: { string } = {}, {}
		local fitting: { [string]: boolean } = {}
		for _, heroId in GuildPatrols.spare(view, context.now()) do
			fitting[heroId] = GuildPatrols.wanted(offer, heroId, view.heroes[heroId])
			table.insert(if fitting[heroId] then first else rest, heroId)
		end
		table.move(rest, 1, #rest, #first + 1, first)
		nobody.Visible, row.Visible = #first == 0, #first > 0
		local cells = math.max(#first, TILES_SHOWN)
		row.CanvasSize = at(cells / TILES_SHOWN, 0)
		for index, heroId in first do
			local tile = tiles[index]
			if tile == nil then
				tile = newTile(index)
				tiles[index] = tile
			end
			tile.root.Visible = true
			tile.root.Position = at((index - 1) / cells, 0.03)
			tile.show(heroId, view.heroes[heroId])
			tile.pick(table.find(crew, heroId) ~= nil, fitting[heroId])
		end
		for index = #first + 1, #tiles do
			tiles[index].root.Visible = false
			tiles[index].heroId = nil
		end
	end

	-- What to look at first: a patrol that's back, then trouble, then one that's out.
	local function best(): string
		local found: { [string]: string } = {}
		for _, place in GuildConfig.PLACES do
			local state = stateOf(place.id)
			found[state] = found[state] or place.id
		end
		return found.Back or found.Trouble or found.Out or found.Done or found.Locked or GuildConfig.PLACES[1].id
	end

	function update()
		local view = context.view
		if view == nil or context.guild == nil then
			return
		end
		local now = context.now()
		local week = GuildRules.clock(now).week
		local board = GuildPatrols.board(view.guild, week)
		if week ~= shownWeek or board ~= shownBoard then
			shownWeek, shownBoard = week, board
			picked, crew = nil, {}
		end
		shownBack = GuildPatrols.waiting(view.guild.patrols, now)
		picked = picked or best()
		-- A hero who left with another patrol isn't free any more.
		for index = #crew, 1, -1 do
			local heroId = crew[index]
			if view.heroes[heroId] == nil or GuildPatrols.awayUntil(view.guild.patrols, heroId, now) then
				table.remove(crew, index)
			end
		end
		countText.Text = `PATROLS {GuildPatrols.out(view.guild.patrols, false)}/{(slotsHere())}`
		showPins()
		showBar()
		showCard()
		showStrip()
	end

	return {
		frame = frame,
		update = update,
		clock = function()
			local view = context.view
			if view == nil or context.guild == nil then
				return
			end
			local now = context.now()
			if
				GuildRules.clock(now).week ~= shownWeek
				or GuildPatrols.waiting(view.guild.patrols, now) ~= shownBack
			then
				update()
			else
				showPins()
				showBar()
				showCard()
			end
		end,
		animate = function(elapsed: number)
			-- The picked place's pin stands out, and a patrol that's back hops until it's seen to.
			local hop = math.abs(math.sin(elapsed * 4))
			for placeId, pin in pins do
				local state = stateOf(placeId)
				pin.scale.Scale = if state == "Back" then 1.05 + hop * 0.16 elseif picked == placeId then 1.16 else 1
			end
			if streetView.Visible then
				for _, walker in walkers do
					walker.animate(elapsed)
				end
			end
		end,
		opened = function()
			picked, crew = nil, {}
			row.CanvasPosition = Vector2.zero
			update()
		end,
	}
end

return PatrolBoard
