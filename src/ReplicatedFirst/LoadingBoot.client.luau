--!strict
-- Shows the loading screen the moment the client starts (docs/CODEX_TALK.md, Problem 3), in place
-- of Roblox's own. The main client (StarterPlayerScripts/Client/init.client) lifts it once the
-- first screen is ready.

local ReplicatedFirst = game:GetService("ReplicatedFirst")

local LoadingScreen = require(script.Parent:WaitForChild("LoadingScreen"))

-- Ours first, then Roblox's goes: there's never a frame with neither.
LoadingScreen.show()
ReplicatedFirst:RemoveDefaultLoadingScreen()
