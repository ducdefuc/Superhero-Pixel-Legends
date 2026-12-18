--!strict
-- The server owns the break. Every open prompt, including a confirmation,
-- expires with that break. The preview never grants or reserves an item.
local Features = game:GetService("ReplicatedStorage").Features
local Bosses = require(Features.BossRush.BossRushDefinitions)
local Rules = require(Features.BossRush.BossRushRules)
local Kit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local GearStats = require(Features.Gear.GearStats)
local P, C = Theme.PALETTES, Theme.COLORS
local Decision = {}
type Offer = { id: number, wave: number, seconds: number, items: { Kit.Piece } }

local Icons = require(Features.UI.UiIcons)
local Sheets = require(Features.Sprites.SpriteSheets)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Celestial = require(script.Parent.CelestialTheme)
local scale = UDim2.fromScale
local total = #Bosses.BOSSES

-- The same countdown keeps running through confirmation and back.
local function nextBossBanner(body: Frame, o: Offer, tall: boolean)
	local boss = Bosses.get(o.wave + 1)
	local id = if boss then boss.id else ""
	local style = Celestial.styleFor(id)
	local banner =
		MenuKit.frame("NextBoss", C.White, scale(0.03, 0.035), scale(0.94, if tall then 0.195 else 0.31), body)
	banner.ZIndex = 21
	banner.ClipsDescendants = true
	Theme.corner(banner, 4)
	Theme.stroke(banner, style.rimTop, 1.6)
	Theme.gradient(banner, style.bgTop:Lerp(style.accent, 0.17), style.bgBottom, 0)
	local galaxy = Theme.icon("Galaxy", Celestial.galaxyIcon(id), scale(0.125, 0.5), scale(0.36, 1.9), banner)
	galaxy.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxy.ImageTransparency = 0.38
	galaxy.ZIndex = 22
	Celestial.spin(galaxy, 9)
	local sprite = Sheets.enemies[id]
	if sprite then
		local portrait = Theme.icon("Portrait", sprite.card.image, scale(0.005, 0.01), scale(0.24, 0.98), banner, false)
		portrait.ZIndex = 23
	end
	local opts = { align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 23 }
	Theme.text(
		"Rank",
		`NEXT BOSS  {o.wave + 1}/{total}`,
		style.accent,
		scale(0.255, 0.09),
		scale(0.44, 0.23),
		banner,
		opts
	)
	Theme.text(
		"Name",
		if boss then boss.name else "CELESTIAL",
		C.White,
		scale(0.255, 0.32),
		scale(0.44, 0.41),
		banner,
		opts
	)
	for i = 1, total do
		local tint = if i <= o.wave then C.Gold elseif i == o.wave + 1 then style.accent else C.Slate
		local pip = MenuKit.frame(
			"Step" .. i,
			tint,
			scale(0.255 + (i - 1) * 0.43 / total, 0.79),
			scale(0.37 / total, 0.105),
			banner
		)
		pip.ZIndex = 23
		Theme.stroke(pip, C.Ink, 1)
	end
	local timer = MenuKit.frame("Timer", C.Track, scale(0.73, 0.11), scale(0.245, 0.78), banner)
	timer.ZIndex = 23
	Theme.stroke(timer, C.Gold, 1.3)
	Theme.text(
		"Starts",
		"STARTS IN",
		C.GoldLight,
		scale(0.04, 0.07),
		scale(0.92, 0.27),
		timer,
		{ zIndex = 24, strokeThickness = 1.2 }
	)
	local clock = Theme.text("Seconds", "", C.White, scale(0.04, 0.35), scale(0.92, 0.53), timer, { zIndex = 24 })
	local fill = MenuKit.frame("TimeLeft", C.Gold, scale(0, 0.92), scale(1, 0.08), timer)
	fill.ZIndex = 24
	return function(left: number)
		clock.Text = `{math.ceil(left)}S`
		clock.TextColor3 = if left <= 3 then C.CrimsonLight else C.White
		fill.Size = scale(if o.seconds > 0 then math.clamp(left / o.seconds, 0, 1) else 0, 0.08)
		fill.BackgroundColor3 = if left <= 3 then C.Crimson else C.Gold
	end
end

local function breakView(body: Frame, modal: Theme.Modal, o: Offer, warning: string, tint: Color3)
	Celestial.dressModal(modal)
	local hasGear = #o.items > 0
	local tickClock = nextBossBanner(body, o, hasGear)
	local pile = Rules.pile(o.wave)
	local y = if hasGear then 0.26 else 0.39
	local size = scale(0.30, if hasGear then 0.15 else 0.21)
	Kit.tile(body, "Gems", scale(0.03, y), size, Icons.Gem, "GEMS", Theme.withCommas(pile.gems), C.CyanLight)
	Kit.tile(body, "Ore", scale(0.35, y), size, Icons.Ore, "ORE", tostring(pile.ore), C.SteelLight)
	Kit.tile(body, "Tokens", scale(0.67, y), size, Icons.Emblem, "TOKENS", tostring(pile.emblemTokens), C.PurpleLight)
	Theme.text(
		"Warning",
		warning,
		tint,
		scale(0.03, if hasGear then 0.425 else 0.63),
		scale(0.94, if hasGear then 0.075 else 0.105),
		body,
		{ strokeThickness = 1.4, zIndex = 22 }
	)
	if hasGear then
		Kit.list(body, o.items, 0.025, 0.505, 0.97, 0.25, 2)
	end
	return tickClock
end

local function breakSize(pieces: { Kit.Piece })
	return scale(0.64, if #pieces > 0 then 0.77 else 0.59)
end

function Decision.create(layer: Frame, request: RemoteEvent, isPaused: () -> boolean)
	local dismiss: (() -> ())? = nil
	local offer: Offer? = nil
	local pieces: { Kit.Piece } = {}
	local tickClock: ((number) -> ())? = nil
	local left = 0
	local preview = MenuKit.blankButton("ReviewGear", C.Inset, scale(0.315, 0.715), scale(0.37, 0.06), layer)
	preview.ZIndex = 2
	preview.Visible = false
	Theme.stroke(preview, Celestial.COLORS.AstralBright, 1.4)
	local icon = Theme.icon("Gear", "", scale(0.01, 0.04), scale(0.12, 0.92), preview, false)
	icon.ZIndex = 3
	local name = Theme.text(
		"Name",
		"",
		C.GoldLight,
		scale(0.14, 0.08),
		scale(0.82, 0.41),
		preview,
		{ zIndex = 3, strokeThickness = 1.3 }
	)
	local count = Theme.text(
		"Count",
		"",
		C.OffWhite,
		scale(0.14, 0.53),
		scale(0.82, 0.39),
		preview,
		{ zIndex = 3, strokeThickness = 1.2 }
	)
	local function update()
		local latest = pieces[#pieces]
		preview.Visible = latest ~= nil
		if latest then
			MenuKit.showGear(icon, latest.gearId)
			name.Text = `{string.upper(Kit.name(latest))} [{GearStats.grade(latest.quality)}]`
			count.Text = `{#pieces} PENDING  •  VIEW GEAR >`
		end
	end
	local function close()
		if dismiss then
			dismiss()
			dismiss = nil
		end
		tickClock = nil
	end
	local function finish()
		offer = nil
		close()
		update()
	end
	local function reset()
		pieces = {}
		finish()
	end
	local present: (Offer, boolean) -> ()
	preview.Activated:Connect(function()
		if offer or dismiss or #pieces == 0 then
			return
		end
		local function done()
			dismiss = nil
		end
		dismiss = Kit.dialog(layer, "PENDING GEAR", function(body, modal)
			Celestial.dressModal(modal)
			Kit.tile(
				body,
				"Pending",
				scale(0.03, 0.04),
				scale(0.94, 0.22),
				Icons.Lock,
				`{#pieces} PENDING`,
				`CLEAR ALL {total} TO KEEP`,
				C.GoldLight
			)
			Kit.list(body, pieces, 0.025, 0.30, 0.97, 0.45, 2)
		end, { { label = "BACK TO RUSH", palette = P.SpeedNormal, go = done } }, done)
	end)
	local function abandon()
		close()
		local function cancel()
			dismiss = nil
			local pending = offer
			if pending then
				present(pending, false)
			end
		end
		dismiss = Kit.dialog(layer, "ABANDON RUSH?", function(body, modal)
			local pending = offer
			if pending then
				tickClock = breakView(body, modal, pending, "LOSE ALL LOOT  •  RETRY FREE TODAY", C.CrimsonLight)
				tickClock(left)
			else
				Celestial.dressModal(modal)
				local size = scale(0.46, if #pieces > 0 then 0.22 else 0.55)
				Kit.tile(body, "Loss", scale(0.03, 0.06), size, Icons.Bag, "PILE + GEAR", "LOST", C.CrimsonLight)
				Kit.tile(body, "Retry", scale(0.51, 0.06), size, Icons.Play, "RETRY TODAY", "FREE", C.EmeraldLight)
				if #pieces > 0 then
					Kit.list(body, pieces, 0.025, 0.31, 0.97, 0.44, 2)
				end
			end
		end, {
			{ label = "STAY", palette = P.SpeedNormal, go = cancel },
			{
				label = "ABANDON",
				palette = P.Leave,
				go = function()
					reset()
					request:FireServer("LeaveStage")
				end,
			},
		}, cancel, if offer then breakSize(pieces) else scale(0.60, if #pieces > 0 then 0.69 else 0.46))
	end
	present = function(o: Offer, confirm: boolean)
		if o ~= offer then
			return
		end
		close()
		local warning: string
		local actions: { Kit.Action } = {}
		local function send(action: string)
			if offer ~= o then
				return
			end
			finish()
			request:FireServer(action, o.id)
		end
		local function back()
			present(o, false)
		end
		if confirm then
			warning = if #pieces > 0
				then "KEEP PILE  •  LOSE GEAR  •  END TODAY'S RUN"
				else "KEEP PILE AND END TODAY'S RUN?"
			table.insert(actions, { label = "KEEP FIGHTING", palette = P.SpeedNormal, go = back })
			table.insert(actions, {
				label = "CASH OUT",
				palette = P.Leave,
				go = function()
					send("BankBossRush")
				end,
			})
		else
			warning = if #pieces > 0 then `CLEAR ALL {total} TO KEEP GEAR` else "CASH OUT ENDS TODAY'S RUN"
			table.insert(actions, { label = "ABANDON", palette = P.Leave, go = abandon })
			table.insert(actions, {
				label = "CASH OUT",
				palette = P.SpeedNormal,
				go = function()
					present(o, true)
				end,
			})
			table.insert(actions, {
				label = "CONTINUE",
				palette = P.AutoOn,
				go = function()
					send("ContinueRush")
				end,
			})
		end
		local cancel = if confirm then back else abandon
		dismiss = Kit.dialog(layer, if confirm then "CASH OUT?" else "CELESTIAL RUSH", function(body, modal)
			tickClock = breakView(body, modal, o, warning, if confirm then C.CrimsonLight else C.GoldLight)
			tickClock(left)
		end, actions, cancel, breakSize(pieces))
	end
	local function show(o: Offer)
		offer = o
		pieces = o.items
		preview.Visible = false
		left = o.seconds
		present(o, false)
		task.spawn(function()
			while offer == o and left > 0 do
				if tickClock then
					tickClock(left)
				end
				local dt = task.wait(0.1)
				if offer == o and not isPaused() then
					left -= dt
				end
			end
			if offer == o then
				finish()
			end
		end)
	end
	return {
		show = show,
		reset = reset,
		finish = finish,
		abandon = abandon,
		expired = function(id: number)
			if offer and offer.id == id then
				finish()
			end
		end,
		drop = function(id: string, quality: number)
			table.insert(pieces, { gearId = id, quality = quality })
			update()
		end,
	}
end
return Decision
