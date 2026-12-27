--!strict
-- Everything a hidden AUTO RECRUIT has given (AutoTally), opened from its plate over the RECRUIT portal
-- (AutoChip): the lineup of the RECRUIT RESULTS screen with one spot per hero, best first, how many times
-- each came, and pages of 50. The run goes on behind it, and the list with it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AutoTally = require(ReplicatedStorage.Features.Summon.AutoTally)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SummonReveal = require(script.Parent.SummonReveal)

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

local PAGE = 50
-- The grid by how many heroes there are, up to a page: few heroes stand bigger.
local GRIDS = {
	{ most = 10, columns = 5, rows = 2 },
	{ most = 21, columns = 7, rows = 3 },
	{ most = PAGE, columns = 10, rows = 5 },
}
-- Degrees a second the rings behind the big rarities turn.
local RING_SPEED = 30

type Slot = { key: string, frame: Frame, rings: { ImageLabel }, count: TextLabel, pill: Frame }

export type View = {
	modal: SuperheroTheme.Modal,
	header: TextLabel,
	status: TextLabel,
	grid: Frame,
	pager: Frame,
	pageLabel: TextLabel,
	stop: SuperheroTheme.ArcadeButton,
	slots: { Slot },
	page: number,
	tally: AutoTally.Tally,
	turning: RBXScriptConnection?,
}

local AutoResults = {}

local function clearFrom(view: View, first: number)
	for index = #view.slots, first, -1 do
		view.slots[index].frame:Destroy()
		table.remove(view.slots, index)
	end
end

local function buildSlot(view: View, entry: AutoTally.Entry, key: string, position: UDim2, size: UDim2): Slot
	local outcome, words = AutoTally.outcome(entry)
	local rings: { ImageLabel } = {}
	local frame = SummonReveal.lineupSlot(
		view.grid,
		position,
		size,
		{ heroId = entry.heroId, outcome = outcome, grade = entry.grade, pity = false },
		rings,
		words
	)
	local pill = Instance.new("Frame")
	pill.Name = "Count"
	-- By the hero's shoulder.
	pill.Position = UDim2.fromScale(0.66, 0.04)
	pill.Size = UDim2.fromScale(0.3, 0.2)
	pill.BackgroundColor3 = COLORS.Ink
	pill.BorderSizePixel = 0
	pill.ZIndex = 8
	pill.Parent = frame
	SuperheroTheme.corner(pill, 3)
	SuperheroTheme.stroke(pill, COLORS.Gold, 1)
	local count = SuperheroTheme.text(
		"Text",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		pill,
		{ strokeThickness = 1.4, zIndex = 9 }
	)
	return { key = key, frame = frame, rings = rings, count = count, pill = pill }
end

local function render(view: View)
	local entries = AutoTally.sorted(view.tally)
	local pages = math.max(1, math.ceil(#entries / PAGE))
	view.page = math.clamp(view.page, 1, pages)
	view.header.Text = AutoTally.summary(view.tally, SuperheroTheme.withCommas)
	view.pager.Visible = pages > 1
	view.pageLabel.Text = `{view.page}/{pages}`

	local grid = GRIDS[#GRIDS]
	for _, each in GRIDS do
		if #entries <= each.most then
			grid = each
			break
		end
	end
	local first = (view.page - 1) * PAGE
	local shown = math.min(#entries - first, PAGE)
	for index = 1, shown do
		local entry = entries[first + index]
		local _, words = AutoTally.outcome(entry)
		-- A spot is only built again when it shows something else: its count changes all the time.
		local key = `{entry.heroId} {words} {grid.columns}`
		local slot = view.slots[index]
		if slot == nil or slot.key ~= key then
			local column, row = (index - 1) % grid.columns, (index - 1) // grid.columns
			if slot then
				slot.frame:Destroy()
			end
			slot = buildSlot(
				view,
				entry,
				key,
				UDim2.fromScale((column + 0.5) / grid.columns, (row + 0.5) / grid.rows),
				UDim2.fromScale(0.94 / grid.columns, 0.92 / grid.rows)
			)
			view.slots[index] = slot
		end
		slot.count.Text = `x{SuperheroTheme.withCommas(entry.count)}`
		slot.pill.Visible = entry.count > 1
	end
	clearFrom(view, shown + 1)
end

local function close(view: View)
	if not view.modal.shade.Visible then
		return
	end
	if view.turning then
		view.turning:Disconnect()
		view.turning = nil
	end
	view.modal.shade.Visible = false
	clearFrom(view, 1)
	SoundPlayer.play("ui_modal_close")
end

-- `onStop`: STOP AUTO was tapped.
function AutoResults.create(menuLayer: Frame, onStop: () -> ()): View
	local modal = SuperheroTheme.modal({
		name = "AutoResults",
		title = "RECRUIT RESULTS",
		parent = menuLayer,
		size = UDim2.fromScale(0.88, 0.84),
	})
	local content = modal.content
	local header = SuperheroTheme.text(
		"Summary",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.02, 0.008),
		UDim2.fromScale(0.96, 0.052),
		content,
		{ strokeThickness = 2, zIndex = 6 }
	)

	local function frame(name: string, position: UDim2, size: UDim2): Frame
		local made = Instance.new("Frame")
		made.Name = name
		made.BackgroundTransparency = 1
		made.Position = position
		made.Size = size
		made.ZIndex = 6
		made.Parent = content
		return made
	end
	local grid = frame("Heroes", UDim2.fromScale(0, 0.075), UDim2.fromScale(1, 0.825))
	local pager = frame("Pager", UDim2.fromScale(0.36, 0.918), UDim2.fromScale(0.28, 0.082))

	local status = SuperheroTheme.text(
		"Status",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.005, 0.935),
		UDim2.fromScale(0.33, 0.045),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)
	local stop = SuperheroTheme.arcadeButton({
		name = "Stop",
		text = "STOP AUTO",
		position = UDim2.fromScale(1, 0.918),
		size = UDim2.fromScale(0.22, 0.082),
		anchor = Vector2.new(1, 0),
		parent = content,
		palette = PALETTES.Leave,
		zIndex = 7,
	})

	local view: View
	local function turn(name: string, text: string, x: number, step: number)
		local button = SuperheroTheme.arcadeButton({
			name = name,
			text = text,
			position = UDim2.fromScale(x, 0),
			size = UDim2.fromScale(0.28, 1),
			parent = pager,
			palette = SuperheroTheme.BUTTONS.Cobalt,
			zIndex = 7,
		})
		button.root.Activated:Connect(function()
			local pages = math.max(1, math.ceil(#AutoTally.sorted(view.tally) / PAGE))
			view.page = (view.page - 1 + step) % pages + 1
			SoundPlayer.play("ui_tab")
			render(view)
		end)
	end
	turn("Prev", "<", 0, -1)
	turn("Next", ">", 0.72, 1)
	local pageLabel = SuperheroTheme.text(
		"Page",
		"1/1",
		COLORS.White,
		UDim2.fromScale(0.3, 0.16),
		UDim2.fromScale(0.4, 0.6),
		pager,
		{ strokeThickness = 1.8, zIndex = 7 }
	)

	view = {
		modal = modal,
		header = header,
		status = status,
		grid = grid,
		pager = pager,
		pageLabel = pageLabel,
		stop = stop,
		slots = {},
		page = 1,
		tally = AutoTally.new(),
		turning = nil,
	}
	stop.root.Activated:Connect(function()
		SoundPlayer.play("ui_toggle_off")
		onStop()
	end)
	modal.closeButton.root.Activated:Connect(function()
		close(view)
	end)
	modal.shade.Activated:Connect(function()
		close(view)
	end)
	return view
end

-- Opens the list of `tally` on its first page.
function AutoResults.open(view: View, tally: AutoTally.Tally)
	view.tally = tally
	view.page = 1
	render(view)
	view.modal.shade.Visible = true
	view.modal.panelScale.Scale = 0.92
	TweenService:Create(view.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	if view.turning == nil then
		view.turning = RunService.RenderStepped:Connect(function(dt)
			for _, slot in view.slots do
				for _, ring in slot.rings do
					ring.Rotation = (ring.Rotation + dt * RING_SPEED) % 360
				end
			end
		end)
	end
end

-- More came in: an open list shows it.
function AutoResults.update(view: View)
	if view.modal.shade.Visible then
		render(view)
	end
end

-- Whether the run goes on; `why` it ended if not.
function AutoResults.setRunning(view: View, running: boolean, why: string?)
	view.stop.root.Visible = running
	view.status.Text = if running then "AUTO RECRUIT IS RUNNING" else why or ""
	view.status.TextColor3 = if running then COLORS.EmeraldLight else COLORS.GoldLight
end

return AutoResults
