--!strict
-- The secret boss's screens, as the battle screen uses them: the pop-up, the result, and LEAVE's question.
local ClearScreen = require(script.Parent.Parent.UI.ClearScreen)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local UiIcons = require(game:GetService("ReplicatedStorage").Features.UI.UiIcons)
local SecretBossPrompt = require(script.Parent.SecretBossPrompt)
local SecretBossResult = require(script.Parent.SecretBossResult)

local C, B, scale = Theme.COLORS, Theme.BUTTONS, UDim2.fromScale
-- The fight's own banner shows before the result.
local RESULT_DELAY = 1.4

export type Screens = {
	-- The server's "SecretBoss", "SecretBossGone" and "SecretBossResult".
	event: (kind: string, payload: any) -> (),
	-- The server sent another battle.
	loaded: () -> (),
	-- LEAVE in his fight: asks first, since it costs the run.
	leave: () -> (),
}

local SecretBossScreens = {}

function SecretBossScreens.create(
	layer: Frame,
	callbacks: {
		covered: () -> boolean,
		paused: () -> boolean,
		owner: () -> any,
		send: (action: string, value: any?, extra: any?) -> (),
	}
): Screens
	-- The loading screen and the title screen count as well: his clock doesn't run where he can't be seen.
	local function covered(): boolean
		return ClearScreen.starting() or callbacks.covered()
	end
	local prompt = SecretBossPrompt.create(layer, {
		covered = covered,
		paused = callbacks.paused,
		owner = callbacks.owner,
		answer = function(what, open)
			callbacks.send("SecretBoss", what, open)
		end,
	})
	local function toInfinite()
		callbacks.send("LeaveStage")
	end
	local results = SecretBossResult.create(layer, { covered = covered, leave = toInfinite })
	-- Counts the battles, so a result still waiting for its banner is dropped with its fight.
	local battles = 0
	local asking: (() -> ())? = nil
	local function stopAsking()
		if asking then
			asking()
			asking = nil
		end
	end

	return {
		event = function(kind: string, payload: any)
			if kind == "SecretBoss" and typeof(payload) == "number" then
				prompt.show(payload)
			elseif kind == "SecretBossGone" then
				prompt.gone()
			elseif kind == "SecretBossResult" and typeof(payload) == "table" then
				stopAsking()
				local battle = battles
				task.delay(RESULT_DELAY, function()
					if battle == battles then
						results.show(payload)
					end
				end)
			end
		end,
		loaded = function()
			battles += 1
			stopAsking()
			prompt.gone()
			results.loaded()
		end,
		leave = function()
			stopAsking()
			local function stay()
				asking = nil
			end
			asking = ResultKit.dialog(layer, "RUN AWAY?", function(body)
				ResultKit.tile(
					body,
					"Wave",
					scale(0.03, 0.08),
					scale(0.94, 0.55),
					UiIcons.Boards.Wave,
					"LEAVING IS LOSING",
					"BACK TO WAVE 1",
					C.CrimsonLight
				)
			end, {
				{ label = "STAY", palette = B.Cyan, go = stay },
				{
					label = "RUN AWAY",
					palette = B.Red,
					go = function()
						asking = nil
						toInfinite()
					end,
				},
			}, stay, scale(0.56, 0.44))
		end,
	}
end

return SecretBossScreens
