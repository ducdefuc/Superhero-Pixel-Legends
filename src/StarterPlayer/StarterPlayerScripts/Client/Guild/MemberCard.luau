--!strict
-- A member up close, from MEMBERS: the player card of the leaderboards (PlayerCard) with their team, gear and pet, as it
-- was when they were last here. What the leader or an officer may do with them is on its buttons. The card comes on the
-- Leaderboard remote, which has it for everyone in the player's guild (GuildService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local LeaderboardRules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PlayerCard = require(script.Parent.Parent.Players.PlayerCard)
local GuildKit = require(script.Parent.GuildKit)

type MemberView = GuildTypes.MemberView

export type MemberCard = {
	open: (userId: number) -> (),
	close: () -> (),
	-- The guild changed.
	update: () -> (),
	stop: () -> (),
}

local MemberCard = {}

-- What a member of the list says by itself, for one whose card couldn't be read: the buttons still have to work.
local function plain(member: MemberView): PlayerDataTypes.PlayerCard
	return {
		userId = member.userId,
		name = member.name,
		displayName = member.name,
		level = member.level,
		power = member.power,
		bestWave = 0,
		raidsWon = 0,
		playtime = 0,
		icon = member.icon or { heroId = "" },
		team = {},
		pet = nil,
		vip = 0,
	}
end

-- What the player may do with a member.
local function actsFor(context: GuildKit.Context, them: MemberView): { PlayerCard.Act }
	local me = context.me()
	local acts: { PlayerCard.Act } = {}
	if me == nil or me.userId == them.userId then
		return acts
	end
	if me.role == "Leader" then
		local officer = them.role == "Member"
		table.insert(acts, {
			text = if officer then "MAKE OFFICER" else "MAKE MEMBER",
			palette = MoreKit.PALETTES[if officer then "Gold" else "Cobalt"],
			run = function()
				context.send("Role", them.userId, if officer then "Officer" else "Member")
			end,
		})
		table.insert(acts, {
			text = "MAKE LEADER",
			palette = MoreKit.PALETTES.Gold,
			run = function()
				context.ask({
					title = "NEW LEADER?",
					text = `{them.name} LEADS THE GUILD\nAND YOU BECOME AN OFFICER`,
					yes = "MAKE LEADER",
					danger = true,
					onYes = function()
						context.send("Role", them.userId, "Leader")
					end,
				})
			end,
		})
	end
	if me.role == "Leader" or (me.role == "Officer" and them.role == "Member") then
		table.insert(acts, {
			text = "REMOVE",
			palette = MoreKit.PALETTES.Red,
			run = function()
				context.ask({
					title = "REMOVE?",
					text = `{them.name} LEAVES THE GUILD`,
					yes = "REMOVE",
					danger = true,
					onYes = function()
						context.send("Kick", them.userId)
					end,
				})
			end,
		})
	end
	return acts
end

function MemberCard.create(layer: Frame, context: GuildKit.Context): MemberCard
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Leaderboard") :: RemoteEvent
	-- Over the guild's screen, under its questions.
	local over = MoreKit.frame("GuildMember", UDim2.new(), UDim2.fromScale(1, 1), layer, 42)
	over.Visible = false
	-- Made with the first tap.
	local card: PlayerCard.PlayerCard? = nil
	-- Whose card is on its way, and who is shown (`data` nil: their card couldn't be read).
	local wanted: number? = nil
	local shown: { userId: number, data: PlayerDataTypes.PlayerCard? }? = nil

	local function close()
		wanted, shown = nil, nil
		if card then
			card.inspect.close()
			PlayerCard.close(card)
		end
	end
	local function draw()
		local now = shown
		local guild = context.guild
		local member: MemberView? = nil
		for _, other in if now and guild then guild.members else {} do
			if now and other.userId == now.userId then
				member = other
			end
		end
		if now == nil or member == nil then
			close()
			return
		end
		local made = card
		if made == nil then
			-- Nobody changes their picture from here.
			made = PlayerCard.create(over, function() end)
			local shade = made.modal.shade
			shade:GetPropertyChangedSignal("Visible"):Connect(function()
				over.Visible = shade.Visible
				if not shade.Visible then
					shown = nil
				end
			end)
			card = made
		end
		local seen = if Players:GetPlayerByUserId(member.userId)
			then "IN THIS SERVER NOW"
			elseif member.online then "ONLINE NOW"
			else `LAST HERE {LeaderboardRules.ago(context.now() - member.seen)}`
		PlayerCard.open(
			made,
			now.data or plain(member),
			member.userId == Players.LocalPlayer.UserId,
			nil,
			seen,
			{ acts = actsFor(context, member), bare = now.data == nil }
		)
	end

	local connection = remote.OnClientEvent:Connect(function(kind: string, value: any, extra: any)
		if wanted == nil then
			return
		elseif kind == "Card" and value.player.userId == wanted and value.hero == nil then
			shown = { userId = wanted, data = value.player }
		elseif kind == "Failed" and value == "Card" and extra == wanted then
			shown = { userId = wanted, data = nil }
		else
			return
		end
		wanted = nil
		draw()
	end)

	return {
		open = function(userId: number)
			wanted = userId
			remote:FireServer("Card", userId)
		end,
		close = close,
		update = function()
			if shown then
				draw()
			end
		end,
		stop = function()
			connection:Disconnect()
		end,
	}
end

return MemberCard
