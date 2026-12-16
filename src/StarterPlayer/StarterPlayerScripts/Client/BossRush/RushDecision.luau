--!strict
-- The server owns the break. Every open prompt, including a confirmation,
-- expires with that break. The preview never grants or reserves an item.
local Features = game:GetService("ReplicatedStorage").Features
local Bosses = require(Features.BossRush.BossRushDefinitions)
local Rules = require(Features.BossRush.BossRushRules)
local Kit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local GearStats = require(Features.Gear.GearStats)
local P, C = Theme.PALETTES, Theme.COLORS
local Decision = {}
type Offer = { id: number, wave: number, seconds: number, items: { Kit.Piece } }

function Decision.create(layer: Frame, request: RemoteEvent, isPaused: () -> boolean)
	local dismiss: (() -> ())? = nil
	local offer: Offer? = nil
	local pieces: { Kit.Piece } = {}
	local clock: TextLabel? = nil
	local preview = Theme.text(
		"Pending",
		"",
		C.GoldLight,
		UDim2.fromScale(0.28, 0.726),
		UDim2.fromScale(0.44, 0.046),
		layer,
		{ zIndex = 2 }
	)
	preview.Visible = false
	local function update()
		local latest = pieces[#pieces]
		preview.Visible = latest ~= nil
		if latest then
			preview.Text =
				`{#pieces} PENDING  •  {string.upper(Kit.name(latest))} [{GearStats.grade(latest.quality)}]  •  CLEAR TO KEEP  >`
		end
	end
	local function close()
		if dismiss then
			dismiss()
			dismiss = nil
		end
		clock = nil
	end
	local function finish()
		offer = nil
		close()
		update()
	end
	local function reset()
		pieces = {}
		finish()
	end
	local present: (Offer, boolean) -> ()
	local confirming = false
	local inspect = Instance.new("TextButton")
	inspect.Name = "ReviewGear"
	inspect.BackgroundTransparency = 1
	inspect.Text = ""
	inspect.Size = UDim2.fromScale(1, 1)
	inspect.Parent = preview
	inspect.Activated:Connect(function()
		if offer or dismiss or #pieces == 0 then
			return
		end
		local function done()
			dismiss = nil
		end
		dismiss = Kit.dialog(
			layer,
			"PENDING GEAR",
			"Clear all 10 bosses to keep these drops.",
			pieces,
			{ { label = "BACK TO RUSH", palette = P.SpeedNormal, go = done } },
			done
		)
	end)
	local function abandon()
		close()
		local function cancel()
			dismiss = nil
			local pending = offer
			if pending then
				present(pending, false)
			end
		end
		dismiss = Kit.dialog(
			layer,
			"ABANDON RUSH?",
			"Lose the pile and all pending gear? Today's attempt stays available.",
			pieces,
			{
				{ label = "STAY", palette = P.SpeedNormal, go = cancel },
				{
					label = "ABANDON",
					palette = P.Leave,
					go = function()
						reset()
						request:FireServer("LeaveStage")
					end,
				},
			},
			cancel
		)
	end
	present = function(o: Offer, confirm: boolean)
		if o ~= offer then
			return
		end
		close()
		confirming = confirm
		local pile = Rules.pile(o.wave)
		local heading = `{Theme.withCommas(pile.gems)} GEMS  •  {pile.ore} ORE  •  {pile.emblemTokens} TOKENS`
		local actions: { Kit.Action } = {}
		local function send(action: string)
			if offer ~= o then
				return
			end
			finish()
			request:FireServer(action, o.id)
		end
		local function back()
			present(o, false)
		end
		if confirm then
			heading = heading
				.. "\nKeep only this pile and end today's run?"
				.. (if #pieces > 0 then " Gear below will be lost." else "")
			table.insert(actions, { label = "KEEP FIGHTING", palette = P.SpeedNormal, go = back })
			table.insert(actions, {
				label = "CASH OUT",
				palette = P.Leave,
				go = function()
					send("BankBossRush")
				end,
			})
		else
			heading = heading
				.. "\n"
				.. (if #pieces > 0 then "CLEAR ALL 10 TO KEEP THIS GEAR" else "CASH OUT ENDS TODAY'S RUN")
			table.insert(actions, { label = "ABANDON", palette = P.Leave, go = abandon })
			table.insert(actions, {
				label = "CASH OUT",
				palette = P.SpeedNormal,
				go = function()
					present(o, true)
				end,
			})
			table.insert(actions, {
				label = "CONTINUE",
				palette = P.AutoOn,
				go = function()
					send("ContinueRush")
				end,
			})
		end
		local cancel = if confirm then back else abandon
		local hide, modal = Kit.dialog(layer, "CELESTIAL RUSH", heading, pieces, actions, cancel)
		dismiss = hide
		clock = modal.titleLabel
	end
	local function show(o: Offer)
		offer = o
		pieces = o.items
		preview.Visible = false
		present(o, false)
		local nextBoss = Bosses.get(o.wave + 1)
		local title = if nextBoss then nextBoss.name else "NEXT BOSS"
		task.spawn(function()
			local left = o.seconds
			while offer == o and left > 0 do
				if clock then
					clock.Text = if confirming then `CASH OUT?  {math.ceil(left)}S` else `{title} IN {math.ceil(left)}S`
				end
				local dt = task.wait(0.1)
				if not isPaused() then
					left -= dt
				end
			end
			if offer == o then
				finish()
			end
		end)
	end
	return {
		show = show,
		reset = reset,
		finish = finish,
		abandon = abandon,
		expired = function(id: number)
			if offer and offer.id == id then
				finish()
			end
		end,
		drop = function(id: string, quality: number)
			table.insert(pieces, { gearId = id, quality = quality })
			update()
		end,
	}
end
return Decision
