--!strict
local player = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local remote = RS:WaitForChild("Remotes"):WaitForChild("Auction") :: RemoteEvent
local C = require(RS.Features.Auction.AuctionConfig)
local Rules = require(RS.Features.Auction.AuctionRules)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local More = require(script.Parent.MoreKit)
local Forms = require(script.Parent.AuctionForms)
local K = require(script.Parent.AuctionKit)
local at = UDim2.fromScale
local text, button, fmt = K.text, K.button, K.format
local P = Theme.COLORS
local Page = {}
local help = {
	{ "ENTER AT LV 30", "Trading must be available in your region. Admin saves cannot trade." },
	{ "GEAR & PETS", "Legendary+ gear and all pets keep their stats. Unlock it and finish reforging first." },
	{ "EQUIPPED ITEMS", "Listing a worn piece takes it off. Your equipped pet can't be listed." },
	{ "SEALED ITEMS", "Sell eggs, loot bags, unused skins or gamepasses, and unopened heroes." },
	{ "ONE COPY AT A TIME", "Heroes, skins and gamepasses are listed one by one. Used ones stay with you." },
	{ "LISTINGS", "One free slot. Buy up to nine more at R$ 50 each. No fee to list." },
	{ "STARTING PRICE", "1 to 1,000,000,000 gems for the whole stack. Tap 1 GEM for a quick start." },
	{ "AUCTION TIME", "Pick 15 or 30 minutes, or 1, 6 or 12 hours when you list. The clock starts right away." },
	{ "CANCELLING", "Cancel only before the first bid. The item returns to MAIL." },
	{ "BIDDING", "Use regular gems. Start at the asking price, then raise by at least 5%, rounded up." },
	{ "RAISE 10%", "Fills the amount for you. Bids are final. No bidding on your own item or top bid." },
	{ "HELD GEMS", "We hold your top bid. When outbid you get an automatic refund, even offline." },
	{ "FINAL SECONDS", "Each bid in the last 30 seconds puts 30 seconds back on the clock." },
	{ "PAYOUT", "Claim wins and sales in MAIL. The 5% house cut rounds down to whole gems." },
	{ "STORAGE", "Mail never expires. CLAIM ALL leaves anything that needs more room." },
	{ "UNSOLD", "RELIST keeps your starting price and time. Claim first to change them." },
	{ "SHARED MARKET", "200 listings plus five per online player across all servers, up to 3,000." },
}
local empty =
	{ "NO AUCTIONS RIGHT NOW", "YOU HAVE NO BIDS", "NO TRADEABLE ITEMS", "", "NO MAIL RIGHT NOW", "NO AUCTION HISTORY" }
local function clock(label: TextLabel, ends: number)
	local n = math.max(0, math.ceil(ends - workspace:GetServerTimeNow()))
	label.Text = if n >= 3600 then `{n // 3600}H {n % 3600 // 60}M` else string.format("%d:%02d", n // 60, n % 60)
	label.TextColor3 = if n < C.EXTEND then P.CrimsonLight else P.White
end
local function timer(parent, ends, x, y, w, h)
	local label = text(parent, "", x, y, w, h)
	label:SetAttribute("Ends", ends)
	clock(label, ends)
end
function Page.create(root: Frame, layer: Frame, scale: UIScale, back: () -> ())
	local active, pending = false, false
	local index, filter, page, query = 1, 1, 1, ""
	local tabs, mailDot, list, side, footer, overlay, bidding
	local choose, render, dialog
	local banner = More.card("AuctionToast", at(0.275, 0.097), at(0.45, 0.072), layer, 80)
	More.trim(banner, true)
	local toast = text(banner, "", 0.03, 0.22, 0.94, 0.55, P.GoldLight)
	local serial = 0
	local function notify(message)
		if message == "" then
			return
		end
		serial += 1
		local version = serial
		banner.Visible = true
		toast.Text = message
		task.delay(3, function()
			if serial == version then
				banner.Visible = false
			end
		end)
	end
	banner.Visible = false
	local currentGems: number? = nil
	local gemLabel: TextLabel? = nil
	local updateBalance: ((number) -> ())? = nil
	local function close()
		updateBalance = nil
		if overlay then
			overlay:Destroy()
		end
		bidding, overlay = nil, nil
	end
	local function view(refresh: boolean?)
		if active then
			remote:FireServer(
				"View",
				{ tab = C.TABS[index], filter = C.FILTERS[filter], query = query, page = page, refresh = refresh }
			)
		end
	end
	local function submit(action, args)
		if pending then
			return
		end
		pending = true
		remote:FireServer(action, args)
	end
	dialog = function(item, row, gems)
		close()
		overlay = Instance.new("TextButton")
		overlay.Name = "Overlay"
		overlay.Size = at(1, 1)
		overlay.Text = ""
		overlay.BorderSizePixel = 0
		overlay.AutoButtonColor = false
		overlay.BackgroundColor3 = P.Ink
		overlay.BackgroundTransparency = 0.22
		overlay.ZIndex = 35
		overlay.Parent = root
		local panel = More.card("Offer", at(0.187, 0.036), at(0.626, 0.925), overlay, 37)
		More.trim(panel, true)
		if row then
			bidding = row
			updateBalance = Forms.bid(panel, row, currentGems or gems, timer, submit, close)
		else
			Forms.details(panel, item, close)
		end
	end
	local function inspect(item)
		dialog(item, nil, nil)
	end
	local function rowCard(i)
		local card = More.card("Entry", at(0, 0), at(1, 1), list.frame, 7)
		card.LayoutOrder = i
		return card
	end
	local function lot(card, row, v)
		local item = row.item
		local name, color, kind = K.describe(item)
		K.picture(card, item, 0.012, 0.097, 0.072, 0.804, function()
			inspect(item)
		end)
		text(card, name, 0.1, 0.16, 0.23, 0.293, color, true)
		text(card, kind .. K.quantity(item), 0.1, 0.585, 0.23, 0.205, P.Muted, true)
		local leading = row.buyer == player.UserId
		local own = row.seller == player.UserId
		local mine = index == 4
		local bids = index == 2
		local amount = math.max(row.bid, row.start)
		if leading then
			More.trim(card, true)
		end
		if mine then
			text(card, "START  " .. fmt(row.start), 0.343, 0.18, 0.165, 0.22, P.GoldLight)
			text(card, if row.bids > 0 then row.leader else "NO BIDS", 0.343, 0.57, 0.165, 0.23, P.White)
		elseif bids then
			text(card, "YOURS  " .. fmt(row.mine), 0.343, 0.18, 0.165, 0.22, P.White)
			text(
				card,
				if leading then "ON TOP" else "OUTBID",
				0.343,
				0.55,
				0.165,
				0.25,
				if leading then P.EmeraldLight else P.CrimsonLight
			)
		else
			text(card, "LISTED BY", 0.343, 0.17, 0.165, 0.202, P.Muted)
			text(card, row.owner, 0.343, 0.538, 0.165, 0.252, P.White)
		end
		text(card, "ENDS IN", 0.526, 0.17, 0.108, 0.202, P.Muted)
		timer(card, row.ends, 0.526, 0.492, 0.108, 0.299)
		text(
			card,
			if row.bids == 0
				then "START / 0 BIDS"
				else "TOP  /  " .. row.bids .. (if row.bids == 1 then " BID" else " BIDS"),
			0.65,
			0.17,
			0.17,
			0.202,
			P.Muted
		)
		text(card, fmt(amount), 0.65, 0.477, 0.17, 0.313, P.GoldLight)
		if mine then
			if row.bids > 0 then
				text(card, "YOU GET", 0.839, 0.17, 0.14, 0.202, P.Muted)
				text(card, fmt(Rules.net(row.bid)), 0.839, 0.49, 0.14, 0.276, P.EmeraldLight)
			else
				button(card, "CANCEL", 0.845, 0.203, 0.135, 0.55, "Red", function()
					submit("Cancel", { id = row.id })
				end)
			end
		elseif own or leading then
			text(
				card,
				if own then "YOURS" else "ON TOP",
				0.837,
				0.35,
				0.146,
				0.283,
				if own then P.Muted else P.EmeraldLight
			)
		else
			button(card, if bids then "BID AGAIN" else "BID", 0.845, 0.203, 0.135, 0.55, "Green", function()
				dialog(item, row, v.gems)
			end)
		end
	end
	local function mail(card, m)
		local name, color = K.describe(m.item)
		K.picture(card, m.item, 0.012, 0.097, 0.072, 0.804, function()
			inspect(m.item)
		end)
		text(card, m.kind, 0.103, 0.15, 0.152, 0.26, P.GoldLight, true)
		text(card, os.date("!%d %b %H:%M", m.at) .. " UTC", 0.103, 0.56, 0.165, 0.211, P.Muted, true)
		text(card, name .. K.quantity(m.item), 0.283, 0.148, 0.385, 0.29, color, true)
		local amount = m.amount or m.bid
		local info = if m.kind == "SOLD" and index == 5
			then fmt(amount) .. " - " .. fmt(amount - Rules.net(amount)) .. " CUT = " .. fmt(Rules.net(amount))
			elseif m.kind == "UNSOLD" and m.start then `START  {fmt(m.start)}  •  {Rules.lasts(
				Rules.relistLasts(m)
			)}`
			elseif amount > 0 then fmt(amount) .. " GEMS" .. (if m.kind == "OUTBID" then " BACK" else "")
			else "ITEM"
		text(card, info, 0.283, 0.553, 0.385, 0.235, P.White, true)
		if index ~= 5 then
			return
		end
		if m.kind == "UNSOLD" and player:GetAttribute("AuctionAllowed") then
			button(card, "RELIST", 0.68, 0.22, 0.134, 0.526, "Gold", function()
				submit("Relist", { id = m.id })
			end)
		end
		button(card, "CLAIM", 0.836, 0.22, 0.142, 0.526, "Green", function()
			submit("Claim", { id = m.id })
		end)
	end
	local body = More.frame("Body", at(0.004, 0.125), at(0.992, 0.87), root, 7)
	render = function(v)
		page = v.page
		currentGems = v.gems
		mailDot.Visible = v.mail > 0
		local scroller = list.frame
		local scroll = scroller.CanvasPosition
		for _, child in scroller:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		footer:ClearAllChildren()
		if index == 3 then
			local selectItem = Forms.sell(side, v, inspect, submit)
			local line
			for i, item in v.rows do
				local col = (i - 1) % 4
				if col == 0 then
					line = More.frame("Inventory", at(0, 0), at(1, 1), scroller, 8)
					line.LayoutOrder = i
				end
				local slot
				slot = K.picture(line, item, col * 0.25 + 0.012, 0.05, 0.22, 0.9, function()
					selectItem(item, slot)
				end)
			end
		elseif index == 7 then
			for i, pair in help do
				local card = rowCard(i)
				text(card, pair[1], 0.025, 0.136, 0.92, 0.305, P.GoldLight, true)
				text(card, pair[2], 0.025, 0.56, 0.948, 0.26, P.White, true)
			end
		else
			for i, row in v.rows do
				local card = rowCard(i)
				if index == 5 or index == 6 then
					mail(card, row)
				else
					lot(card, row, v)
					if
						bidding
						and bidding.id == row.id
						and row.version ~= bidding.version
						and row.buyer ~= player.UserId
					then
						dialog(row.item, row, v.gems)
						notify("SOMEONE BID FIRST. CHECK THE NEW PRICE")
					end
				end
			end
			if index == 4 then
				for i = v.used + 1, v.slots do
					local card = rowCard(i)
					text(card, "EMPTY SLOT", 0.055, 0.33, 0.32, 0.32, P.Muted, true)
					button(card, "SELL", 0.794, 0.208, 0.18, 0.545, "Green", function()
						choose(3)
					end)
				end
				if v.canBuySlot then
					local card = rowCard(v.slots + 1)
					More.trim(card, true)
					text(card, "ADD A PERMANENT LISTING SLOT", 0.05, 0.34, 0.525, 0.307, P.GoldLight, true)
					button(card, Forms.price, 0.661, 0.206, 0.306, 0.56, "Gold", function()
						submit("Slot", { id = "" })
					end)
				end
			end
		end
		if #v.rows == 0 and index ~= 4 and index ~= 7 then
			text(scroller, empty[index], 0, 0, 1, 1, P.Muted):SetAttribute("Rows", 0.45)
		end
		list.layout()
		scroller.CanvasPosition = scroll
		if index == 7 then
			return
		end
		gemLabel = text(footer, "GEMS  " .. fmt(v.gems), 0.006, 0.25, 0.24, 0.49, P.CyanLight, true)
		text(footer, `SLOTS  {v.used} / {v.slots}`, 0.773, 0.25, 0.221, 0.49, P.GoldLight)
		local function turn(n)
			if n < 1 or n > v.pages then
				return
			end
			scroller.CanvasPosition = Vector2.zero
			page = n
			view()
		end
		button(footer, "<", 0.329, 0.058, 0.06, 0.829, if page > 1 then "Blue" else "Slate", function()
			turn(page - 1)
		end)
		text(footer, `PAGE {page} / {v.pages}`, 0.405, 0.245, 0.19, 0.5, P.White)
		button(footer, ">", 0.611, 0.058, 0.06, 0.829, if page < v.pages then "Blue" else "Slate", function()
			turn(page + 1)
		end)
	end

	choose = function(i)
		if not player:GetAttribute("AuctionAllowed") and i ~= 5 then
			tabs.select(index)
			notify("NOT AVAILABLE IN YOUR REGION")
			return
		end
		close()
		tabs.select(i)
		index, page, query, filter = i, 1, "", 1
		body:ClearAllChildren()
		footer = More.frame("Paging", at(0.004, 0.884), at(0.992, 0.111), body, 7)
		if i == 1 or i == 3 then
			local filterBar
			filterBar = More.tabBar(
				body,
				C.FILTERS,
				at(if i == 1 then 0.319 else 0, 0.012),
				at(0.535, 0.11),
				function(n)
					filter = n
					page = 1
					list.frame.CanvasPosition = Vector2.zero
					view()
				end,
				"Slate"
			)
			filterBar.select(1)
			if i == 1 then
				local field = K.field(body, "SEARCH BY NAME", "", 0.005, 0.014, 0.29, 0.105, false)
				field.FocusLost:Connect(function()
					if query ~= field.Text then
						query = field.Text
						page = 1
						list.frame.CanvasPosition = Vector2.zero
						view()
					end
				end)
				button(body, "REFRESH", 0.869, 0.01, 0.126, 0.112, "Blue", function()
					view(true)
				end)
			else
				text(body, "ONLY TRADEABLE ITEMS • SEE HOW TO", 0.563, 0.021, 0.43, 0.056, P.Muted)
				side = More.frame("Preview", at(0.558, 0.096), at(0.44, 0.771), body, 7)
			end
		elseif i == 5 then
			text(body, "MAIL NEVER EXPIRES", 0.01, 0.026, 0.55, 0.067, P.GoldLight, true)
			button(body, "CLAIM ALL", 0.76, 0.006, 0.235, 0.109, "Green", function()
				submit("Claim", { id = "All" })
			end)
		end
		local y = if i == 1 or i == 3 or i == 5 then 0.155 else 0.009
		list = More.list(
			body,
			at(0.004, y),
			at(if i == 3 then 0.536 else 0.992, (if i == 7 then 0.987 else 0.858) - y),
			scale,
			if i == 3 then 0.238 elseif i == 7 then 0.075 else 0.084,
			if i == 3 then 76 else 52,
			if i == 3 then 142 else 89
		)
		view()
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = at(1, 0.123)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 2
	scroll.ScrollBarImageColor3 = P.Gold
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.ZIndex = 7
	scroll.Parent = root
	tabs = More.tabBar(scroll, C.TABS, at(0.005, 0.04), at(0.99, 0.81), choose, "Slate")
	mailDot = K.dot(tabs.buttons[5].root)
	local function size()
		local width = math.max(1, scroll.AbsoluteSize.X / math.max(0.01, scale.Scale))
		local ratio = math.max(1, 690 / width)
		scroll.CanvasSize = at(ratio, 0)
		tabs.root.Size = at(0.99 * ratio, 0.81)
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
	size()
	player:GetAttributeChangedSignal("AuctionSlotsBought"):Connect(function()
		if active then
			view()
		end
		notify("AUCTION SLOT ADDED")
	end)
	remote.OnClientEvent:Connect(function(kind, value, success)
		if kind == "Notice" then
			notify(value)
		elseif kind == "Locked" then
			pending = false
			if active then
				back()
			end
			notify(value)
		elseif kind == "Done" then
			pending = false
			if success then
				close()
			end
			notify(value)
		elseif kind == "Retry" and active then
			task.delay(0.15, view)
		elseif kind == "View" and active and value.tab == C.TABS[index] then
			render(value)
		end
	end)
	return {
		setOpen = function(open)
			if open == active then
				return
			end
			active = open
			if open then
				scroll.CanvasPosition = Vector2.zero
				choose(if player:GetAttribute("AuctionAllowed") then 1 else 5)
			else
				close()
				remote:FireServer("Close")
			end
		end,
		tick = function()
			if active then
				for _, obj in root:GetDescendants() do
					if obj:IsA("TextLabel") then
						local ends = obj:GetAttribute("Ends")
						if ends then
							clock(obj, ends)
						end
					end
				end
			end
		end,
		setMail = function(n, gems)
			currentGems = gems
			if active then
				if gemLabel and gemLabel.Parent then
					gemLabel.Text = "GEMS  " .. fmt(gems)
				end
				if updateBalance then
					updateBalance(gems)
				end
			end
			mailDot.Visible = n > 0
		end,
	}
end
return Page
