--!strict
-- BOSS TICKETS: more fights against the guild boss for Robux (GuildConfig.TICKET_PACKS). The + beside FIGHT opens it, and
-- so does GET MORE in FIGHT's place once the day's fights are gone, in the war room and after a fight. ShopService
-- checks, prompts and gives them.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local RaidChrome = require(script.Parent.Parent.Raids.RaidChrome)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local PACKS = GuildConfig.TICKET_PACKS
local GAP = 0.022
-- The tickets on each pack's card, back to front: how far from the middle, how far down and how they lean.
local PILES: { { { x: number, y: number, lean: number } } } = {
	{ { x = 0, y = 0, lean = -10 } },
	{ { x = 0.13, y = -0.05, lean = 12 }, { x = -0.08, y = 0.04, lean = -12 } },
	{ { x = 0.16, y = -0.05, lean = 18 }, { x = -0.16, y = -0.03, lean = -20 }, { x = 0, y = 0.06, lean = -4 } },
}

local TicketsWindow = {}

function TicketsWindow.create(layer: Frame, context: GuildKit.Context): GuildKit.Window
	-- Over a fight's result too.
	local window = GuildKit.window(layer, "BossTickets", "BOSS TICKETS", at(0.62, 0.66), 46)
	local content = window.content
	local held = text(content, "Held", "", C.White, 0.05, 0.03, 0.9, 0.1)
	local free = text(content, "Free", "", LOOK.Words, 0.05, 0.145, 0.9, 0.065)

	local width = (0.98 - GAP * (#PACKS - 1)) / #PACKS
	local buttons: { SuperheroTheme.ArcadeButton } = {}
	for index, pack in PACKS do
		local card =
			GuildTheme.card(pack.id, at(0.01 + (index - 1) * (width + GAP), 0.265), at(width, 0.61), content, 6)
		GuildTheme.trim(card, pack.tag ~= nil)
		for _, ticket in PILES[math.min(index, #PILES)] do
			GuildKit.icon(card, "Ticket", UiIcons.Guild.Ticket, 0.5 + ticket.x, 0.335 + ticket.y, 0.47).Rotation =
				ticket.lean
		end
		text(card, "Name", `{pack.tickets} FIGHTS`, C.White, 0.06, 0.565, 0.88, 0.125)
		if pack.tag then
			local tag = RaidChrome.slicePill(card, "Tag", 0.17, -0.055, 0.66, 0.14, 11, UiIcons.Slices.Buttons.Crimson)
			text(tag, "Text", pack.tag, C.White, 0.08, 0.14, 0.84, 0.62, nil, 12)
		end
		local button = MoreKit.button("Buy", "", at(0.07, 0.73), at(0.86, 0.22), card, "Green", 9)
		button.root.Activated:Connect(function()
			if pack.productId == 0 then
				SoundPlayer.play("ui_error")
				context.toast("THIS ISN'T ON SALE YET", false)
				return
			end
			SoundPlayer.play("ui_click")
			context.buyTickets(pack.id)
		end)
		buttons[index] = button
	end
	text(
		content,
		"Note",
		"USED AFTER THE DAY'S FREE FIGHTS, YOURS UNTIL YOU USE THEM",
		LOOK.Words,
		0.03,
		0.915,
		0.94,
		0.06
	)

	local function setPrice(index: number, robux: number)
		buttons[index].setText(`R$ {SuperheroTheme.withCommas(robux)}`)
	end
	for index, pack in PACKS do
		setPrice(index, pack.price)
	end
	-- What Roblox really asks for them, read the first time the window opens.
	local read = false
	local function readPrices()
		if read then
			return
		end
		read = true
		for index, pack in PACKS do
			if pack.productId == 0 then
				continue
			end
			task.spawn(function()
				local ok, info = pcall(function(): any
					return MarketplaceService:GetProductInfoAsync(pack.productId, Enum.InfoType.Product)
				end)
				if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
					setPrice(index, info.PriceInRobux)
				end
			end)
		end
	end

	window.update = function()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		readPrices()
		local now = context.now()
		local tickets = view.guild.tickets
		local left, all = GuildClaims.fights(view.guild, guild.perks, GuildRules.clock(now).day)
		held.Text = if tickets > 0
			then `YOU HAVE {SuperheroTheme.withCommas(tickets)} TICKET{if tickets == 1 then "" else "S"}`
			elseif left > 0 then "FIGHT THE BOSS MORE OFTEN"
			else "YOU'RE OUT OF FIGHTS"
		held.TextColor3 = if tickets > 0 or left > 0 then LOOK.Gold else C.CrimsonLight
		free.Text = if left > 0
			then `{left}/{all} FREE FIGHTS LEFT TODAY`
			else `{all} FREE FIGHTS COME IN {GuildKit.time(86400 - now % 86400)}`
	end
	return window
end

return TicketsWindow
