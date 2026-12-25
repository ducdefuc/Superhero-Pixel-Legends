--!strict
-- The client's half of the idle rejoin (docs/IDLE_REJOIN.md): Roblox only tells the client how long
-- there has been no input (Player.Idled), and only the client knows Story's AUTO and AUTO RECRUIT.
-- Once a rejoin is due it tells the server, about every 30 seconds until the player is back, and AUTO
-- RECRUIT holds between two recruits (hold) so the rejoin doesn't land in a reveal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local IdleClock = require(ReplicatedStorage.Features.Idle.IdleClock)
local IdleConfig = require(ReplicatedStorage.Features.Idle.IdleConfig)

export type Recruit = { count: number, banner: string, pool: string, event: string? }

-- Story's AUTO, the recruit AUTO RECRUIT repeats (nil while it isn't running), and whether a recruit
-- is being asked for or revealed.
export type State = { story: string, recruit: Recruit?, revealing: boolean }

export type Callbacks = {
	state: () -> State,
	-- A rejoin is due, and the player came back before it.
	onDue: () -> (),
	onBack: () -> (),
	-- This visit started with an idle rejoin; with the recruit AUTO RECRUIT was repeating, if any.
	onResume: (recruit: Recruit?) -> (),
}

-- Moves that mean someone is there. The rest of InputChanged (a phone's gyroscope, a thumbstick that
-- drifts) isn't proof; if it was really input, Idled stops by itself.
local MOVES: { [Enum.UserInputType]: boolean } = {
	[Enum.UserInputType.MouseMovement] = true,
	[Enum.UserInputType.MouseWheel] = true,
	[Enum.UserInputType.Touch] = true,
}

local IdleWatch = {}

local clock = IdleClock.new()
-- os.clock() of the player's last input while a rejoin is due, nil otherwise.
local idleSince: number? = nil
-- Set by start.
local tell: (() -> ())? = nil

-- AUTO RECRUIT is between two recruits: whether it should wait there, as a rejoin is due.
function IdleWatch.hold(): boolean
	if idleSince == nil or tell == nil then
		return false
	end
	tell()
	return true
end

function IdleWatch.start(callbacks: Callbacks)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Idle") :: RemoteEvent
	local player = Players.LocalPlayer

	local function report()
		local since = idleSince
		if since then
			remote:FireServer("Idle", os.clock() - since, callbacks.state())
		end
	end
	tell = report

	local function idleFor(seconds: number)
		if seconds < IdleConfig.READY_AFTER then
			return
		end
		local first = idleSince == nil
		idleSince = os.clock() - seconds
		report()
		if first then
			callbacks.onDue()
		end
	end

	local function back()
		if idleSince == nil then
			return
		end
		idleSince = nil
		remote:FireServer("Active")
		callbacks.onBack()
	end

	player.Idled:Connect(function(time: number)
		idleFor(IdleClock.fired(clock, time, os.clock()))
	end)
	UserInputService.InputBegan:Connect(back)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if MOVES[input.UserInputType] then
			back()
		end
	end)

	-- In Studio only: setting the TestIdle attribute on the player to a number of seconds acts as if
	-- they had been idle that long.
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("TestIdle"):Connect(function()
			local seconds = player:GetAttribute("TestIdle")
			if typeof(seconds) == "number" then
				idleFor(seconds)
			end
		end)
	end

	remote.OnClientEvent:Connect(function(kind: string, recruit: any)
		if kind == "Resume" then
			callbacks.onResume(recruit)
		end
	end)
	remote:FireServer("Hello")
end

return IdleWatch
