--!strict
-- The chat line everyone in every server sees when a player recruits a Secret or Divine hero:
-- "[DIVINE] Name recruited GAUNTLET TITAN!", or wins one from an event's boss: "[DIVINE] Name won DR
-- DEMISE from EMPEROR GOD!". The server says who and what (GlobalPulls' "Announced"); system messages can only be shown by each player's own client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local RaidsDefinitions = require(ReplicatedStorage.Features.Raids.RaidsDefinitions)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
-- The rarity tag's color and the hero name's, bright enough for the chat window's dark background:
-- neon purple for Secret, gold and blue for Divine.
local SECRET = COLORS.Rarity.Secret:Lerp(COLORS.White, 0.25)
local TINTS: { [string]: { tag: Color3, hero: Color3 } } = {
	Secret = { tag = SECRET, hero = SECRET },
	Divine = { tag = COLORS.Rarity.Legendary, hero = COLORS.Rarity.Divine },
	Limited = { tag = COLORS.Rarity.Limited, hero = COLORS.Rarity.Limited },
}

local PullChat = {}

-- A player's name as plain text inside rich text.
local function escape(text: string): string
	local escaped = text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return escaped
end

-- The line for a pull, or for a hero won from the boss `bossId`, as rich text; nil if the hero isn't a
-- Secret, Divine or Limited.
function PullChat.line(playerName: string, heroId: string, bossId: string?): string?
	local definition = HeroDefinitions[heroId]
	local tint = if definition then TINTS[definition.look] else nil
	if definition == nil or tint == nil then
		return nil
	end
	local tag = `<font color="#{tint.tag:ToHex()}"><b>[{string.upper(definition.look)}]</b></font>`
	local hero = `<font color="#{tint.hero:ToHex()}"><b>{escape(string.upper(definition.name))}</b></font>`
	local boss = if bossId then RaidsDefinitions.byId[bossId] else nil
	if boss then
		return `{tag} {escape(playerName)} won {hero} from {escape(string.upper(boss.name))}!`
	end
	return `{tag} {escape(playerName)} recruited {hero}!`
end

-- Shows the line in this player's chat.
function PullChat.show(playerName: string, heroId: string, bossId: string?)
	local line = PullChat.line(playerName, heroId, bossId)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = if channels then channels:FindFirstChild("RBXGeneral") else nil
	if line and general and general:IsA("TextChannel") then
		general:DisplaySystemMessage(line)
	end
end

return PullChat
