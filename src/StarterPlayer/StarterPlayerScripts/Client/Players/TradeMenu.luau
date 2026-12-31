--!strict
-- The server owns the offer and both votes. A selection here is only a
-- preview until the server echoes it in the current revision.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local F = RS.Features
local Config = require(F.Trade.TradeConfig)
local Heroes = require(F.Heroes.HeroDefinitions)
local Gear = require(F.Gear.GearDefinitions)
local GearStats = require(F.Gear.GearStats)
local Pets = require(F.Pets.PetDefinitions)
local PetStats = require(F.Pets.PetStats)
local SkinDefinitions = require(F.Skins.SkinDefinitions)
local Skins = require(F.Skins.Skins)
local LootBags = require(F.Bag.LootBags)
local ShopConfig = require(F.Shop.ShopConfig)
local Sheets = require(F.Sprites.SpriteSheets)
local Icons = require(F.UI.UiIcons)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Remote = RS.Remotes:WaitForChild("Trade") :: RemoteEvent

type Item = Config.Item
local Menu = { LEVEL = Config.LEVEL, LOCK_TEXT = `TRADE LV{Config.LEVEL}+` }
local at = UDim2.fromScale
local C, P = Theme.COLORS, Theme.PALETTES
local green = Color3.fromRGB(100, 255, 177)
local blue = Color3.fromRGB(135, 217, 255)
local muted = Color3.fromRGB(172, 189, 218)
local red = Color3.fromRGB(255, 116, 124)
local tabs = { "Heroes", "Gear", "Pets", "Eggs", "Bags", "Passes" }
local PAGE_SIZE = 8

local function label(
	parent: Instance,
	name: string,
	value: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	left: boolean?
): TextLabel
	return Theme.text(name, value, color, at(x, y), at(w, h), parent, {
		strokeThickness = 1.5,
		zIndex = 9,
		align = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
	})
end
local function button(
	parent: Instance,
	name: string,
	value: string,
	palette: Theme.ButtonPalette,
	x: number,
	y: number,
	w: number,
	h: number,
	fn: () -> ()
)
	local b = Theme.arcadeButton({
		name = name,
		text = value,
		palette = palette,
		position = at(x, y),
		size = at(w, h),
		parent = parent,
		zIndex = 10,
	})
	b.root.Activated:Connect(fn)
	return b
end

local function window(parent: Frame, name: string, title: string, size: UDim2)
	local m = Theme.modal({ parent = parent, name = name, title = title, size = size })
	m.shade.ZIndex = 45
	Theme.cardBevel(m.panel.root, Icons.Slices.Raid.Gold, 8, 0.8)
	return m
end

local function find(items: { Item }, key: string): Item?
	for _, item in items do
		if item.key == key then
			return item
		end
	end
	return nil
end

local function describe(item: Item): (string, string, string, string)
	local id, q, r = item.id, item.quality or 0, item.rank or 0
	local roll = string.format("%.2f%%", q * 100)
	if item.kind == "Gear" then
		-- More than three stats take a second line.
		local stats = GearStats.describe(id, q, r, item.rolls)
		local text = roll .. "   " .. table.concat(stats, "  •  ", 1, math.min(#stats, 3))
		if #stats > 3 then
			text ..= "\n" .. table.concat(stats, "  •  ", 4)
		end
		return Gear[id].name, Gear[id].rarity, `{GearStats.grade(q)}  +{r}`, text
	elseif item.kind == "Pets" then
		return Pets[id].name,
			Pets[id].rarity,
			`{PetStats.grade(q)}  {r}★`,
			roll .. "   " .. PetStats.describePassive(id, q, r)
	elseif item.kind == "Heroes" then
		return Heroes[id].name, Heroes[id].look, `x{item.count}`, "UNOPENED HERO COPY"
	elseif item.kind == "Skins" then
		local name, rarity = Skins.item(id)
		local wearer = string.upper(Heroes[SkinDefinitions[id].hero].name)
		return name, rarity, `x{item.count}`, `UNUSED SKIN  •  ONLY {wearer} CAN WEAR IT`
	elseif item.kind == "Bags" then
		local bag = LootBags.byId[id]
		return bag.name, "Legendary", `x{item.count}`, `UNOPENED {bag.from} LOOT BAG`
	elseif item.kind == "Passes" then
		local pass = ShopConfig.PASSES[id]
		return pass.name, ShopConfig.PASS_RARITY, `x{item.count}`, `UNUSED GAMEPASS\n{pass.blurb}`
	end
	return "Pet Egg", "Rare", `x{item.count}`, "UNHATCHED PET EGG"
end

local function tile(
	parent: Instance,
	index: number,
	item: Item?,
	pos: UDim2,
	size: UDim2,
	marked: boolean,
	callback: () -> ()
)
	local root = Kit.blankButton("Slot" .. index, Color3.fromRGB(10, 15, 32), pos, size, parent)
	root.ZIndex = 7
	local rim = Theme.cardBevel(root, Icons.Slices.Raid.Steel, 7, 0.28)
	if not item then
		rim.ImageTransparency = 0.56
		label(root, "Empty", "-", muted, 0.25, 0.38, 0.5, 0.22)
		return
	end
	local _, rarity, badge = describe(item)
	local id = item.id
	Theme.gradient(root, C.PlateTop, C.PlateBottom, 90)
	root.BackgroundColor3 = C.White
	Theme.rarityTrim(rim, rarity)
	local art = Kit.portrait("Icon", at(0.07, 0.06), at(0.86, 0.73), root, false)
	art.ZIndex = 8
	if item.kind == "Gear" then
		Kit.showGear(art, id)
	elseif item.kind == "Heroes" then
		Kit.showArt(art, id, true, true)
	elseif item.kind == "Skins" then
		Kit.showArt(art, SkinDefinitions[id].hero, true, true, id)
	elseif item.kind == "Pets" then
		local pet = Sheets.pets[id]
		art.Image = if pet then pet.portrait.image else ""
	elseif item.kind == "Bags" then
		art.Image = LootBags.byId[id].icon
	elseif item.kind == "Passes" then
		art.Image = Icons.ShopArt.Passes[id]
	else
		art.Image = Icons.Pets.EggIcon
	end
	label(root, "Amount", badge, C.GoldLight, 0.06, 0.74, 0.88, 0.195)
	if marked then
		local flag = Kit.frame("Selected", Color3.fromRGB(18, 118, 78), at(0.06, 0.34), at(0.88, 0.26), root)
		flag.ZIndex = 10
		label(flag, "Mark", "ADDED", C.White, 0, 0.1, 1, 0.8)
	end
	root.Activated:Connect(callback)
end

function Menu.request(userId: number)
	Sound.play("ui_click")
	Remote:FireServer("Request", userId)
end

function Menu.create(parent: Frame)
	local invite = window(parent, "TradeRequest", "TRADE REQUEST", at(0.49, 0.40))
	local trade = window(parent, "Trade", "TRADE", at(0.83, 0.81))
	local toast = label(parent, "TradeNotice", "", C.GoldLight, 0.14, 0.02, 0.72, 0.06)
	toast.ZIndex = 60
	toast.BackgroundColor3 = C.Ink
	toast.BackgroundTransparency = 0.06
	toast.Visible = false
	local notices = 0
	local function notify(message: string)
		notices += 1
		local ticket = notices
		toast.Text = message
		toast.Visible = true
		task.delay(3, function()
			if ticket == notices then
				toast.Visible = false
			end
		end)
	end

	local state: any = nil
	local inventory: { Item } = {}
	local tab, page = tabs[1], 1
	local selected: Item? = nil
	local fromPartner = false
	local quantity = 1
	local timer: TextLabel? = nil
	local confirm: Theme.ArcadeButton? = nil
	local seconds = -1
	local lastRemaining = -1

	local function send(action: string, key: string?, amount: number?)
		if state then
			Remote:FireServer(action, state.id, state.version, key, amount)
		end
	end
	local function cancel()
		if state and state.phase ~= "Saving" then
			send("Cancel")
		end
	end
	for _, m in { invite, trade } do
		m.closeButton.root.Activated:Connect(cancel)
	end

	local function refreshTime()
		if not state then
			return
		end
		local now = workspace:GetServerTimeNow()
		if timer then
			local remaining = math.max(0, math.ceil(state.expires - now))
			if remaining ~= lastRemaining then
				lastRemaining = remaining
				timer.Text = string.format("%d:%02d", math.floor(remaining / 60), remaining % 60)
				timer.TextColor3 = if remaining <= 10 then red else muted
			end
		end
		if confirm then
			local left = math.max(0, math.ceil(state.unlock - now))
			if left == seconds then
				return
			end
			seconds = left
			local gift = #state.theirs == 0
			confirm.setText(
				if left > 0
					then `REVIEW {left}`
					elseif gift then "SEND GIFT"
					elseif #state.mine == 0 then "ACCEPT GIFT"
					else "CONFIRM"
			)
			confirm.setPalette(if left > 0 then P.AutoOff elseif gift then P.Leave else P.AutoOn)
		end
	end
	local function showInvite()
		local body = invite.content
		body:ClearAllChildren()
		timer = ResultKit.invite(
			body,
			Icons.Players,
			if state.sent then "WAITING FOR" else "TRADE WITH",
			state.display,
			state.partner,
			blue
		)
		if state.sent then
			button(body, "Cancel", "CANCEL", P.Leave, 0.28, 0.69, 0.44, 0.24, cancel)
		else
			button(body, "Decline", "DECLINE", P.Leave, 0.045, 0.69, 0.43, 0.24, cancel)
			button(body, "Accept", "ACCEPT", P.AutoOn, 0.525, 0.69, 0.43, 0.24, function()
				send("Accept")
			end)
		end
	end

	local render: () -> ()
	local function selectItem(item: Item, other: boolean)
		fromPartner = other
		selected = if other then item else find(inventory, item.key)
		local existing = find(state.mine, item.key)
		quantity = if existing then existing.count else 1
		render()
	end

	local function offerRow(body: Frame, other: boolean)
		local x = if other then 0.513 else 0.007
		local items: { Item } = if other then state.theirs else state.mine
		local locked = if other then state.partnerReady else state.ready
		local voted = if other then state.partnerConfirmed else state.confirmed
		local title = if other then "@" .. state.partner else "YOU GIVE"
		label(body, "Owner", title, if other then blue else C.GoldLight, x, 0.063, 0.32, 0.046, true)
		local status = if voted then "CONFIRMED" elseif locked then "LOCKED" else "EDITING"
		label(body, "Status", status, if locked then green else muted, x + 0.324, 0.069, 0.151, 0.034)
		local step = 0.483 / Config.SLOTS
		for i = 1, Config.SLOTS do
			local item = items[i]
			tile(body, i, item, at(x + (i - 1) * step, 0.13), at(step - 0.005, 0.173), false, function()
				if item and state.phase == "Offer" then
					selectItem(item, other)
				end
			end)
		end
	end

	-- The tab an item is in: skins are with the heroes, as in the BAG.
	local function tabOf(item: Item): string
		return if item.kind == "Skins" then "Heroes" else item.kind
	end
	local function picker(body: Frame)
		local filtered: { Item } = {}
		for _, item in inventory do
			if tabOf(item) == tab then
				table.insert(filtered, item)
			end
		end
		local pages = math.max(1, math.ceil(#filtered / PAGE_SIZE))
		for i, name in tabs do
			button(
				body,
				name,
				if name == "Bags" then "LOOT BAGS" else string.upper(name),
				if tab == name then Theme.BUTTONS.Gold else Theme.BUTTONS.Cobalt,
				0.008 + (i - 1) * 0.128,
				0.353,
				0.121,
				0.076,
				function()
					tab, page, selected = name, 1, nil
					render()
				end
			)
		end
		button(body, "Prev", "<", Theme.BUTTONS.Cobalt, 0.79, 0.353, 0.05, 0.076, function()
			page = (page - 2) % pages + 1
			render()
		end)
		label(body, "Page", `{page}/{pages}`, C.White, 0.844, 0.373, 0.091, 0.037)
		button(body, "Next", ">", Theme.BUTTONS.Cobalt, 0.94, 0.353, 0.05, 0.076, function()
			page = page % pages + 1
			render()
		end)
		if #filtered == 0 then
			local msg = if tab == "Heroes"
				then "NO UNOPENED HEROES OR UNUSED SKINS"
				elseif tab == "Gear" or tab == "Pets" then "NO UNEQUIPPED " .. string.upper(tab)
				else "NO " .. string.upper(tab) .. " TO TRADE"
			label(body, "Empty", msg, muted, 0.08, 0.535, 0.84, 0.043)
		else
			for i = 1, PAGE_SIZE do
				local item = filtered[(page - 1) * PAGE_SIZE + i]
				tile(
					body,
					i,
					item,
					at(0.008 + (i - 1) * 0.124, 0.456),
					at(0.115, 0.223),
					item ~= nil and find(state.mine, item.key) ~= nil,
					function()
						if item then
							selectItem(item, false)
						end
					end
				)
			end
		end
		local item = selected
		if not item then
			label(body, "Hint", "TAP AN ITEM TO VIEW OR ADD IT", C.White, 0.02, 0.725, 0.96, 0.041)
			label(body, "Rule", "CHANGING EITHER OFFER RESETS BOTH LOCKS", muted, 0.02, 0.783, 0.96, 0.032)
			return
		end
		local name, rarity, badge, details = describe(item)
		local info = if fromPartner then "RECEIVE" else string.upper(rarity)
		label(body, "Item", string.upper(name) .. "  " .. badge, C.White, 0.01, 0.715, 0.515, 0.043, true)
		-- The quantity buttons take their room only for the player's own stack.
		local wide = if item.count > 1 and not fromPartner then 0.515 else 0.8
		local tall = string.find(details, "\n", 1, true) ~= nil
		label(
			body,
			"Details",
			info .. "  •  " .. string.upper(details),
			blue,
			0.01,
			if tall then 0.766 else 0.777,
			wide,
			if tall then 0.08 else 0.035,
			true
		)
		if fromPartner then
			return
		end
		local prior = find(state.mine, item.key)
		local remove = prior ~= nil and prior.count == quantity
		local edit = button(
			body,
			"Edit",
			if remove then "REMOVE" elseif prior then "UPDATE" else "ADD",
			if remove then P.Leave else P.AutoOn,
			0.83,
			0.721,
			0.16,
			0.083,
			function()
				send("Edit", item.key, if remove then 0 else quantity)
			end
		)
		if item.count > 1 then
			local input = Instance.new("TextBox")
			input.Name = "Quantity"
			input.Font = Enum.Font.Arcade
			input.TextScaled = true
			input.TextColor3 = C.White
			input.BackgroundColor3 = C.Ink
			input.BorderSizePixel = 0
			input.Text = tostring(quantity)
			input.Position = at(0.592, 0.734)
			input.Size = at(0.073, 0.054)
			input.ZIndex = 10
			input.Parent = body
			local function adjust(n: number)
				quantity = math.clamp(n, 1, item.count)
				input.Text = tostring(quantity)
				remove = prior ~= nil and prior.count == quantity
				edit.setText(if remove then "REMOVE" elseif prior then "UPDATE" else "ADD")
				edit.setPalette(if remove then P.Leave else P.AutoOn)
			end
			input.FocusLost:Connect(function()
				adjust(if input.Text:match("^%d+$") then tonumber(input.Text) or quantity else quantity)
			end)
			button(body, "Less", "-", P.SpeedNormal, 0.54, 0.721, 0.048, 0.083, function()
				adjust(quantity - 1)
			end)
			button(body, "More", "+", P.SpeedNormal, 0.67, 0.721, 0.048, 0.083, function()
				adjust(quantity + 1)
			end)
			button(body, "Max", "MAX", P.Summon, 0.729, 0.721, 0.087, 0.083, function()
				adjust(item.count)
			end)
		end
	end

	local function review(body: Frame)
		for i, items in { state.mine, state.theirs } do
			local x = if i == 1 then 0.008 else 0.514
			local frame = Kit.frame("Summary", C.Ink, at(x, 0.33), at(0.477, 0.409), body)
			frame.ZIndex = 6
			Theme.cardBevel(frame, Icons.Slices.Raid.Steel, 7, 0.38)
			if #items == 0 then
				label(frame, "Empty", "NOTHING", red, 0.1, 0.43, 0.8, 0.12)
			end
			for j, item in items do
				local name, _, badge = describe(item)
				local extra = if item.quality then string.format(" %.2f%%", item.quality * 100) else ""
				local y = 0.063 + (j - 1) * 0.15
				label(frame, "Name", string.upper(name), C.White, 0.035, y, 0.57, 0.092, true)
				label(frame, "Amount", badge .. extra, C.GoldLight, 0.62, y, 0.35, 0.092)
			end
		end
		local gift = #state.theirs == 0
		local warning = if gift
			then "GIFT • YOU WILL RECEIVE NOTHING"
			elseif #state.mine == 0 then "GIFT • YOU GIVE NOTHING"
			else "CHECK BOTH OFFERS • TRADES ARE FINAL"
		label(body, "Review", warning, if gift then red else C.GoldLight, 0.015, 0.775, 0.97, 0.049)
	end

	render = function()
		timer, confirm, seconds, lastRemaining = nil, nil, -1, -1
		local asking = state.phase == "Invite"
		invite.shade.Visible = asking
		trade.shade.Visible = not asking
		if asking then
			showInvite()
			refreshTime()
			return
		end
		local body = trade.content
		body:ClearAllChildren()
		local saving = state.phase == "Saving"
		local editing = state.phase == "Offer"
		trade.titleLabel.Text = if saving then "SAVING" elseif editing then "TRADE" else "FINAL REVIEW"
		trade.closeButton.root.Visible = not saving
		offerRow(body, false)
		offerRow(body, true)
		if editing then
			picker(body)
		else
			review(body)
		end
		if saving then
			label(body, "Saving", "SAVING BOTH INVENTORIES...", green, 0.04, 0.893, 0.92, 0.052)
			return
		end
		timer = label(body, "Time", "", muted, 0.456, 0.895, 0.088, 0.04)
		button(body, "Cancel", "CANCEL", P.Leave, 0.012, 0.866, 0.196, 0.104, cancel)
		if not editing or state.ready then
			button(body, "Unlock", "UNLOCK", P.SpeedNormal, 0.222, 0.866, 0.197, 0.104, function()
				send("Unlock")
			end)
		end
		if state.confirmed or (editing and state.ready) then
			label(body, "Waiting", "WAITING FOR @" .. state.partner, green, 0.555, 0.893, 0.43, 0.046)
		elseif editing then
			button(body, "Ready", "LOCK OFFER", P.AutoOn, 0.662, 0.866, 0.326, 0.104, function()
				send("Ready")
			end)
		else
			confirm = button(body, "Confirm", "REVIEW", P.AutoOff, 0.662, 0.866, 0.326, 0.104, function()
				if workspace:GetServerTimeNow() >= state.unlock then
					send("Confirm")
				end
			end)
		end
		refreshTime()
	end
	local heartbeat = RunService.Heartbeat:Connect(refreshTime)
	local events = Remote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "Notice" then
			notify(value)
		elseif kind == "End" then
			if state and state.id ~= value.id then
				return
			end
			invite.shade.Visible = false
			trade.shade.Visible = false
			trade.content:ClearAllChildren()
			invite.content:ClearAllChildren()
			inventory, selected, state = {}, nil, nil
			notify(value.message)
		elseif kind == "State" then
			if not state or state.id ~= value.id then
				toast.Visible = false
				Sound.play("ui_modal_open")
			end
			if value.bag then
				inventory = value.bag
				table.sort(inventory, function(a: Item, b: Item)
					if a.id == b.id then
						return a.key < b.key
					end
					return a.id < b.id
				end)
				tab, page = if inventory[1] then tabOf(inventory[1]) else tabs[1], 1
				selected = nil
			end
			if state and state.phase ~= value.phase then
				selected = nil
			elseif selected and fromPartner then
				selected = find(value.theirs, selected.key)
			end
			state = value
			render()
		end
	end)
	parent.Destroying:Connect(function()
		events:Disconnect()
		heartbeat:Disconnect()
	end)
end
return Menu
