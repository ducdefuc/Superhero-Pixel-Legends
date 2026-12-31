--!strict
-- The admin panel's last steps (docs/ADMIN_PANEL.md): how many of what was picked, and which grade for gear and pets, then
-- a question that says exactly what goes to whom, then the server's answer. Nothing is sent before that question's GIVE.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local AuctionKit = require(script.Parent.Parent.More.AuctionKit)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GrantArt = require(script.Parent.GrantArt)

type Entry = GrantCatalog.Entry
type Grant = GrantCatalog.Grant

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale
-- Seconds before the question's GIVE can be pressed, so a double tap on NEXT doesn't answer it.
local GIVE_AFTER = 0.7

export type GiveDialog = {
	open: (entry: Entry, toName: string) -> (),
	-- The server's answer to `onGive`.
	answered: (ok: boolean, line: string) -> (),
	close: () -> (),
}

local GiveDialog = {}

function GiveDialog.create(parent: Frame, onGive: (grant: Grant) -> ()): GiveDialog
	local shade = MenuKit.blankButton("GiveDialog", COLORS.Ink, at(-0.02, -0.02), at(1.04, 1.04), parent)
	shade.BackgroundTransparency = 0.2
	shade.ZIndex = 30
	shade.Visible = false
	local card = MoreKit.card("Card", at(0.17, 0.02), at(0.66, 0.96), shade, 31)
	-- (Taps on it stay on it.)
	card.Active = true
	MoreKit.trim(card, true)

	local page: Frame? = nil
	-- Which question is up, so an old one's timer leaves the next one alone.
	local shown = 0
	local waiting = false

	local function fresh(): Frame
		if page then
			page:Destroy()
		end
		shown += 1
		local made = MoreKit.frame("Page", at(0.035, 0.04), at(0.93, 0.92), card, 33)
		page = made
		return made
	end
	local function text(
		where: Frame,
		words: string,
		y: number,
		h: number,
		color: Color3?,
		x: number?,
		w: number?
	): TextLabel
		return SuperheroTheme.text(
			"Text",
			words,
			color or COLORS.White,
			at(x or 0, y),
			at(w or 1, h),
			where,
			{ strokeThickness = 1.8, zIndex = 35 }
		)
	end
	local function button(where: Frame, words: string, x: number, w: number, color: MoreKit.ButtonColor, run: () -> ())
		local made = MoreKit.button(words, words, at(x, 0.84), at(w, 0.16), where, color, 36)
		made.root.Activated:Connect(run)
		return made
	end

	local function close()
		shade.Visible = false
		if page then
			page:Destroy()
			page = nil
		end
	end

	local howMany: (entry: Entry, toName: string, count: number, grade: string) -> ()

	local function result(ok: boolean, line: string)
		waiting = false
		local where = fresh()
		text(
			where,
			if ok then "DONE" else "NOT GIVEN",
			0.1,
			0.16,
			if ok then COLORS.EmeraldLight else COLORS.CrimsonLight
		)
		text(where, line, 0.34, 0.34).TextWrapped = true
		button(where, "OK", 0.3, 0.4, "Blue", function()
			SoundPlayer.play("ui_click")
			close()
		end)
		SoundPlayer.play(if ok then "prog_gems_clink" else "ui_error")
	end

	local function question(entry: Entry, toName: string, grant: Grant)
		local where = fresh()
		local mine = shown
		text(where, "GIVE THIS?", 0, 0.11, COLORS.GoldLight)
		GrantArt.show(where, entry, at(0.36, 0.13), at(0.28, 0.27), 35)
		text(
			where,
			GrantCatalog.words(grant.kind, grant.id, grant.count, grant.grade),
			0.42,
			0.12,
			GrantArt.color(entry)
		)
		text(where, `TO {string.upper(toName)}`, 0.55, 0.12)
		text(where, "IT CAN'T BE TAKEN BACK", 0.7, 0.07, COLORS.CrimsonLight)
		button(where, "BACK", 0, 0.47, "Blue", function()
			SoundPlayer.play("ui_click")
			howMany(entry, toName, grant.count, grant.grade or "S")
		end)
		local ready = false
		local give
		give = button(where, "GIVE", 0.53, 0.47, "Slate", function()
			if not ready or waiting then
				return
			end
			waiting = true
			SoundPlayer.play("ui_click")
			local sending = fresh()
			text(sending, "SENDING...", 0.4, 0.14, COLORS.GoldLight)
			onGive(grant)
		end)
		task.delay(GIVE_AFTER, function()
			if shown == mine then
				ready = true
				give.setPalette(MoreKit.PALETTES.Green)
			end
		end)
	end

	howMany = function(entry: Entry, toName: string, count: number, grade: string)
		local where = fresh()
		local graded = GrantCatalog.isGraded(entry.kind)
		GrantArt.show(where, entry, at(0, 0), at(0.24, 0.32), 35)
		text(where, entry.name, 0.02, if entry.about == "" then 0.26 else 0.14, GrantArt.color(entry), 0.27, 0.73)
		if entry.about ~= "" then
			text(where, entry.about, 0.18, 0.12, COLORS.OffWhite, 0.27, 0.73).TextWrapped = true
		end
		local y = if graded then 0.37 else 0.44
		local most = if entry.most == 1 then "ONLY ONE FITS" else `HOW MANY? UP TO {GrantCatalog.commas(entry.most)}`
		text(where, most, y, 0.075, COLORS.GoldLight)
		local box = AuctionKit.field(where, "1", tostring(count), 0.25, y + 0.09, 0.5, 0.15, true)
		-- Typing starts from what's there: a tap on the field mustn't lose it.
		box.ClearTextOnFocus = false
		local problem = text(where, "", 0.755, 0.065, COLORS.CrimsonLight)
		local function step(by: number)
			local now = tonumber(box.Text) or 0
			box.Text = tostring(math.clamp(now + by, 1, entry.most))
			SoundPlayer.play("ui_click")
		end
		if entry.most > 1 then
			for _, spec in { { "-", 0.08, -1 }, { "+", 0.78, 1 } } :: { { any } } do
				local made =
					MoreKit.button(spec[1], spec[1], at(spec[2], y + 0.09), at(0.14, 0.15), where, "Cobalt", 36)
				made.root.Activated:Connect(function()
					step(spec[3])
				end)
			end
		else
			box.TextEditable = false
		end
		local chosen = grade
		if graded then
			local buttons = {}
			text(where, "GRADE", 0.65, 0.085, COLORS.GoldLight, 0, 0.2)
			for index, name in GrantCatalog.GRADES do
				local made = MoreKit.button(
					`Grade{name}`,
					name,
					at(0.22 + (index - 1) * 0.157, 0.635),
					at(0.145, 0.115),
					where,
					if name == chosen then "Gold" else "Cobalt",
					36
				)
				buttons[name] = made
				made.root.Activated:Connect(function()
					chosen = name
					for other, one in buttons do
						one.setPalette(MoreKit.PALETTES[if other == name then "Gold" else "Cobalt"])
					end
					SoundPlayer.play("ui_filter")
				end)
			end
		end
		button(where, "BACK", 0, 0.47, "Blue", function()
			SoundPlayer.play("ui_click")
			close()
		end)
		button(where, "NEXT", 0.53, 0.47, "Green", function()
			local grant, why = GrantCatalog.check({
				kind = entry.kind,
				id = entry.id,
				count = tonumber(box.Text),
				grade = if graded then chosen else nil,
			})
			if grant == nil then
				problem.Text = why
				SoundPlayer.play("ui_error")
				return
			end
			SoundPlayer.play("ui_click")
			question(entry, toName, grant)
		end)
	end

	return {
		open = function(entry: Entry, toName: string)
			if waiting then
				return
			end
			shade.Visible = true
			howMany(entry, toName, 1, "S")
		end,
		answered = function(ok: boolean, line: string)
			if waiting then
				result(ok, line)
			end
		end,
		-- (A grant that's on its way still gets its answer.)
		close = function()
			if not waiting then
				close()
			end
		end,
	}
end

return GiveDialog
