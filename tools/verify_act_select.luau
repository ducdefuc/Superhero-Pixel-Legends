-- Studio playtest client: the story's act select (Client/Story/ActSelect) and its way to the map and
-- back. The menus run offscreen with made-up progress and no real battle requests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.Client
local Story = require(client.Story.StoryMenu)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)

local layer = Instance.new("Frame")
layer.Size = UDim2.fromOffset(693, 390)
layer.Position = UDim2.fromScale(4, 4)
layer.Parent = player.PlayerGui.BattleOverlay.Backdrop.Canvas

-- Every stage won with 3 stars, up to an act and difficulty (not that difficulty itself).
local function wonBefore(act: number, difficulty: string)
	local story = {}
	local limit = table.find(StoryConfig.DIFFICULTIES, difficulty :: any) or 1
	for index, name in StoryConfig.DIFFICULTIES do
		story[name] = {}
		for _, key in StoryDefinitions.playableKeys() do
			local number = StoryDefinitions.numbers(key)
			if number < act or (number == act and index < limit) then
				story[name][key] = 3
			end
		end
	end
	return story
end

local checks = 0
local function same(what: string, got: any, wanted: any)
	checks += 1
	assert(got == wanted, `{what}: {got}, not {wanted}`)
end

local function run()
	local menu = Story.create(layer, {
		onFight = function() end,
		onInfinite = function() end,
		onClose = function() end,
		onBack = function() end,
	})
	local acts = menu.acts
	-- The covers opened for a player with that progress and nothing else.
	local function opened(story: any, key: string?, difficulty: any): number
		menu.view = {
			gear = {},
			emblems = {},
			heroes = {},
			team = {},
			pets = {},
			skipsUsed = 0,
			beatFloorUsed = 0,
			infinityGems = 0,
			story = story,
		} :: any
		Story.openActs(menu, key, difficulty)
		return acts.chosen
	end

	same("covers", #acts.panels, #StoryConfig.ACT_POWER)

	-- A new player: act 1 open, act 2 locked.
	same("new player's act", opened(wonBefore(1, "Normal")), 1)
	same("covers up", acts.modal.shade.Visible, true)
	same("map down", menu.modal.shade.Visible, false)
	same("either counts as open", Story.isOpen(menu), true)
	same("act 1's stamp", acts.panels[1].stamp.Text, "NEXT UP")
	same("act 2's stamp", acts.panels[2].stamp.Text, "LOCKED")
	same("act 2's button", acts.panels[2].enter.label.Text, "LOOK INSIDE")
	for number, panel in acts.panels do
		same(`act {number} blacked out`, panel.root:FindFirstChild("Blackout") ~= nil, number > #StoryDefinitions.ACTS)
	end

	-- Act 1 won on Normal and Hard: ENTER goes to its Nightmare.
	opened(wonBefore(1, "Nightmare"))
	Story.enterAct(menu, 1)
	same("covers down", acts.modal.shade.Visible, false)
	same("map up", menu.modal.shade.Visible, true)
	same("act 1's stage", menu.selected, "1-1-1")
	same("act 1's difficulty", menu.difficulty, "Nightmare")
	-- Act 2 is locked: its map can still be looked at.
	Story.openActs(menu)
	Story.enterAct(menu, 2)
	same("a look at act 2", menu.act, 2)

	-- Act 1 won: act 2 is next and new, and act 1's map still opens.
	same("next act", opened(wonBefore(2, "Normal")), 2)
	same("act 2 is new", acts.panels[2].stamp.Text, "NEW!")
	same("nothing left in act 1", (StoryRules.nextStage(wonBefore(2, "Normal"), 1)), nil)
	Story.enterAct(menu, 1)
	same("act 1 again", menu.act, 1)

	-- Mid-stage: the covers open on that act, and ENTER on that stage. A raid isn't a story stage.
	same("fighting in act 1", opened(wonBefore(2, "Hard"), "1-3-2", "Hard"), 1)
	same("in battle", acts.panels[1].stamp.Text, "IN BATTLE")
	Story.enterAct(menu, 1)
	same("the stage being fought", `{menu.selected} {menu.difficulty}`, "1-3-2 Hard")
	same("a raid is passed over", opened(wonBefore(2, "Hard"), "RaidMadRobot", "Normal"), 2)
	same("no raid in battle", menu.fighting, nil)

	-- Everything won: the newest act.
	same("all won", opened(wonBefore(#StoryDefinitions.ACTS + 1, "Normal")), #StoryDefinitions.ACTS)
	same("every star", acts.panels[2].stamp.Text, "ALL STARS")

	Story.close(menu)
	same("closed", Story.isOpen(menu), false)
	same("its loop stopped", acts.loop, nil)
	return `act select: {checks} checks pass`
end

local ok, result = pcall(run)
layer:Destroy()
if not ok then
	error(result, 0)
end
return result
