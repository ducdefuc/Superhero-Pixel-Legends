--!strict
local F = game:GetService("ReplicatedStorage").Features
local Tradeable = require(F.Auction.Tradeable)
local C = require(F.Auction.AuctionConfig)
local Rules = require(F.Auction.AuctionRules)
local Shop = require(F.Shop.ShopConfig)
local Heroes = require(F.Heroes.HeroDefinitions)
local Icons = require(F.UI.UiIcons)
local StatusEffects = require(F.Battle.StatusEffects)
local More = require(script.Parent.MoreKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local K = require(script.Parent.AuctionKit)
local text, button, fmt = K.text, K.button, K.format
local at = UDim2.fromScale
local P = Theme.COLORS
local Forms = {}
Forms.price = "+1 SLOT  R$ " .. Shop.AUCTION_SLOT_PRICE
-- The time picked in SELL (its place in C.DURATIONS), kept for the next item.
local picked = table.find(C.DURATIONS, C.DURATION) or 1
local times = {}
for index, seconds in C.DURATIONS do
	-- "12 HOUR", not "12 HOURS": the shorter word leaves bigger letters on a phone.
	times[index] = string.gsub(Rules.lasts(seconds), "HOURS", "HOUR")
end

function Forms.details(panel, item, close)
	local name, color, kind = K.describe(item)
	K.picture(panel, item, 0.054, 0.072, 0.227, 0.303, close)
	text(panel, name, 0.32, 0.068, 0.625, 0.092, color, true)
	text(panel, kind .. K.quantity(item), 0.32, 0.186, 0.625, 0.061, P.GoldLight, true)
	local lines = K.details(item)
	text(panel, string.upper(lines[1]), 0.32, 0.288, 0.625, 0.059, P.White, true)
	for i = 2, #lines do
		local line = text(
			panel,
			StatusEffects.richText(lines[i], true),
			0.055,
			0.399 + (i - 2) * 0.128,
			0.89,
			0.113,
			if i == 2 then P.CyanLight else P.White,
			true
		)
		line.RichText = true
		StatusTip.attach(line)
	end
	button(panel, "BACK", 0.32, 0.803, 0.36, 0.136, "Slate", close)
end

function Forms.bid(panel, row, gems, timer, submit, close)
	local item = row.item
	local name, color, kind = K.describe(item)
	K.picture(panel, item, 0.053, 0.085, 0.23, 0.43, function() end)
	text(panel, name, 0.317, 0.082, 0.64, 0.105, color, true)
	text(panel, kind .. K.quantity(item) .. "   /   " .. row.owner, 0.32, 0.222, 0.45, 0.06, P.White, true)
	timer(panel, row.ends, 0.79, 0.211, 0.155, 0.076)
	text(panel, if row.bids == 0 then "START" else "CURRENT BID", 0.316, 0.337, 0.302, 0.058, P.Muted)
	text(panel, "MINIMUM BID", 0.65, 0.337, 0.295, 0.058, P.Muted)
	text(panel, fmt(math.max(row.bid, row.start)), 0.316, 0.413, 0.302, 0.09, P.GoldLight)
	text(panel, fmt(Rules.minimum(row)), 0.65, 0.413, 0.295, 0.09, P.CyanLight)
	local field = K.field(panel, "AMOUNT", tostring(Rules.minimum(row)), 0.06, 0.563, 0.53, 0.112, true)
	button(panel, "RAISE 10%", 0.625, 0.56, 0.317, 0.113, "Blue", function()
		field.Text = tostring(Rules.minimum(row, true))
	end)
	local balance = text(panel, "", 0.06, 0.705, 0.88, 0.057)
	text(panel, "BIDS CAN'T BE TAKEN BACK", 0.075, 0.782, 0.85, 0.047, P.CrimsonLight)
	button(panel, "CANCEL", 0.06, 0.854, 0.29, 0.108, "Red", close)
	local place = Theme.arcadeButton({
		name = "PlaceBid",
		text = "PLACE BID",
		icon = Icons.Gem,
		position = at(0.38, 0.854),
		size = at(0.56, 0.108),
		parent = panel,
		zIndex = panel.ZIndex + 5,
		palette = More.PALETTES.Green,
	})
	local function update()
		local n = tonumber(field.Text) or 0
		balance.Text = "YOUR GEMS  " .. fmt(gems) .. "     /     LEFT  " .. fmt(gems - n)
		local valid = n <= gems and Rules.amount(n) and n >= Rules.minimum(row)
		balance.TextColor3 = if valid then P.EmeraldLight else P.CrimsonLight
		place.setPalette(if valid then More.PALETTES.Green else More.PALETTES.Slate)
		place.setText("PLACE BID  " .. fmt(n))
	end
	field:GetPropertyChangedSignal("Text"):Connect(update)
	update()
	place.root.Activated:Connect(function()
		submit("Bid", { id = row.id, version = row.version, amount = tonumber(field.Text) or 0 })
	end)
	return function(n: number)
		if gems ~= n then
			gems = n
			update()
		end
	end
end

function Forms.sell(root, v, inspect, submit)
	local selected = nil
	local function pick(item)
		root:ClearAllChildren()
		local panel = More.card("Sale", at(0.01, 0.009), at(0.98, 0.98), root, 8)
		More.trim(panel, true)
		if not item then
			text(panel, "SELECT AN ITEM", 0.11, 0.41, 0.78, 0.09, P.GoldLight)
			text(panel, "TO CREATE A LISTING", 0.1, 0.54, 0.8, 0.059, P.Muted)
			return
		end
		local name, color, kind = K.describe(item)
		local single = Tradeable.singleLot(item)
		local x = if single then 0.355 else 0.297
		local width = 0.947 - x
		K.picture(panel, item, 0.044, 0.061, if single then 0.271 else 0.215, if single then 0.33 else 0.225, function()
			inspect(item)
		end)
		text(panel, name, x, if single then 0.084 else 0.057, width, 0.083, color, true)
		text(panel, kind, x, if single then 0.205 else 0.16, width, 0.052, P.Muted, true)
		local lines = K.details(item)
		local about = lines[2] or lines[1]
		-- A piece of gear's four to six stats take the whole space down to the price.
		local long = single and #about > 48
		local detail = text(
			panel,
			StatusEffects.richText(about, true),
			x,
			if long then 0.264 elseif single then 0.3 else 0.226,
			width,
			if long then 0.142 elseif single then 0.084 else 0.054,
			P.White,
			true
		)
		detail.RichText = true
		StatusTip.attach(detail)
		local count = 1
		if not single then
			local qty = text(panel, "", 0.04, 0.32, 0.406, 0.072, P.White)
			local function change(n)
				count = math.clamp(n, 1, item.count)
				qty.Text = "QTY  " .. count .. " / " .. item.count
			end
			change(1)
			if item.count > 1 then
				button(panel, "-", 0.47, 0.308, 0.12, 0.09, "Blue", function()
					change(count - 1)
				end)
				button(panel, "+", 0.611, 0.308, 0.12, 0.09, "Blue", function()
					change(count + 1)
				end)
				button(panel, "MAX", 0.75, 0.308, 0.203, 0.09, "Gold", function()
					change(item.count)
				end)
			end
		end
		text(panel, "STARTING PRICE", 0.054, 0.418, 0.48, 0.048, P.GoldLight, true)
		text(panel, `{C.CUT}% HOUSE CUT`, 0.56, 0.418, 0.388, 0.048, P.Muted)
		local price = K.field(panel, "GEMS", "", 0.055, 0.476, 0.567, 0.094, true)
		button(panel, "1 GEM", 0.65, 0.473, 0.299, 0.096, "Blue", function()
			price.Text = "1"
		end)
		text(panel, "AUCTION TIME", 0.054, 0.588, 0.6, 0.048, P.GoldLight, true)
		local bar = More.tabBar(panel, times, at(0.042, 0.645), at(0.916, 0.115), function(index)
			picked = index
		end, "Slate")
		for _, time in bar.buttons do
			-- The buttons are narrow: their words get nearly the whole width.
			time.label.Position = at(0.05, time.label.Position.Y.Scale)
			time.label.Size = at(0.9, time.label.Size.Y.Scale)
		end
		bar.select(picked)
		local wearer = if item.equipped then Heroes[item.equipped] else nil
		if wearer then
			text(
				panel,
				"TAKEN OFF " .. string.upper(wearer.name) .. " WHEN LISTED",
				0.05,
				0.774,
				0.9,
				0.042,
				P.CrimsonLight
			)
		end
		if v.used >= v.slots then
			if v.canBuySlot then
				text(panel, "ALL SLOTS IN USE", 0.04, 0.862, 0.39, 0.057, P.CrimsonLight)
				button(panel, Forms.price, 0.45, 0.829, 0.5, 0.12, "Gold", function()
					submit("Slot", { id = "" })
				end)
			else
				text(panel, "ALL SLOTS IN USE", 0.07, 0.852, 0.86, 0.074, P.CrimsonLight)
			end
		else
			button(panel, "LIST", 0.16, 0.829, 0.68, 0.12, "Green", function()
				submit("List", {
					id = item.key,
					count = count,
					price = tonumber(price.Text) or 0,
					lasts = C.DURATIONS[picked],
					wearer = item.equipped,
				})
			end)
		end
	end
	pick(nil)
	return function(item, slot)
		if selected and selected.Parent then
			if selected == slot then
				inspect(item)
				return
			end
			selected:FindFirstChild("Selection"):Destroy()
		end
		selected = slot
		local border = Theme.stroke(slot, P.GoldLight, 3)
		border.Name = "Selection"
		pick(item)
	end
end
return Forms
