--!strict
-- The arena's SHOP tab: a market stall for each thing ARENA TOKENS buy, a few of each a week (the MYTHIC once a
-- season, under the violet cloth). The first row's stalls are wide, the second's narrow.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local BUTTONS = SuperheroTheme.BUTTONS
local at = UDim2.fromScale
-- Stalls in each row.
local ROWS = { 3, 4 }
-- Seconds a second tap on the dearest item has to buy it.
local SURE_TIME = 4

local ShopPage = {}

function ShopPage.create(parent: Frame, context: ArenaKit.Context): ArenaKit.Page
	local frame = MoreKit.frame("Shop", at(0, 0), at(1, 1), parent, 6)
	local info = ArenaTheme.card("Info", at(0, 0), at(1, 0.115), frame, 6, 0.28)
	ArenaKit.icon(info, "Token", UiIcons.Arena.Token, 0.03, 0.5, 0.8)
	local tokens = ArenaKit.text(info, "Tokens", "", LOOK.Gold, 0.06, 0.2, 0.4, 0.6, ArenaKit.LEFT)
	local restock = ArenaKit.text(info, "Restock", "", LOOK.Sand, 0.5, 0.24, 0.48, 0.52, ArenaKit.RIGHT)

	local sets: { (arena: any) -> () } = {}
	-- An item tapped once that asks again (it costs weeks of tokens), and when.
	local sure, sureAt = "", -math.huge
	local update: () -> ()
	local gapX, gapY = 0.0125, 0.035
	local height = (0.845 - gapY * (#ROWS - 1)) / #ROWS
	for index, item in ArenaConfig.SHOP do
		local column, row = index - 1, 0
		while row < #ROWS - 1 and column >= ROWS[row + 1] do
			column -= ROWS[row + 1]
			row += 1
		end
		local width = (1 - gapX * (ROWS[row + 1] - 1)) / ROWS[row + 1]
		-- A narrow stall has no room for what it's for: its name takes that line too.
		local narrow = row > 0
		local textX = if narrow then 0.375 else 0.285
		local textW = 0.965 - textX
		local card = ArenaTheme.card(
			item.id,
			at(column * (width + gapX), 0.155 + row * (height + gapY)),
			at(width, height),
			frame,
			6
		)
		ArenaTheme.trim(card, not item.weekly)
		local cloth = if item.weekly then UiIcons.Arena.AwningRed else UiIcons.Arena.AwningViolet
		ArenaTheme.awning(card, cloth, 0.215, 10)
		local part = ArenaKit.prizeParts(item.prize)[1]
		ArenaKit.icon(card, "Icon", part.icon, if narrow then 0.18 else 0.15, 0.46, if narrow then 0.36 else 0.4)
		local name = ArenaKit.text(
			card,
			"Name",
			item.name,
			C.White,
			textX,
			0.225,
			textW,
			if narrow then 0.32 else 0.16,
			ArenaKit.LEFT
		)
		if narrow then
			name.TextWrapped = true
		else
			local about = ArenaKit.text(card, "About", item.about, LOOK.Dust, textX, 0.395, textW, 0.15, ArenaKit.LEFT)
			about.TextWrapped = true
		end
		local left = ArenaKit.text(
			card,
			"Left",
			"",
			LOOK.Gold,
			textX,
			0.56,
			textW,
			if narrow then 0.125 else 0.105,
			ArenaKit.LEFT
		)
		local buy = SuperheroTheme.arcadeButton({
			name = "Buy",
			text = SuperheroTheme.withCommas(item.cost),
			position = at(0.05, 0.7),
			size = at(0.9, 0.24),
			parent = card,
			palette = BUTTONS.Green,
			icon = UiIcons.Arena.Token,
			zIndex = 9,
		})
		local function stock(arena: any): number
			local counts = if item.weekly then arena.stock else arena.bought
			return item.limit - (counts[item.id] or 0)
		end
		buy.root.Activated:Connect(function()
			local view = context.view
			if view == nil or stock(view.arena) < 1 then
				SoundPlayer.play("ui_error")
				return
			elseif view.arena.tokens < item.cost then
				SoundPlayer.play("ui_error")
				context.toast("NOT ENOUGH ARENA TOKENS", false)
				return
			end
			SoundPlayer.play("ui_click")
			if not item.weekly and (sure ~= item.id or os.clock() - sureAt > SURE_TIME) then
				sure, sureAt = item.id, os.clock()
				update()
				task.delay(SURE_TIME + 0.1, update)
				return
			end
			sure = ""
			context.send("Buy", item.id)
		end)
		sets[index] = function(arena: any)
			local many = stock(arena)
			-- The bar above says when they're back.
			left.Text = if narrow
				then (if many < 1 then "SOLD OUT" else `{many} LEFT`)
				elseif many < 1 then (if item.weekly then "SOLD OUT UNTIL MONDAY" else "SOLD OUT UNTIL NEXT SEASON")
				else `{many} LEFT THIS {if item.weekly then "WEEK" else "SEASON"}`
			left.TextColor3 = if many < 1 then LOOK.Dust else LOOK.Gold
			local asking = sure == item.id and os.clock() - sureAt <= SURE_TIME
			buy.setText(if asking then "TAP AGAIN TO BUY" else SuperheroTheme.withCommas(item.cost))
			buy.setPalette(if many > 0 and arena.tokens >= item.cost then BUTTONS.Green else BUTTONS.Disabled)
		end
	end

	local function clock()
		local state = context.state
		restock.Text = if state then `RESTOCKS IN {ArenaKit.time(state.weekEndsAt - context.now())}` else ""
	end
	update = function()
		local view = context.view
		if view == nil then
			return
		end
		tokens.Text = `{SuperheroTheme.withCommas(view.arena.tokens)} ARENA TOKENS`
		for _, set in sets do
			set(view.arena)
		end
		clock()
	end
	return { frame = frame, update = update, clock = clock, opened = update }
end

return ShopPage
