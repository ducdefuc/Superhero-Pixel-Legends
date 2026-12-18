--!strict
-- The REVIVE offer (docs/MONETIZATION.md): when the whole team falls (any mode but the World Boss),
-- the battle stands still for a few seconds while this asks whether to pay Infinity Gems to stand
-- everyone back up. The server owns the offer and its clock: this only shows it, and asks.
-- Short on gems, the REVIVE button reads GET GEMS; the prompt steps aside while the player shops
-- and comes back (reopen) when they can pay or the battle resumes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)

local C, P = Theme.COLORS, Theme.PALETTES

local REVIVE_PALETTE: Theme.ButtonPalette = { top = C.PurpleLight, mid = C.Purple, deep = C.PurpleDeep, text = C.White }

export type Offer = { cost: number, used: number, most: number, seconds: number }

export type Callbacks = {
	revive: () -> (),
	giveUp: () -> (),
	-- Short on gems: open the shop's Infinity Gems tab (and, solo, hold the battle meanwhile).
	getGems: (cost: number) -> (),
	-- The solo battle's pause also holds the offer's clock.
	isPaused: () -> boolean,
}

export type Prompt = {
	layer: Frame,
	callbacks: Callbacks,
	offer: Offer?,
	-- Seconds the offer has left, as last counted here (the server's clock decides).
	left: number,
	party: boolean,
	gems: number,
	close: (() -> ())?,
	title: TextLabel?,
}

local RevivePrompt = {}

function RevivePrompt.create(layer: Frame, callbacks: Callbacks): Prompt
	return {
		layer = layer,
		callbacks = callbacks,
		offer = nil,
		left = 0,
		party = false,
		gems = 0,
		close = nil,
		title = nil,
	}
end

local function titleText(prompt: Prompt): string
	return `YOUR TEAM FELL  {math.max(0, math.ceil(prompt.left))}S`
end

-- Takes the panel down; the offer stays open (reopen brings it back).
function RevivePrompt.hide(prompt: Prompt)
	local close = prompt.close
	prompt.close = nil
	prompt.title = nil
	if close then
		close()
	end
end

-- The offer is over (revived, given up, lost or left).
function RevivePrompt.finish(prompt: Prompt)
	prompt.offer = nil
	RevivePrompt.hide(prompt)
end

-- Puts the panel up for the open offer, if there is one and it isn't up already.
function RevivePrompt.reopen(prompt: Prompt)
	local offer = prompt.offer
	if offer == nil or prompt.close or prompt.left <= 0 then
		return
	end
	local m = Theme.modal({
		name = "RevivePrompt",
		parent = prompt.layer,
		title = titleText(prompt),
		size = UDim2.fromScale(0.68, 0.5),
	})
	m.shade.ZIndex = 80
	local alive = true
	local function close()
		if alive then
			alive = false
			m.shade:Destroy()
		end
	end
	prompt.close = close
	prompt.title = m.titleLabel

	local body = m.content
	local short = prompt.gems < offer.cost
	local scale = UDim2.fromScale
	local tileSize = scale(0.30, 0.335)
	ResultKit.tile(body, "Health", scale(0.03, 0.055), tileSize, UiIcons.Hp, "FULL TEAM", "100% HP", C.EmeraldLight)
	ResultKit.tile(
		body,
		"Count",
		scale(0.35, 0.055),
		tileSize,
		UiIcons.Power,
		"REVIVE",
		`{offer.used + 1}/{offer.most}`,
		C.GoldLight
	)
	ResultKit.tile(
		body,
		"Balance",
		scale(0.67, 0.055),
		tileSize,
		UiIcons.InfinityGem,
		if short then `COST {offer.cost}` else "YOU HAVE",
		if short then `HAVE {Theme.withCommas(prompt.gems)}` else Theme.withCommas(prompt.gems),
		if short then C.CrimsonLight else C.CyanLight
	)
	Theme.text(
		"Rule",
		if prompt.party then "ANY PLAYER CAN PAY WITH THEIR OWN GEMS" else "REVIVE THE TEAM AND KEEP FIGHTING",
		C.OffWhite,
		scale(0.03, 0.44),
		scale(0.94, 0.105),
		body,
		{ strokeThickness = 1.5, zIndex = 21 }
	)

	local giveUp = Theme.arcadeButton({
		name = "GiveUp",
		text = "GIVE UP",
		parent = body,
		position = UDim2.fromScale(0.03, 0.62),
		size = UDim2.fromScale(0.36, 0.3),
		palette = P.Leave,
		zIndex = 32,
	})
	local revive = Theme.arcadeButton({
		name = "Revive",
		text = if short then "GET GEMS" else `REVIVE  {offer.cost}`,
		parent = body,
		position = UDim2.fromScale(0.42, 0.62),
		size = UDim2.fromScale(0.55, 0.3),
		palette = REVIVE_PALETTE,
		icon = UiIcons.InfinityGem,
		zIndex = 32,
	})

	local function decline()
		if prompt.offer == offer then
			RevivePrompt.finish(prompt)
			prompt.callbacks.giveUp()
		end
	end
	giveUp.root.Activated:Connect(decline)
	-- Closing the panel (X or a tap outside) is a GIVE UP too: the defeat comes anyway when the
	-- clock runs out.
	m.shade.Activated:Connect(decline)
	m.closeButton.root.Activated:Connect(decline)
	revive.root.Activated:Connect(function()
		if prompt.offer ~= offer then
			return
		end
		RevivePrompt.hide(prompt)
		if prompt.gems < offer.cost then
			prompt.callbacks.getGems(offer.cost)
		else
			prompt.callbacks.revive()
		end
	end)

	m.shade.Visible = true
	m.panelScale.Scale = 0.91
	TweenService:Create(m.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- A new offer (the battle's ReviveOffer event); `party` when it's a party raid.
function RevivePrompt.show(prompt: Prompt, offer: Offer, party: boolean)
	RevivePrompt.finish(prompt)
	prompt.offer = offer
	prompt.left = offer.seconds
	prompt.party = party
	RevivePrompt.reopen(prompt)
	task.spawn(function()
		while prompt.offer == offer and prompt.left > 0 do
			local dt = task.wait(0.1)
			if not prompt.callbacks.isPaused() then
				prompt.left -= dt
			end
			local title = prompt.title
			if title and prompt.offer == offer then
				title.Text = titleText(prompt)
			end
		end
		-- The server's ReviveOver normally lands first; this only tidies up if it's late.
		if prompt.offer == offer then
			RevivePrompt.finish(prompt)
		end
	end)
end

-- The player's Infinity Gems, from their data. Gems bought while the panel stepped aside for the
-- shop bring it back once they cover the cost.
function RevivePrompt.setGems(prompt: Prompt, gems: number)
	local before = prompt.gems
	prompt.gems = gems
	local offer = prompt.offer
	if offer and gems ~= before then
		if prompt.close then
			-- Redraw with the new total.
			RevivePrompt.hide(prompt)
			RevivePrompt.reopen(prompt)
		elseif gems >= offer.cost and before < offer.cost then
			RevivePrompt.reopen(prompt)
		end
	end
end

function RevivePrompt.isOpen(prompt: Prompt): boolean
	return prompt.offer ~= nil
end

return RevivePrompt
