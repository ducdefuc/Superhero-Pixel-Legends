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

local studioPreview = RunService:IsStudio()
	and require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig).STUDIO_PREVIEW_EMPEROR_INTRO
local BattleView = require(script.Battle.BattleView)
local FirstScreen = require(script.UI.FirstScreen)
local ScreenReport = require(script.Analytics.ScreenReport)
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

-- Seconds that each step of `loadFirst` loads on its own before the next one starts without waiting for it.
local FIRST_WAIT = 20

-- Loads what a player needs first, step by step and with the queue on hold: on a slow line the menus' icons, 7 MB, would
-- take half of it. First what's on the screen (`screen`), then a new player's hero cards (`cards`) and the first
-- mission's fight, which comes right after their recruits' reveal, and then for everyone what the menus show. The rest
-- of the game's pictures load as they're shown: a fight's as it's told of (BattleView), a menu's as it opens.
local function loadFirst(fresh: boolean, screen: { string }, cards: { string })
	task.spawn(function()
		local missing = #AssetLoader.need(screen, FIRST_WAIT)
		missing += #AssetLoader.need(cards, FIRST_WAIT)
		ScreenReport.whole(missing == 0)
		if fresh then
			AssetLoader.need(require(script.Tutorial.FirstMission).images(), FIRST_WAIT)
		end
		local overlay = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("BattleOverlay")
		AssetLoader.want(FirstScreen.every(overlay), AssetLoader.BACKGROUND)
	end)
end

-- Once the first screen is up, the loading screen waits for the pictures on it, and for a new
-- player every hero card their free recruits might show, until they're in or its time is up
-- (docs/CODEX_TALK.md, Problem 3). Everything else loads after them.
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

	local screen = FirstScreen.images(Players.LocalPlayer:WaitForChild("PlayerGui"), LoadingScreen.guis())
	local cards: { string } = {}
	if fresh then
		for heroId in HeroDefinitions do
			local art = SpriteSheets.heroes[heroId]
			if art then
				table.insert(cards, art.card.image)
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
				table.insert(screen, image)
			end
		end
	end
	-- (The event film's pictures, 9.5 MB, load only for who is about to see it: never for a new player.)
	local waitFor = table.clone(screen)
	table.move(cards, 1, #cards, #waitFor + 1, waitFor)
	loadFirst(fresh, screen, cards)
	-- The bar shows the pictures that loaded; the wait ends once every one has loaded or failed.
	while true do
		local settled, ready = AssetLoader.progress(waitFor)
		LoadingScreen.setProgress(ready)
		if settled >= 1 or os.clock() >= deadline then
			if movie then
				movie.start(view, studioPreview)
			end
			LoadingScreen.finish(ready >= 1)
			local _, seen = AssetLoader.progress(screen)
			ScreenReport.start(seen)
			return
		end
		task.wait()
	end
end

require(script.Players.VipChat).start()
BattleView.start(liftLoadingScreen)
