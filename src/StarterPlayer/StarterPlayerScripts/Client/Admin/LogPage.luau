--!strict
-- LOG in the admin panel (docs/ADMIN_PANEL.md): a month of what admins gave, newest first, with who gave it to whom and
-- what became of it. The arrows go to the months before.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale

local MONTHS = {
	"JANUARY",
	"FEBRUARY",
	"MARCH",
	"APRIL",
	"MAY",
	"JUNE",
	"JULY",
	"AUGUST",
	"SEPTEMBER",
	"OCTOBER",
	"NOVEMBER",
	"DECEMBER",
}
-- What each state (AdminLog.State) says, and its color.
local STATES: { [string]: { text: string, color: Color3 } } = {
	Sent = { text = "ON ITS WAY", color = COLORS.GoldLight },
	Waiting = { text = "WAITS FOR ROOM", color = COLORS.GoldLight },
	Given = { text = "GIVEN", color = COLORS.EmeraldLight },
	Failed = { text = "NOT GIVEN", color = COLORS.CrimsonLight },
}
-- Rows made in one frame.
local ROWS_A_FRAME = 20

local LogPage = {}

-- Returns what to call when the page comes up.
function LogPage.create(page: Frame, scale: UIScale): () -> ()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminGive") :: RemoteEvent
	local back = 0
	local filling = 0

	local title = SuperheroTheme.text("Month", "", COLORS.GoldLight, at(0.3, 0.02), at(0.4, 0.09), page, {
		strokeThickness = 2,
		zIndex = 8,
	})
	local older = MoreKit.button("Older", "<", at(0.18, 0), at(0.09, 0.13), page, "Cobalt")
	local newer = MoreKit.button("Newer", ">", at(0.73, 0), at(0.09, 0.13), page, "Cobalt")
	local list = MoreKit.list(page, at(0, 0.16), at(1, 0.84), scale, 0.085, 40, 74)
	local note = SuperheroTheme.text("Note", "", COLORS.Muted, at(0.1, 0.45), at(0.8, 0.08), page, {
		strokeThickness = 1.6,
		zIndex = 8,
	})

	local function clear()
		filling += 1
		for _, child in list.frame:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		list.frame.CanvasPosition = Vector2.zero
	end
	local function ask()
		clear()
		note.Text = "LOADING..."
		remote:FireServer("Log", back)
	end

	local function row(entry: any, order: number)
		local plate = MoreKit.plate(`Row{order}`, at(0, 0), at(1, 0), list.frame, 7)
		plate.LayoutOrder = order
		local function text(words: string, x: number, y: number, w: number, h: number, color: Color3, right: boolean?)
			SuperheroTheme.text("Text", words, color, at(x, y), at(w, h), plate, {
				align = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
				strokeThickness = 1.4,
				zIndex = 9,
			})
		end
		local state = STATES[entry.state] or STATES.Sent
		text(GrantCatalog.words(entry.kind, entry.item, entry.count, entry.grade), 0.015, 0.1, 0.5, 0.42, COLORS.White)
		text(`{string.upper(entry.byName)} TO {string.upper(entry.toName)}`, 0.015, 0.57, 0.6, 0.33, COLORS.OffWhite)
		text(
			if entry.state == "Failed" and entry.why then `{state.text}: {entry.why}` else state.text,
			0.53,
			0.1,
			0.455,
			0.42,
			state.color,
			true
		)
		local time = DateTime.fromUnixTimestamp(entry.at):FormatLocalTime("D MMM  HH:mm", "en-us")
		text(string.upper(time), 0.63, 0.57, 0.355, 0.33, COLORS.Muted, true)
	end

	remote.OnClientEvent:Connect(function(action: string, value: any, line: any)
		if action ~= "Log" then
			return
		end
		clear()
		if value == nil then
			note.Text = tostring(line)
			return
		end
		back = value.back
		local year, month = string.match(value.month, "^(%d+)%-(%d+)$")
		title.Text = `{MONTHS[tonumber(month) or 1]} {year}`
		newer.root.Visible = back > 0
		note.Text = if #value.entries == 0 then "NOTHING WAS GIVEN THIS MONTH" else ""
		local mine = filling
		task.spawn(function()
			for index, entry in value.entries do
				if filling ~= mine then
					return
				end
				row(entry, index)
				if index % ROWS_A_FRAME == 0 then
					list.layout()
					task.wait()
				end
			end
			list.layout()
		end)
	end)
	older.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		back += 1
		ask()
	end)
	newer.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		back = math.max(back - 1, 0)
		ask()
	end)

	return function()
		back = 0
		ask()
	end
end

return LogPage
