--!strict
-- Client entry point. Client features live in folders next to this file and are started from here.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- The loading screen, already up (ReplicatedFirst/LoadingBoot shows it as the client starts).
local LoadingScreen = require(ReplicatedFirst:WaitForChild("LoadingScreen"))
local AssetLoader = require(script.UI.AssetLoader)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)

-- Building the battle screen and its menus takes about a second of work that can't draw a frame,
-- so it starts after the loading screen has drawn and is split in two (CODEX_TALK Problem 3, F).
task.wait()

-- Pictures first, before the battle screen and its menus are built (docs/CODEX_TALK.md, Problem 2):
-- the UI icons, then every hero's card and icon, which the free recruits, the Heroes menu and the
-- recruit banners show, and the Infinite background a new player's first fight is on.
do
	local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)

	local icons = {}
	local function addStrings(tbl: { [any]: any })
		for _, value in tbl do
			if typeof(value) == "string" then
				table.insert(icons, value)
			elseif typeof(value) == "table" then
				addStrings(value)
			end
		end
	end
	addStrings(UiIcons :: any)
	AssetLoader.want(icons, AssetLoader.UI)

	local cards = {}
	for heroId in HeroDefinitions do
		local art = SpriteSheets.heroes[heroId]
		if art then
			table.insert(cards, art.card.image)
			table.insert(cards, art.icon.image)
		end
	end
	table.insert(cards, SpriteSheets.backgrounds.Infinite.image)
	AssetLoader.want(cards, AssetLoader.CARDS)
end

-- These pictures are already in the battle queue. While the event is open,
-- move them ahead of the other bosses so they can be ready by the loading deadline.
local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local studioPreview = RunService:IsStudio()
	and require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig).STUDIO_PREVIEW_EMPEROR_INTRO
if studioPreview or DoomTokens.on() then
	AssetLoader.rush(require(script.UI.EmperorFilm).images)
end
local BattleView = require(script.Battle.BattleView)
local FirstScreen = require(script.UI.FirstScreen)
-- Studio's command bar can have a separate module cache. Run the preview
-- here so it shares the active music mixer and the player's volume settings.
if RunService:IsStudio() then
	local preview = Instance.new("BindableFunction")
	preview.Name = "PlayPreview"
	preview.OnInvoke = function()
		require(script.UI.EmperorIntro).previewOnClient()
	end
	preview.Parent = script.UI.EmperorIntro
end
task.wait()

-- Once the first screen is up, the loading screen waits for the pictures on it, and for a new
-- player every hero card their free recruits might show, until they're in or its time is up
-- (docs/CODEX_TALK.md, Problem 3). Everything else keeps loading behind, as before.
local function liftLoadingScreen(view: any)
	local fresh = view ~= nil and view.freeRecruits == true
	LoadingScreen.firstScreen(fresh)
	local deadline = LoadingScreen.exitBy()
	-- The first screen's layout settles as it's drawn: let two frames draw before reading what's on
	-- it, within the deadline.
	local drawn = 0
	local counting = RunService.RenderStepped:Connect(function()
		drawn += 1
	end)
	while drawn < 2 and os.clock() < deadline do
		task.wait()
	end
	counting:Disconnect()

	local wanted: { [string]: boolean } = {}
	for _, image in FirstScreen.images(Players.LocalPlayer:WaitForChild("PlayerGui"), LoadingScreen.guis()) do
		wanted[image] = true
	end
	if fresh then
		for heroId in HeroDefinitions do
			local art = SpriteSheets.heroes[heroId]
			if art then
				wanted[art.card.image] = true
			end
		end
	end
	local movie = nil
	-- A brand-new player starts with the welcome, also in the Studio preview.
	if view and not fresh and (studioPreview or view.doom) then
		local intro = require(script.UI.EmperorIntro)
		if studioPreview or intro.wanted(view) then
			movie = intro
			for _, image in intro.imagesFor(intro.teamArt(view)) do
				wanted[image] = true
			end
		end
	end
	local waitFor = {}
	for image in wanted do
		table.insert(waitFor, image)
	end
	AssetLoader.rush(waitFor)
	-- The bar shows the pictures that loaded; the wait ends once every one has loaded or failed.
	while true do
		local settled, ready = AssetLoader.progress(waitFor)
		LoadingScreen.setProgress(ready)
		if settled >= 1 or os.clock() >= deadline then
			if movie then
				movie.start(view, studioPreview)
			end
			LoadingScreen.finish(ready >= 1)
			require(script.Analytics.ScreenReport).start()
			return
		end
		task.wait()
	end
end

require(script.Players.VipChat).start()
BattleView.start(liftLoadingScreen)
