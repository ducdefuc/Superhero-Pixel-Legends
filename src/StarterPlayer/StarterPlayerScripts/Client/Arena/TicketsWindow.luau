--!strict
-- ARENA TICKETS: the packs of tickets for Robux (ArenaConfig.TICKET_PACKS), over the arena. The + beside the tickets
-- opens it, and so does GET MORE in FIGHT's place once they've run out. ShopService checks, prompts and gives them.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local RaidChrome = require(script.Parent.Parent.Raids.RaidChrome)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
local GAP = 0.022
-- The tickets on each pack's card, back to front: how far from the middle, how far down and how they lean.
local PILES: { { { x: number, y: number, lean: number } } } = {
	{ { x = 0, y = 0, lean = -10 } },
	{ { x = 0.13, y = -0.05, lean = 12 }, { x = -0.08, y = 0.04, lean = -12 } },
	{ { x = 0.17, y = -0.07, lean = 18 }, { x = -0.17, y = -0.05, lean = -20 }, { x = 0, y = 0.05, lean = -4 } },
}

export type Window = {
	-- `held`: the player's tickets, all of them; `nextIn`: seconds until a free one, or nil with all of those.
	open: (held: number, nextIn: number?) -> (),
	set: (held: number, nextIn: number?) -> (),
	isOpen: () -> boolean,
	hide: () -> (),
}

local TicketsWindow = {}

-- `buy`: a pack was picked (its id). `toast`: a line for the player, good news or not.
function TicketsWindow.create(
	menuLayer: Frame,
	buy: (packId: string) -> (),
	toast: (text: string, good: boolean) -> ()
): Window
	local modal = SuperheroTheme.modal({
		name = "ArenaTickets",
		title = "ARENA TICKETS",
		parent = menuLayer,
		size = at(0.62, 0.62),
	})
	-- Over the arena's other windows: a rival's (PlayerWindow) opens it too.
	modal.shade.ZIndex = 43
	ArenaTheme.dress(modal)
	local content = modal.content
	local held = ArenaKit.text(content, "Held", "", C.White, 0.05, 0.02, 0.9, 0.105)
	local free = ArenaKit.text(content, "Free", "", LOOK.Sand, 0.05, 0.135, 0.9, 0.07)

	local width = (1 - GAP * (#ArenaConfig.TICKET_PACKS - 1)) / #ArenaConfig.TICKET_PACKS
	local buttons: { SuperheroTheme.ArcadeButton } = {}
	for index, pack in ArenaConfig.TICKET_PACKS do
		local card = ArenaTheme.card(pack.id, at((index - 1) * (width + GAP), 0.255), at(width, 0.625), content, 6)
		ArenaTheme.trim(card, pack.tag ~= nil)
		for _, ticket in PILES[math.min(index, #PILES)] do
			ArenaKit.icon(card, "Ticket", UiIcons.Arena.Ticket, 0.5 + ticket.x, 0.33 + ticket.y, 0.46).Rotation =
				ticket.lean
		end
		ArenaKit.text(card, "Name", `{pack.tickets} TICKETS`, C.White, 0.06, 0.555, 0.88, 0.135)
		if pack.tag then
			local tag = RaidChrome.slicePill(card, "Tag", 0.17, -0.055, 0.66, 0.14, 11, UiIcons.Slices.Buttons.Crimson)
			ArenaKit.text(tag, "Text", pack.tag, C.White, 0.08, 0.14, 0.84, 0.62, nil, 12)
		end
		local button = MoreKit.button("Buy", "", at(0.07, 0.725), at(0.86, 0.225), card, "Gold", 9)
		button.root.Activated:Connect(function()
			if pack.productId == 0 then
				SoundPlayer.play("ui_error")
				toast("THIS ISN'T ON SALE YET", false)
				return
			end
			SoundPlayer.play("ui_click")
			buy(pack.id)
		end)
		buttons[index] = button
	end
	local note = "USED AFTER YOUR FREE TICKETS, AND YOURS UNTIL YOU USE THEM"
	ArenaKit.text(content, "Note", note, LOOK.Sand, 0.04, 0.92, 0.92, 0.065)

	local function setPrice(index: number, robux: number)
		buttons[index].setText(`R$ {SuperheroTheme.withCommas(robux)}`)
	end
	-- What Roblox really asks for them, read the first time the window opens.
	local read = false
	local function readPrices()
		if read then
			return
		end
		read = true
		for index, pack in ArenaConfig.TICKET_PACKS do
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
	for index, pack in ArenaConfig.TICKET_PACKS do
		setPrice(index, pack.price)
	end

	local function hide()
		modal.shade.Visible = false
	end
	local function close()
		SoundPlayer.play("ui_modal_close")
		hide()
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)

	local function set(count: number, nextIn: number?)
		held.Text = if count > 0 then `YOU HAVE {SuperheroTheme.withCommas(count)}` else "YOU'RE OUT OF TICKETS"
		held.TextColor3 = if count > 0 then LOOK.Gold else C.CrimsonLight
		free.Text = if nextIn
			then `THE NEXT FREE ONE COMES IN {ArenaKit.time(nextIn)}`
			else `ALL {ArenaConfig.TICKETS} FREE ONES ARE BACK`
	end
	return {
		open = function(count: number, nextIn: number?)
			set(count, nextIn)
			readPrices()
			modal.shade.Visible = true
			SoundPlayer.play("ui_modal_open")
		end,
		set = set,
		isOpen = function(): boolean
			return modal.shade.Visible
		end,
		hide = hide,
	}
end

return TicketsWindow
