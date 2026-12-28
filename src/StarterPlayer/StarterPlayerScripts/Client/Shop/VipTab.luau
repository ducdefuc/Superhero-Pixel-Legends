--!strict
-- The shop's VIP tab: VIP LEVELS (VipPage), and the VIP seasons' SEASON REWARDS and TOP SPENDERS
-- (docs/VIP_SEASONS.md). It talks to the server on the "VipSeason" remote (Server/Shop/VipSeasonService) for the
-- seasons; the levels' claims go through ShopMenu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SeasonRewardsPage = require(script.Parent.SeasonRewardsPage)
local SeasonWindows = require(script.Parent.SeasonWindows)
local TopSpendersPage = require(script.Parent.TopSpendersPage)
local VipPage = require(script.Parent.VipPage)

type PlayerView = PlayerDataTypes.PlayerView

local LEVELS, REWARDS, TOP = 1, 2, 3
local NAMES = { "VIP LEVELS", "SEASON REWARDS", "TOP SPENDERS" }
local TABS_H, PAGE_Y = 0.085, 0.105

export type Callbacks = VipPage.Callbacks & {
	-- A message in the shop, good news or not.
	tell: (text: string, good: boolean) -> (),
	-- A short line of explanation.
	hint: (text: string) -> (),
	-- The layers that have to be clear before a season's results open.
	layers: { Frame },
}

export type VipTab = {
	-- Shows the latest data; `price` is the VIP pass's Robux price.
	refresh: (view: PlayerView?, price: number) -> (),
	-- The tab was just opened: goes to the page something waits on, or stays on the last one.
	focus: () -> (),
	-- A level's Infinity Gems were claimed: on to the next.
	levelClaimed: () -> (),
	-- Closes what's open over the pages.
	close: () -> (),
}

local VipTab = {}

-- `over`: the shop's content, which its windows go over.
function VipTab.create(page: Frame, over: Instance, callbacks: Callbacks): VipTab
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("VipSeason", 10) :: RemoteEvent?
	local function send(action: string, value: any?)
		if remote then
			remote:FireServer(action, value)
		end
	end

	local view: PlayerView? = nil
	local open = LEVELS
	local pages: { Frame } = {}
	for index, name in NAMES do
		pages[index] = MoreKit.frame(name, UDim2.fromScale(0, PAGE_Y), UDim2.fromScale(1, 1 - PAGE_Y), page, 6)
	end
	local how = SeasonWindows.howItWorks(over)
	local picker = SeasonWindows.skinPicker(over, function(skinId: string)
		send("Skin", skinId)
	end)
	local showResult = SeasonWindows.results(callbacks.layers)

	local levels = VipPage.create(pages[LEVELS], callbacks)
	local rewards = SeasonRewardsPage.create(pages[REWARDS], {
		buyPass = callbacks.buyPass,
		claim = function(index: number)
			send("Claim", index)
		end,
		pickSkin = function()
			picker.show(view)
		end,
		hint = callbacks.hint,
	})
	local top = TopSpendersPage.create(pages[TOP], {
		ask = function()
			send("Top")
		end,
		howItWorks = how.show,
	})

	local function clock()
		if open == REWARDS then
			rewards.clock()
		elseif open == TOP then
			top.clock()
		end
	end
	local tabs: MoreKit.TabBar
	local function showPage(index: number)
		open = index
		for other, frame in pages do
			frame.Visible = other == index
		end
		tabs.select(index)
		clock()
	end
	tabs = MoreKit.tabBar(page, NAMES, UDim2.fromScale(0, 0), UDim2.fromScale(1, TABS_H), function(index: number)
		SoundPlayer.play("ui_tab")
		showPage(index)
	end, "Slate")
	showPage(LEVELS)

	if remote then
		remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
			if kind == "Claimed" then
				SoundPlayer.play("prog_gems_clink")
				SoundPlayer.play("battle_drop_special")
				local reward = Config.REWARDS[a]
				if reward then
					local gems = SuperheroTheme.withCommas(reward.infinityGems)
					callbacks.tell(`{reward.name} AND {gems} INFINITY GEMS ARE YOURS!`, true)
					if reward.skin then
						picker.show(view)
					end
				end
			elseif kind == "SkinGot" then
				SoundPlayer.play("prog_gems_clink")
				SoundPlayer.play("battle_drop_special")
				local skin = SkinDefinitions[a]
				picker.hide()
				callbacks.tell(`{if skin then string.upper(skin.name) else "YOUR SKIN"} IS IN YOUR BAG!`, true)
			elseif kind == "Ended" then
				showResult({ season = a, infinityGems = b, gems = c })
			elseif kind == "Won" then
				showResult(a)
			elseif kind == "Top" then
				top.setTop(a)
			elseif kind == "Refused" then
				SoundPlayer.play("ui_error")
				callbacks.tell(if typeof(a) == "string" then a else "CAN'T DO THAT RIGHT NOW", false)
			end
		end)
	end

	local waited = 0
	RunService.Heartbeat:Connect(function(dt: number)
		waited += dt
		if waited >= 1 then
			waited = 0
			-- Only while it's on the screen.
			local frame: Instance? = page
			while frame and frame:IsA("GuiObject") do
				if not frame.Visible then
					return
				end
				frame = frame.Parent
			end
			clock()
		end
	end)

	return {
		refresh = function(newView: PlayerView?, price: number)
			view = newView
			levels.refresh(view, price)
			rewards.refresh(view, price)
			top.refresh(view)
			picker.refresh(view)
			tabs.setNotify(LEVELS, Passes.vipLevelsWaiting(view))
			tabs.setNotify(REWARDS, VipSeason.waiting(view, VipSeason.now()))
		end,
		focus = function()
			levels.focus()
			if Passes.vipLevelsWaiting(view) then
				showPage(LEVELS)
			elseif VipSeason.waiting(view, VipSeason.now()) then
				showPage(REWARDS)
			else
				showPage(open)
			end
		end,
		levelClaimed = levels.focus,
		close = function()
			how.hide()
			picker.hide()
		end,
	}
end

return VipTab
