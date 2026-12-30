--!strict
-- The secret boss shows up in Infinite (docs/BOSS_FIGHTS.md, "The secret boss"): the battle stands still while this
-- asks whether to FIGHT or IGNORE him. The server owns the clock (Server/SecretBoss/SecretBossOffer); this shows it.
-- MORE INFO (SecretBossInfo) stops it once. The pop-up never opens over another menu: it waits for that to close, and
-- a notice at the top says he's there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Features = ReplicatedStorage.Features

local SecretBoss = require(Features.SecretBoss.SecretBoss)
local SpriteSheets = require(Features.Sprites.SpriteSheets)
local UiIcons = require(Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local DuckStage = require(script.Parent.DuckStage)
local SecretBossInfo = require(script.Parent.SecretBossInfo)

local C, B, scale = Theme.COLORS, Theme.BUTTONS, UDim2.fromScale
-- He can pop up under a finger that was tapping the battle: no button counts for this long.
local GUARD = 0.5

export type Callbacks = {
	-- Whether a menu is open over the battle.
	covered: () -> boolean,
	-- Whether the player paused the battle, which holds his clock too.
	paused: () -> boolean,
	-- "Seen", "Info" (open or closed), "Fight" or "Ignore", for the server.
	answer: (what: string, open: boolean?) -> (),
	-- The player's data, for the chances on MORE INFO.
	owner: () -> any,
}
export type Prompt = {
	-- He showed up, with this many seconds to choose.
	show: (seconds: number) -> (),
	-- He's gone, or his fight began.
	gone: () -> (),
}

local SecretBossPrompt = {}

function SecretBossPrompt.create(layer: Frame, callbacks: Callbacks): Prompt
	-- Counts his visits, so an old one's clock stops.
	local visit = 0
	local left, reading, read = 0, 0, false
	local close: (() -> ())? = nil
	local tick: (() -> ())? = nil

	-- The notice while a menu is open (RevivePrompt knows its name: it covers nothing).
	local notice = MenuKit.frame("SecretBossNotice", C.NavyBottom, scale(0.29, 0.1), scale(0.42, 0.085), layer)
	notice.Visible = false
	notice.ZIndex = 90
	Theme.stroke(notice, C.Gold, 2)
	local face = Theme.icon("Face", "", scale(0.012, 0.06), scale(0.13, 0.88), notice, false)
	face.Image = SpriteSheets.enemies[SecretBoss.ID].icon.image
	face.ZIndex = 91
	Theme.text("Title", "A SECRET BOSS IS WAITING", C.GoldLight, scale(0.16, 0.1), scale(0.82, 0.42), notice, {
		strokeThickness = 1.6,
		zIndex = 91,
	})
	local noticeText = Theme.text("Text", "", C.White, scale(0.16, 0.55), scale(0.82, 0.34), notice, {
		strokeThickness = 1.3,
		zIndex = 91,
	})

	local function finish()
		visit += 1
		notice.Visible = false
		tick = nil
		local shut = close
		close = nil
		if shut then
			shut()
		end
	end

	local function answer(what: string)
		finish()
		callbacks.answer(what)
	end

	local function open()
		local since = os.clock()
		local m = Theme.modal({ name = "SecretBoss", parent = layer, title = "SECRET BOSS", size = scale(0.72, 0.78) })
		m.shade.ZIndex = 80
		local body = m.content
		close = function()
			m.shade:Destroy()
		end
		local function guarded(go: () -> ()): () -> ()
			return function()
				if os.clock() - since >= GUARD then
					go()
				end
			end
		end

		-- What the pop-up shows first: him, and what's at stake.
		local front = MenuKit.frame("Front", C.Ink, scale(0, 0), scale(1, 0.8), body)
		front.BackgroundTransparency = 1
		front.ZIndex = 21
		local stage =
			DuckStage.create(front, scale(0.01, 0.025), scale(0.98, 0.64), { x = 0.25, y = 0.94, height = 0.84 }, 21)
		local shade = MenuKit.frame("Shade", C.White, scale(0.42, 0), scale(0.58, 1), stage)
		shade.BackgroundColor3 = C.Ink
		shade.ZIndex = 22
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.3),
			NumberSequenceKeypoint.new(1, 0.15),
		})
		fade.Parent = shade
		local boss = SecretBoss.BOSS
		Theme.text("Here", "LOOK WHO SHOWED UP", C.OffWhite, scale(0.48, 0.07), scale(0.49, 0.1), stage, {
			strokeThickness = 1.6,
			zIndex = 24,
		})
		Theme.text("Name", string.upper(boss.name), C.GoldLight, scale(0.47, 0.19), scale(0.51, 0.24), stage, {
			strokeThickness = 2.6,
			zIndex = 24,
		})
		Theme.text("Epithet", boss.title, C.CyanLight, scale(0.48, 0.45), scale(0.49, 0.1), stage, {
			strokeThickness = 1.6,
			zIndex = 24,
		})
		local clock = Theme.text("Clock", "", C.White, scale(0.48, 0.66), scale(0.49, 0.13), stage, {
			strokeThickness = 1.8,
			zIndex = 24,
		})
		local track = MenuKit.frame("Track", C.Track, scale(0.52, 0.83), scale(0.41, 0.055), stage)
		track.ZIndex = 24
		Theme.stroke(track, C.Ink, 1.4)
		local bar = MenuKit.frame("Left", C.Gold, scale(0, 0), scale(1, 1), track)
		bar.ZIndex = 25
		local tile = scale(0.482, 0.255)
		local _, gear =
			ResultKit.tile(front, "Win", scale(0.01, 0.71), tile, "", "WIN", "A SHOT AT HIS GEAR", C.EmeraldLight)
		MenuKit.showGear(gear, boss.items[1].id)
		ResultKit.tile(
			front,
			"Lose",
			scale(0.508, 0.71),
			tile,
			UiIcons.Boards.Wave,
			"LOSE",
			"BACK TO WAVE 1",
			C.CrimsonLight
		)

		local info: SecretBossInfo.Info? = nil
		local ignore = ResultKit.button(body, "Ignore", "IGNORE", 0.01, 0.825, 0.29, 0.165, B.Cobalt)
		local more = ResultKit.button(body, "Info", "MORE INFO", 0.32, 0.825, 0.29, 0.165, B.Cyan)
		local fight = ResultKit.button(body, "Fight", "FIGHT!", 0.63, 0.825, 0.36, 0.165, B.Red)
		local status = Theme.text("Status", "", C.OffWhite, scale(0.32, 0.86), scale(0.29, 0.09), body, {
			strokeThickness = 1.5,
			zIndex = 32,
		})
		status.Visible = false

		tick = function()
			local seconds = math.max(0, math.ceil(left))
			clock.Text = `HE LEAVES IN {seconds} S`
			clock.TextColor3 = if left <= 5 then C.CrimsonLight else C.White
			bar.Size = scale(math.clamp(left / SecretBoss.CHOOSE, 0, 1), 1)
			bar.BackgroundColor3 = if left <= 5 then C.Crimson else C.Gold
			status.Text = if reading > 0 then "HE'S WAITING" else `HE LEAVES IN {seconds} S`
			status.TextColor3 = if reading <= 0 and left <= 5 then C.CrimsonLight else C.OffWhite
		end
		tick()

		local function showInfo(on: boolean)
			if on and info == nil then
				info = SecretBossInfo.create(body, callbacks.owner())
			end
			if info then
				info.root.Visible = on
			end
			front.Visible = not on
			more.root.Visible = not on
			status.Visible = on
			ignore.setText(if on then "BACK" else "IGNORE")
			ignore.setPalette(if on then B.Cyan else B.Cobalt)
			if on and not read then
				read = true
				reading = SecretBoss.READ
			elseif not on then
				reading = 0
			end
			callbacks.answer("Info", on)
			if tick then
				tick()
			end
		end
		more.root.Activated:Connect(guarded(function()
			SoundPlayer.play("ui_click")
			showInfo(true)
		end))
		ignore.root.Activated:Connect(guarded(function()
			SoundPlayer.play("ui_click")
			if front.Visible then
				answer("Ignore")
			elseif info and not info.back() then
				showInfo(false)
			end
		end))
		-- The X closes MORE INFO first; on the pop-up it's IGNORE. A tap outside does nothing: it's too easy to miss.
		m.closeButton.root.Activated:Connect(guarded(function()
			SoundPlayer.play("ui_modal_close")
			if front.Visible then
				answer("Ignore")
			else
				showInfo(false)
			end
		end))
		fight.root.Activated:Connect(guarded(function()
			SoundPlayer.play("battle_wave_start")
			answer("Fight")
		end))

		m.shade.Visible = true
		m.panelScale.Scale = 0.8
		TweenService:Create(m.panelScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SoundPlayer.play("battle_boss_cutin", { force = true })
	end

	return {
		show = function(seconds: number)
			finish()
			local mine = visit
			left, reading, read = seconds, 0, false
			task.spawn(function()
				local hold = SecretBoss.HOLD
				if callbacks.covered() then
					SoundPlayer.play("battle_boss_cutin", { force = true })
				end
				while mine == visit and callbacks.covered() and hold > 0 do
					notice.Visible = true
					noticeText.Text = `CLOSE THE MENU TO SEE HIM. HE LEAVES IN {math.ceil(hold)} S`
					hold -= task.wait(0.1)
				end
				if mine ~= visit then
					return
				end
				notice.Visible = false
				if hold <= 0 then
					return
				end
				open()
				callbacks.answer("Seen")
				while mine == visit do
					if tick then
						tick()
					end
					local dt = task.wait(0.1)
					if callbacks.paused() then
						continue
					elseif reading > 0 then
						reading -= dt
					else
						left -= dt
						-- The server's word normally lands first; this only tidies up if it's late.
						if left < -2 and mine == visit then
							finish()
						end
					end
				end
			end)
		end,
		gone = finish,
	}
end

return SecretBossPrompt
