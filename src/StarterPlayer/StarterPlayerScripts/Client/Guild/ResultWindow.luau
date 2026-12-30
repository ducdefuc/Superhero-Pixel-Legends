--!strict
-- What a fight against the guild boss did: the damage it dealt the shared HP, the boss's level after it and its reward.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text

-- As the server sends it ("GuildBossResult").
export type Result = {
	ending: string,
	boss: string,
	damage: number,
	best: boolean,
	-- Its level when the fight began and when it ended.
	from: number,
	to: number,
	prize: GuildConfig.Prize?,
	valor: number,
}

local TITLES: { [string]: string } = {
	Defeated = "YOUR TEAM FELL",
	Time = "TIME'S UP!",
	Closed = "THE SEASON IS OVER",
}

local ResultWindow = {}

-- `onDone`: the player goes back. `onAgain`: another fight. `onMore`: they want more fights, with none left. `show`: with
-- the fights left (setLeft: as they change) and ELITE's part of the VALOR.
function ResultWindow.create(
	layer: Frame,
	onDone: () -> (),
	onAgain: () -> (),
	onMore: () -> ()
): {
	show: (result: Result, left: number, bonus: number) -> (),
	setLeft: (left: number) -> (),
	hide: () -> (),
	isOpen: () -> boolean,
}
	local modal = SuperheroTheme.modal({ name = "GuildBossResult", title = "", parent = layer, size = at(0.5, 0.62) })
	modal.shade.ZIndex = 44
	GuildTheme.dress(modal)
	local content = modal.content
	local what = text(content, "What", "", LOOK.Soft, 0.1, 0.05, 0.8, 0.075)
	local damage = text(content, "Damage", "", LOOK.Gold, 0.05, 0.135, 0.9, 0.19)
	local best = text(content, "Best", "", C.EmeraldLight, 0.1, 0.335, 0.8, 0.075)
	local standing = text(content, "Standing", "", C.CrimsonLight, 0.05, 0.42, 0.9, 0.075)
	local strip: Frame? = nil
	local done = MoreKit.button("Done", "DONE", at(0.05, 0.79), at(0.42, 0.18), content, "Green", 9)
	local again = MoreKit.button("Again", "FIGHT AGAIN", at(0.53, 0.79), at(0.42, 0.18), content, "Red", 9)
	local ready = true
	local function hide()
		modal.shade.Visible = false
	end
	local function leave()
		SoundPlayer.play("ui_modal_close")
		hide()
		onDone()
	end
	done.root.Activated:Connect(leave)
	modal.closeButton.root.Activated:Connect(leave)
	again.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		if ready then
			onAgain()
		else
			onMore()
		end
	end)
	local function setLeft(left: number)
		ready = left > 0
		again.setText(if ready then "FIGHT AGAIN" else "GET MORE")
		again.setPalette(MoreKit.PALETTES[if ready then "Red" else "Gold"])
	end
	return {
		show = function(result: Result, left: number, bonus: number)
			modal.titleLabel.Text = TITLES[result.ending] or "FIGHT OVER"
			local boss = GuildBoss.byId[result.boss]
			what.Text = `DAMAGE TO {if boss then string.upper(boss.name) else "THE BOSS"}`
			damage.Text = GuildText.short(result.damage)
			best.Text = if result.best then "YOUR BEST FIGHT THIS SEASON!" else ""
			local fell = result.to > result.from
			standing.Text = if fell
				then `IT WENT DOWN! NOW IT'S LEVEL {result.to}`
				else `IT STILL STANDS AT LEVEL {result.from}`
			standing.TextColor3 = if fell then C.CrimsonLight else LOOK.Soft
			if strip then
				strip:Destroy()
			end
			local parts = GuildKit.prizeParts(result.prize or {}, result.valor, bonus)
			strip = GuildKit.prizeStrip(content, parts, at(0.14, 0.53), at(0.72, 0.19), 9, true)
			setLeft(left)
			modal.shade.Visible = true
			SoundPlayer.play("ui_modal_open")
		end,
		setLeft = setLeft,
		hide = hide,
		isOpen = function(): boolean
			return modal.shade.Visible
		end,
	}
end

return ResultWindow
