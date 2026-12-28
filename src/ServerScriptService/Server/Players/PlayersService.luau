--!strict
-- The PLAYERS list beside the battle (Client/Players): everyone in the server, each as a player
-- card (PlayerDataTypes.PlayerCard) with their level, team power, best wave, raid wins, time played, team and
-- pet. The screen asks with "List" when the list opens (and again while it stays open) and gets the
-- cards back as "List". Cards are built from what the game plays with (admin mode's save while it's
-- on), except the time played, which is always their own save's. "Icon" with a hero's id (or "" for
-- the team's lead hero) picks the player's own icon, if they own that hero; "Border" and "Crown" with
-- a VIP level (or 0 for their own) pick that level's border or crown for it, if they reach it. The
-- answer to each is "Look" with their picture as it is now (CardLook) and their choices. "HiddenVips" is an
-- admin's screen asking who hides their VIP level (VipPrivacy).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local VipPrivacy = require(script.Parent.VipPrivacy)

type SaveData = PlayerDataTypes.SaveData
type PlayerCard = PlayerDataTypes.PlayerCard
type CardHero = PlayerDataTypes.CardHero
type CardIcon = PlayerDataTypes.CardIcon
type CardLook = PlayerDataTypes.CardLook
type IconChoices = PlayerDataTypes.IconChoices

-- The least time between two lists for one player, so the screen can't flood the server.
local MIN_GAP = 1

local PlayersService = {}

local lastAsked: { [Player]: number } = {}

local function iconFor(data: SaveData, heroId: string?): CardIcon?
	local hero = if heroId then data.heroes[heroId] else nil
	if heroId == nil or hero == nil or HeroDefinitions[heroId] == nil then
		return nil
	end
	return { heroId = heroId, ascended = hero.ascended, skin = hero.skin }
end

-- The team's lead hero: the first one on it, front first (any place can be open, the first too). A
-- player with no heroes yet gets PlayerDataConfig.DEFAULT_ICON_HERO.
local function leaderOf(data: SaveData): CardIcon
	for _, heroId in TeamSlots.members(data.team) do
		local icon = iconFor(data, heroId)
		if icon then
			return icon
		end
	end
	return { heroId = PlayerDataConfig.DEFAULT_ICON_HERO }
end

-- The player's picture: the hero they picked, if it's still theirs, or their team's lead hero. Never
-- nothing, so everyone has one.
function PlayersService.iconOf(data: SaveData): CardIcon
	return iconFor(data, data.iconHero) or leaderOf(data)
end

local function lookOf(data: SaveData): CardLook
	return {
		icon = PlayersService.iconOf(data),
		vipBorder = VipRules.look(data, "border"),
		vipCrown = VipRules.look(data, "crown"),
	}
end

-- What the player can pick for their picture.
local function choicesOf(data: SaveData): IconChoices
	local heroes: { CardIcon } = {}
	for heroId in data.heroes do
		local icon = iconFor(data, heroId)
		if icon then
			table.insert(heroes, icon)
		end
	end
	return {
		picked = data.iconHero,
		heroes = heroes,
		leader = leaderOf(data),
		vip = VipRules.level(data),
		border = VipRules.pickedLook(data, "border"),
		crown = VipRules.pickedLook(data, "crown"),
		borders = VipSeason.looksFor(data, "border"),
		crowns = VipSeason.looksFor(data, "crown"),
	}
end

-- One of the save's heroes with what it wears, nil if it isn't owned or in the game.
function PlayersService.heroCard(data: SaveData, heroId: string): CardHero?
	local hero = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil then
		return nil
	end
	local worn = {}
	for _, piece in data.gear do
		if piece.hero == heroId then
			table.insert(worn, table.clone(piece))
		end
	end
	return {
		heroId = heroId,
		level = hero.level,
		grade = hero.grade,
		ascended = hero.ascended,
		skin = hero.skin,
		bondLevel = hero.bondLevel or 1,
		emblem = data.emblems[heroId],
		gear = worn,
	}
end

-- The player's card from `data`: the save the game plays with, or their own (the leaderboards). It may hold a hidden
-- VIP level, so it goes to a screen through VipPrivacy.cardFor.
function PlayersService.cardOf(player: Player, data: SaveData): PlayerCard
	local bonuses = EmblemStats.heroBonuses(
		data.gear,
		data.emblems,
		data.heroes,
		PetStats.equippedPassive(data.pets, data.equippedPet)
	)
	local team: { CardHero } = {}
	for _, heroId in data.team do
		local hero = PlayersService.heroCard(data, heroId)
		if hero then
			table.insert(team, hero)
		end
	end
	local pet = nil
	for _, owned in data.pets do
		if owned.id == data.equippedPet then
			pet = table.clone(owned)
			break
		end
	end
	local look = lookOf(data)
	local level = VipRules.level(data)
	local title = if level > 0 then VipSeason.title(data) else 0
	-- The switch is always their own save's.
	local hides = VipPrivacy.hides(PlayerDataService.ownSave(player) or data)
	return {
		userId = player.UserId,
		name = player.Name,
		displayName = player.DisplayName,
		level = data.level,
		power = HeroStats.teamPower(data.team, data.heroes, bonuses),
		bestWave = data.bestWave,
		raidsWon = data.raids.won,
		playtime = PlayerDataService.playtime(player),
		icon = look.icon,
		team = team,
		pet = pet,
		vip = if hides then 0 else level,
		vipBorder = if hides then 0 else look.vipBorder,
		vipCrown = if hides then 0 else look.vipCrown,
		vipTitle = if hides or title == 0 then nil else title,
		hiddenVip = if hides
			then {
				level = level,
				border = look.vipBorder,
				crown = look.vipCrown,
				title = if title > 0 then title else nil,
			}
			else nil,
		arena = data.arena.title,
	}
end

-- Every player in the server whose save is loaded, as a card for `viewer`.
function PlayersService.cards(viewer: Player): { PlayerCard }
	local sees = VipPrivacy.sees(viewer)
	local cards: { PlayerCard } = {}
	for _, player in Players:GetPlayers() do
		local data = PlayerDataService.get(player)
		if data then
			local card = PlayersService.cardOf(player, data)
			table.insert(cards, VipPrivacy.cardFor(card, sees or player == viewer))
		end
	end
	return cards
end

function PlayersService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Players") :: RemoteEvent
	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		local data = PlayerDataService.get(player)
		if action == "Icon" or action == "Border" or action == "Crown" then
			if data then
				if action ~= "Icon" then
					VipRules.setLook(data, if action == "Border" then "border" else "crown", value)
				elseif typeof(value) == "string" then
					Progress.setIconHero(data, value)
				end
				remote:FireClient(player, "Look", lookOf(data), choicesOf(data))
			end
			return
		elseif action == "HiddenVips" then
			VipPrivacy.tell(player)
			return
		elseif action ~= "List" then
			return
		end
		local now = os.clock()
		local last = lastAsked[player]
		if last and now - last < MIN_GAP then
			return
		end
		lastAsked[player] = now
		remote:FireClient(player, "List", PlayersService.cards(player), if data then choicesOf(data) else nil)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsked[player] = nil
		VipPrivacy.left(player)
	end)
end

return PlayersService
