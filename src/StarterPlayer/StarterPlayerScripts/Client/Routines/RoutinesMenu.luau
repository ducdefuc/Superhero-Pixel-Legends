--!strict
-- The ROUTINES window (docs/ROUTINES.md), from its button on the right of the battle (Battle/RoutinesButton): the day's
-- path (RoutinesPage) and the HERO PASS it gives points for (Shop/HeroPassMenu), a tab each on the window's top edge. The
-- pass's card in the SHOP opens it on that tab, with BACK to the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RoutinesConfig = require(ReplicatedStorage.Features.Routines.RoutinesConfig)
local HeroPassMenu = require(script.Parent.Parent.Shop.HeroPassMenu)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local RoutinesPage = require(script.Parent.RoutinesPage)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local at = UDim2.fromScale
local ROUTINES, PASS = 1, 2

export type Callbacks = {
	onClose: () -> (),
	-- BACK, to the shop's card.
	onBack: () -> (),
	-- The daily and weekly quests, which give points for the pass too.
	onQuests: () -> (),
	-- GO: the window is closed already.
	onGo: (place: RoutinesConfig.Place) -> (),
}

export type RoutinesMenu = {
	-- With `pass` on the HERO PASS's tab, and with BACK.
	open: (pass: boolean?) -> (),
	close: () -> (),
	isOpen: () -> boolean,
	setData: (view: PlayerDataTypes.PlayerView) -> (),
}

local RoutinesMenu = {}

function RoutinesMenu.create(menuLayer: Frame, callbacks: Callbacks): RoutinesMenu
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rewards") :: RemoteEvent
	local modal = SuperheroTheme.modal({
		name = "RoutinesMenu",
		title = "ROUTINES",
		parent = menuLayer,
		size = at(0.86, 0.84),
		showBack = true,
	})
	local plaque = modal.titleLabel.Parent :: ImageLabel
	plaque.Visible = false
	-- The pages reach the frame.
	local pages = MoreKit.frame("Pages", at(-0.02 / 0.96, -0.065 / 0.91), at(1 / 0.96, 1 / 0.91), modal.content, 1)

	local tabs: MoreKit.TabBar
	local routines: RoutinesPage.Page
	local pass: HeroPassMenu.HeroPassMenu
	local function pick(index: number)
		tabs.select(index)
		-- For the analytics (Analytics/ScreenReport).
		modal.shade:SetAttribute("Page", if index == PASS then "Pass" else "Routines")
		if index == PASS then
			routines.hide()
			pass.show()
		else
			pass.hide()
			routines.show()
		end
	end
	local function close()
		if modal.shade.Visible then
			modal.shade.Visible = false
			routines.hide()
			pass.hide()
		end
	end

	routines = RoutinesPage.create(pages, {
		onGo = function(place: RoutinesConfig.Place)
			close()
			callbacks.onGo(place)
		end,
		onClaim = function()
			remote:FireServer("ClaimRoutine")
		end,
	})
	pass = HeroPassMenu.create(menuLayer, pages, {
		onQuests = function()
			close()
			callbacks.onQuests()
		end,
		onRoutine = function()
			pick(ROUTINES)
		end,
	})
	tabs = MoreKit.tabBar(
		plaque.Parent :: Frame,
		{ "ROUTINES", "HERO PASS" },
		at(0.24, -0.052),
		at(0.52, 0.1),
		function(index)
			SoundPlayer.play("ui_tab")
			pick(index)
		end
	)
	tabs.root.ZIndex = 12

	local function leave()
		if modal.shade.Visible then
			SoundPlayer.play("ui_modal_close")
			close()
			callbacks.onClose()
		end
	end
	modal.closeButton.root.Activated:Connect(leave)
	modal.shade.Activated:Connect(leave)
	local back = modal.backButton
	if back then
		back.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			close()
			callbacks.onBack()
		end)
	end
	remote.OnClientEvent:Connect(function(kind: string, given: any)
		if kind == "RoutineClaimed" and given then
			routines.claimed(given)
		end
	end)

	return {
		open = function(onPass: boolean?)
			if back then
				back.root.Visible = onPass == true
			end
			if not modal.shade.Visible then
				SoundPlayer.play("ui_modal_open")
				modal.shade.Visible = true
				modal.panelScale.Scale = 0.92
				TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
			pick(if onPass then PASS else ROUTINES)
		end,
		close = close,
		isOpen = function()
			return modal.shade.Visible
		end,
		setData = function(view: PlayerDataTypes.PlayerView)
			routines.setData(view)
			pass.setData(view)
			tabs.setNotify(ROUTINES, view.routine.waiting > 0)
			tabs.setNotify(PASS, HeroPassRules.waiting(view.heroPass) > 0)
		end,
	}
end

return RoutinesMenu
