-- Act 3's gear in whole fights: four heroes wear all of a chapter's pieces between them and play every one
-- of its stages on Normal, AUTO on. Run on a Studio playtest server; synthetic saves only. Returns the
-- wins, each piece whose passive or ability never showed (quiet ones say so), and any error with its stage.
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local Definitions = require(f.Gear.GearDefinitions)
local rules = require(f.Story.StoryRules)
local stages = require(f.Story.StoryDefinitions)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

-- A tank, a fighter, a shooter and a support, strong enough to win.
local TEAM = { "Crisis", "GodKiller", "ProfessorMagnet", "InvisibleHero" }
local rows, shown, casts = {}, {}, {}
local wins, fights = 0, 0
for chapter = 1, 10 do
	local slots: { [string]: { string } } = { Weapon = {}, Armor = {}, Accessory = {} }
	for _, id in rules.chapterGear(3, chapter) do
		table.insert(slots[Definitions[id].slot], id)
	end
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local team = {}
	for slot, id in TEAM do
		local hero = data.heroes[id]
		hero.grade, hero.level, hero.bondLevel, hero.ascended = 5, 100, 10, true
		for _, list in slots do
			local gearId = list[(slot - 1) % #list + 1]
			local piece = assert(armory.give(data, gearId, 1), "No gear " .. gearId)
			piece.hero, piece.level = id, 10
		end
	end
	for slot, id in TEAM do
		team[slot] = assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
	end
	for number in stages.ACTS[3].chapters[chapter].stages do
		local key = `3-{chapter}-{number}`
		local plan = assert(rules.plan(key, "Normal" :: any))
		local ok, why = pcall(function()
			local battle = sim.new(team, Random.new(number * 31), 1, true, nil, plan)
			battle.auto = true
			fights += 1
			for frame = 1, math.ceil(300 / dt) do
				for _, event in sim.step(battle, dt) :: { any } do
					if event.kind == "Passive" and event.text then
						shown[event.text] = (shown[event.text] or 0) + 1
					elseif event.kind == "GearAbility" then
						casts[event.gearId] = (casts[event.gearId] or 0) + 1
					elseif event.kind == "StageOver" then
						wins += if event.won then 1 else 0
						return
					end
				end
				if frame % 1500 == 0 then
					task.wait()
				end
			end
			error("not over after 300 s")
		end)
		if not ok then
			table.insert(rows, `ERROR {key}: {why}`)
		end
		task.wait()
	end
	for _, list in slots do
		for _, id in list do
			local name = Definitions[id].passive.name
			if shown[name] == nil then
				table.insert(rows, `{chapter} {id}: {name} never showed`)
			end
			if Definitions[id].ability and casts[id] == nil then
				table.insert(rows, `{chapter} {id}: its ability was never cast`)
			end
		end
	end
end
return `{wins} of {fights} won\n{table.concat(rows, "\n")}`
