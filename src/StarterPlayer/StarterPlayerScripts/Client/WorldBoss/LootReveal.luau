--!strict
local Features = game:GetService("ReplicatedStorage").Features
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local Icons = require(Features.UI.UiIcons)
local Bosses = require(Features.WorldBoss.WorldBossDefinitions)
local Gear = require(Features.Gear.GearDefinitions)
local Stats = require(Features.Gear.GearStats)
local UI = require(script.Parent.WorldUI)
local C, P = Theme.COLORS, Theme.PALETTES
local scale = UDim2.fromScale
local commas = Kit.withCommas
local left = Enum.TextXAlignment.Left
local right = Enum.TextXAlignment.Right
local Tween = game:GetService("TweenService")
local LootReveal = {}

local function fly(node: GuiObject, from: UDim2)
	local goal = node.Position
	node.Position = from
	Tween:Create(node, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Position = goal }):Play()
end

-- This screen is a receipt only. Closing during the animation never grants, cancels or repeats a roll.
local function reveal(layer: Frame, opened: any)
	local boss = Bosses.byBag[opened.bag]
	if not boss then
		return
	end
	local modal = Theme.modal({ name = "LootReveal", title = "LOOT BAG", parent = layer, size = scale(0.76, 0.78) })
	modal.shade.ZIndex = 10
	local root = modal.content
	local function close()
		Sound.play("ui_modal_close")
		modal.shade:Destroy()
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	UI.text(root, "Name", string.upper(boss.bagName) .. "  x" .. opened.opened, 0.05, 0.015, 0.9, 0.086, C.GoldLight)
	local bag = UI.image(root, "Bag", Icons.WorldBossBags[boss.bag], 0.3, 0.14, 0.4, 0.65)
	UI.show(modal)
	task.spawn(function()
		for i = 1, 7 do
			if not bag.Parent then
				return
			end
			bag.Rotation = if i % 2 == 1 then -i * 2 else i * 2
			task.wait(0.055)
		end
		if not bag.Parent then
			return
		end
		Sound.play("reveal_collect")
		Tween:Create(
			bag,
			TweenInfo.new(0.22),
			{ Size = scale(0.68, 1.1), Position = scale(0.16, -0.09), ImageTransparency = 1 }
		):Play()
		local sold = 0
		for _, piece in opened.pieces do
			sold += piece.soldGems
		end
		for i, reward in
			{ { Icons.Gem, opened.gems + sold }, { Icons.Ore, opened.ore }, { Icons.Emblem, opened.emblemTokens } }
		do
			local chip = UI.box(root, "Reward" .. i, 0.035 + (i - 1) * 0.319, 0.133, 0.292, 0.142, C.Steel, C.PlateTop)
			UI.image(chip, "Icon", reward[1] :: string, 0.025, 0.06, 0.28, 0.88)
			UI.text(chip, "Amount", "+" .. commas(reward[2] :: number), 0.32, 0.16, 0.64, 0.68, C.GoldLight)
			fly(chip, scale(0.355, 0.38))
		end
		local list = UI.list(root, "Pieces", 0.04, 0.32, 0.92, 0.48)
		local rows = math.min(3, opened.opened)
		list.CanvasSize = scale(0, list.Size.Y.Scale * opened.opened / rows)
		for index, piece in opened.pieces do
			local single = opened.opened == 1
			local h = 1 / opened.opened
			local id = piece.gearId
			local def = Gear[id]
			local grade = Stats.grade(piece.quality)
			local row = UI.box(list, "Drop" .. index, 0, (index - 1) * h, 0.98, 0.94 * h, nil, C.PlateBottom)
			UI.gear(row, id, 0.018, 0.09, if single then 0.224 else 0.13, 0.82)
			UI.text(
				row,
				"Piece",
				string.upper(def.name),
				if single then 0.27 else 0.17,
				0.13,
				if single then 0.47 else 0.56,
				if single then 0.29 else 0.36,
				C.White,
				left
			)
			UI.text(
				row,
				"Rarity",
				string.upper(def.rarity),
				if single then 0.27 else 0.17,
				0.55,
				if single then 0.225 else 0.27,
				0.29,
				C.Rarity[def.rarity],
				left
			)
			UI.text(
				row,
				"Grade",
				"GRADE " .. grade,
				if single then 0.52 else 0.46,
				0.55,
				0.2,
				0.29,
				Kit.GRADE_COLORS[grade],
				left
			)
			UI.text(
				row,
				"Kept",
				if piece.soldGems > 0 then "AUTO SOLD\n+" .. commas(piece.soldGems) .. " GEMS" else "KEPT",
				0.75,
				0.2,
				0.22,
				0.6,
				if piece.soldGems > 0 then C.GoldLight else C.EmeraldLight,
				right
			)
		end
		fly(list, scale(0.04, 0.52))
		local note = if opened.stopped ~= ""
			then opened.stopped
			else if sold > 0 then "SALE GEMS INCLUDED" else "ADDED TO YOUR BAG"
		UI.text(root, "Remaining", `{note}  •  {commas(opened.left)} LEFT`, 0.025, 0.833, 0.63, 0.112, C.OffWhite)
		UI.button(root, "Done", "DONE", 0.69, 0.82, 0.28, 0.147, P.AutoOn).root.Activated:Connect(close)
	end)
end

function LootReveal.create(layer: Frame)
	local queue = {}
	local showing = false
	local function paid(p: any)
		table.insert(queue, p)
		if showing then
			return
		end
		showing = true
		task.spawn(function()
			while #queue > 0 and layer.Parent do
				local payout = table.remove(queue, 1)
				local boss = Bosses.byId[payout.boss]
				local toast = UI.box(layer, "WorldPayout", 0.22, 0.045, 0.56, 0.145, C.Gold, C.PlateBottom)
				toast.ZIndex = 20
				UI.image(toast, "Bag", Icons.WorldBossBags[boss.bag], 0.02, 0.045, 0.16, 0.91)
				UI.text(
					toast,
					"Title",
					string.upper(boss.name) .. (if payout.fell then " HAS FALLEN!" else " ESCAPED"),
					0.19,
					0.08,
					0.78,
					0.4,
					C.GoldLight
				)
				local prize = if payout.bags == 0
					then "NO BAGS EARNED"
					else `+{payout.bags} {string.upper(boss.bagName)}{if payout.bags == 1 then "" else "S"}`
				UI.text(
					toast,
					"Prize",
					prize .. (if payout.fell then "" else " (HALF)"),
					0.19,
					0.53,
					0.78,
					0.33,
					C.White
				)
				fly(toast, scale(0.22, -0.16))
				Sound.play("prog_gems_clink")
				task.wait(3.4)
				toast:Destroy()
			end
			showing = false
		end)
	end
	return {
		paid = paid,
		opened = function(opened: any)
			reveal(layer, opened)
		end,
	}
end

return LootReveal
