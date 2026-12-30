--!strict
-- Waits until nothing is in the way of a window that opens by itself: the loading screen, the film, a menu or a
-- scene (CommunityInvite, the VIP season's results).

local Players = game:GetService("Players")

-- The loading screen's two guis and the film's.
local STARTING = { "LoadingCover", "LoadingSky", "EmperorIntro" }

local ClearScreen = {}

-- Whether a window, a menu or a scene fills one of the layers.
local function covered(layers: { Frame }): boolean
	for _, layer in layers do
		for _, child in layer:GetChildren() do
			if child:IsA("GuiObject") and child.Visible and child.Size.X.Scale >= 1 and child.Size.Y.Scale >= 1 then
				return true
			end
		end
	end
	return false
end

-- Whether the loading screen or the film (its title screen too) is still over the game.
function ClearScreen.starting(): boolean
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	for _, name in STARTING do
		if playerGui and playerGui:FindFirstChild(name) then
			return true
		end
	end
	return false
end

-- Yields until the screen has been clear for `seconds`. `layers` are the ones whose windows it waits for.
function ClearScreen.wait(layers: { Frame }, seconds: number)
	Players.LocalPlayer:WaitForChild("PlayerGui")
	local clear = 0
	while clear < seconds do
		local waited = task.wait(0.1)
		local busy = ClearScreen.starting() or covered(layers)
		clear = if busy then 0 else clear + waited
	end
end

return ClearScreen
