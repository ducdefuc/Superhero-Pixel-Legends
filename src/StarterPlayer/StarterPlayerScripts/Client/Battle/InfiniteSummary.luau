--!strict
-- Stats reset per wave. Keep the last Infinite run available across menu changes.
local Kit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Types = require(game:GetService("ReplicatedStorage").Features.PlayerData.PlayerDataTypes)
local P, C, scale = Theme.PALETTES, Theme.COLORS, UDim2.fromScale
local Icons = require(game:GetService("ReplicatedStorage").Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Summary = {}
local function empty()
	return { wave = 0, best = 0, bosses = 0, gems = 0, xp = 0, eggs = 0, tokens = 0, small = 0, medium = 0 }
end

function Summary.create(layer: Frame, statsPanel: Frame, edit: () -> ())
	local active = empty()
	local last = empty()
	local serial = 0
	local dismiss: (() -> ())? = nil
	local function review()
		if dismiss then
			return
		end
		local s = last
		local function done()
			dismiss = nil
		end
		local function receipt(body: Frame)
			local function addTile(
				title: string,
				value: number,
				image: string?,
				color: Color3,
				col: number,
				row: number
			)
				local position = scale(0.034 + col * 0.318, 0.04 + row * 0.237)
				local tile = MenuKit.frame(title, C.Inset, position, scale(0.295, 0.206), body)
				tile.ZIndex = 22
				Theme.corner(tile, 4)
				Theme.stroke(tile, color, 1.4)
				Theme.gradient(tile, color:Lerp(Color3.new(1, 1, 1), 0.6), Color3.new(1, 1, 1), 90)
				Theme.text(
					"Title",
					title,
					color,
					scale(0.035, 0.045),
					scale(0.93, 0.34),
					tile,
					{ strokeThickness = 1.2, zIndex = 23 }
				)
				if image then
					local icon = Theme.icon("Icon", image, scale(0.10, 0.45), scale(0.26, 0.46), tile, false)
					icon.ZIndex = 23
				end
				Theme.text(
					"Count",
					Theme.withCommas(value),
					C.White,
					scale(if image then 0.37 else 0.05, 0.43),
					scale(if image then 0.57 else 0.9, 0.50),
					tile,
					{ strokeThickness = 1.5, zIndex = 23 }
				)
			end
			addTile("WAVE", s.wave, nil, C.CyanLight, 0, 0)
			addTile("BEST", s.best, nil, C.GoldLight, 1, 0)
			addTile("BOSSES", s.bosses, nil, C.CrimsonLight, 2, 0)
			addTile("GEMS", s.gems, Icons.Gem, C.CyanLight, 0, 1)
			addTile("XP", s.xp, nil, C.EmeraldLight, 1, 1)
			addTile("EGGS", s.eggs, Icons.Pets.EggIcon, C.GoldLight, 2, 1)
			addTile("TOKENS", s.tokens, Icons.Emblem, C.PurpleLight, 0, 2)
			addTile("SMALL SCROLLS", s.small, Icons.Scrolls.small, C.OffWhite, 1, 2)
			addTile("MEDIUM SCROLLS", s.medium, Icons.Scrolls.medium, C.CobaltLight, 2, 2)
		end
		dismiss = Kit.dialog(layer, "LAST INFINITE RUN", receipt, {}, {
			{ label = "BACK", palette = P.SpeedNormal, go = done },
			{
				label = "EDIT TEAM",
				palette = P.AutoOn,
				go = function()
					done()
					edit()
				end,
			},
		}, done)
	end
	local button = Kit.button(statsPanel, "LastRun", "LAST RUN", 0.56, 0.012, 0.405, 0.091, P.SpeedNormal, review)
	local toast = Kit.button(layer, "ReviewRun", "REVIEW RUN", 0.33, 0.635, 0.34, 0.078, P.SpeedNormal, review)
	toast.root.Visible = false
	button.root.Visible = false
	local function hide()
		serial += 1
		toast.root.Visible = false
		if dismiss then
			dismiss()
			dismiss = nil
		end
	end
	local function finish(wave: number, best: number)
		active.wave = wave
		active.best = best
		last = active
		active = empty()
		serial += 1
		local token = serial
		button.root.Visible = true
		toast.setText(`WAVE {wave}  •  BEST {best}  >`)
		toast.root.Visible = true
		task.delay(5, function()
			if serial == token then
				toast.root.Visible = false
			end
		end)
	end
	local function credit(r: Types.WaveRewards)
		active.gems += r.gems
		active.xp += r.xp
		active.eggs += r.eggs
		active.tokens += r.emblemTokens
		active.small += r.smallScrolls
		active.medium += r.mediumScrolls
	end
	return {
		finish = finish,
		credit = credit,
		boss = function()
			active.bosses += 1
		end,
		load = function(infinite: boolean)
			if not infinite then
				hide()
			end
			button.root.Visible = infinite and last.wave > 0
		end,
	}
end
return Summary
