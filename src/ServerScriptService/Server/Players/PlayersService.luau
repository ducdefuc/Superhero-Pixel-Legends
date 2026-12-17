--!strict
-- The PLAYERS list beside the battle (Client/Players): everyone in the server, each as a player
-- card (PlayerDataTypes.PlayerCard) with their level, team power, best wave, raid wins, time played, team and
-- pet. The screen asks with "List" when the list opens (and again while it stays open) and gets the
-- cards back as "List". Cards are built from what the game plays with (admin mode's save while it's
-- on), except the time played, which is always their own save's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)

type SaveData = PlayerDataTypes.SaveData
type PlayerCard = PlayerDataTypes.PlayerCard
type CardHero = PlayerDataTypes.CardHero

-- The least time between two lists for one player, so the screen can't flood the server.
local MIN_GAP = 1

local PlayersService = {}

local lastAsked: { [Player]: number } = {}

-- The player's card from the save the game plays with.
local function cardOf(player: Player, data: SaveData): PlayerCard
	local bonuses = EmblemStats.heroBonuses(
		data.gear,
		data.emblems,
		data.heroes,
		PetStats.equippedPassive(data.pets, data.equippedPet)
	)
	local team: { CardHero } = {}
	for _, heroId in data.team do
		local hero = data.heroes[heroId]
		if hero and HeroDefinitions[heroId] then
			local worn = {}
			for _, piece in data.gear do
				if piece.hero == heroId then
					table.insert(worn, table.clone(piece))
				end
			end
			table.insert(team, {
				heroId = heroId,
				level = hero.level,
				grade = hero.grade,
				ascended = hero.ascended,
				bondLevel = hero.bondLevel or 1,
				emblem = data.emblems[heroId],
				gear = worn,
			})
		end
	end
	local pet = nil
	for _, owned in data.pets do
		if owned.id == data.equippedPet then
			pet = table.clone(owned)
			break
		end
	end
	return {
		userId = player.UserId,
		name = player.Name,
		displayName = player.DisplayName,
		level = data.level,
		power = HeroStats.teamPower(data.team, data.heroes, bonuses),
		bestWave = data.bestWave,
		raidsWon = data.raids.won,
		playtime = PlayerDataService.playtime(player),
		team = team,
		pet = pet,
		vip = Passes.has(data, "VIP"),
	}
end

-- Every player in the server whose save is loaded, as a card.
function PlayersService.cards(): { PlayerCard }
	local cards: { PlayerCard } = {}
	for _, player in Players:GetPlayers() do
		local data = PlayerDataService.get(player)
		if data then
			table.insert(cards, cardOf(player, data))
		end
	end
	return cards
end

function PlayersService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Players") :: RemoteEvent
	remote.OnServerEvent:Connect(function(player: Player, action: unknown)
		if action ~= "List" then
			return
		end
		local now = os.clock()
		local last = lastAsked[player]
		if last and now - last < MIN_GAP then
			return
		end
		lastAsked[player] = now
		remote:FireClient(player, "List", PlayersService.cards())
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsked[player] = nil
	end)
end

return PlayersService
