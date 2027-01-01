--!strict
-- Tells the server which window is open, for the analytics (Server/Analytics/PlayerAnalytics, docs/ANALYTICS.md): which
-- menus players find, and where they were when they left. It only looks at what's on the screen, so the menus don't
-- know about it: every window is a frame in the overlay's Menu layer, by its name (AnalyticsConfig.WINDOWS), and one
-- with tabs keeps the one it shows in its attribute "Page". It also says whether the player is at the screen: an auto
-- battler plays on without them, and a mode that's left running isn't one they enjoy. And it says how much of the first
-- screen was there as the loading screen lifted, and when all of it was.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)

local ScreenReport = {}

-- Seconds between two looks: a window that's only passed through isn't worth a message.
local LOOK_EVERY = 0.5

local started = false

-- Every screen that's up now, in no order that matters.
local function showing(playerGui: Instance, menus: Instance, reveals: Instance?): { string }
	local up: { string } = {}
	for window in AnalyticsConfig.WINDOWS do
		local frame = menus:FindFirstChild(window)
		if frame and frame:IsA("GuiObject") and frame.Visible then
			table.insert(up, AnalyticsConfig.screenOf(window, frame:GetAttribute("Page")) :: string)
		end
	end
	local mission = playerGui:FindFirstChild("FirstMission")
	if mission then
		for name, screen in AnalyticsConfig.MISSION do
			if mission:FindFirstChild(name) then
				table.insert(up, screen)
			end
		end
	end
	if reveals and reveals:FindFirstChild("Reveal") then
		table.insert(up, AnalyticsConfig.REVEAL)
	end
	if playerGui:FindFirstChild("EmperorIntro") then
		table.insert(up, AnalyticsConfig.FILM)
	end
	return up
end

local function analytics(): RemoteEvent
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Analytics") :: RemoteEvent
end

-- The first screen's pictures are all on this device, or the wait for them was given up (`all` is false).
function ScreenReport.whole(all: boolean)
	analytics():FireServer("Whole", all)
end

-- Starts once the loading screen is gone, so the first word of it says the game is on the screen. `ready`: the share of
-- the first screen's pictures that were there by then.
function ScreenReport.start(ready: number)
	if started then
		return
	end
	started = true
	task.spawn(function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local remote = analytics()
		remote:FireServer("Ready", ready)
		local overlay = playerGui:WaitForChild("BattleOverlay")
		local canvas = overlay:FindFirstChild("Canvas", true)
		local menus = if canvas then canvas:FindFirstChild("Menu") else nil
		if canvas == nil or menus == nil then
			return
		end
		-- Nothing touched yet counts as hands off: an idle rejoin comes back in without the player.
		local touched: number? = nil
		local function touch()
			touched = os.clock()
		end
		UserInputService.InputBegan:Connect(touch)
		UserInputService.InputChanged:Connect(touch)
		local handsOn = false
		-- The open ones in the order they came up: the last of them is on top.
		local open: { string } = {}
		local told = ""
		while true do
			local up = showing(playerGui, menus, canvas:FindFirstChild("Reveal"))
			for index = #open, 1, -1 do
				if not table.find(up, open[index]) then
					table.remove(open, index)
				end
			end
			for _, screen in up do
				if not table.find(open, screen) then
					table.insert(open, screen)
				end
			end
			local now = open[#open] or AnalyticsConfig.BATTLE
			if now ~= told then
				told = now
				remote:FireServer("Screen", now)
			end
			local on = touched ~= nil and os.clock() - touched < AnalyticsConfig.HANDS_OFF_AFTER
			if on ~= handsOn then
				handsOn = on
				remote:FireServer("Hands", on)
			end
			task.wait(LOOK_EVERY)
		end
	end)
end

return ScreenReport
