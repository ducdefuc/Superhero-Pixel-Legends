--!strict
-- What the New Year window's two selling pages share (docs/NEW_YEAR_EVENT.md): the paper that drifts down over the
-- stage, the ribbon with LIMITED and the clock, and the real price of a product.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale

local CONFETTI = 16

local PageParts = {}

-- Gold and colored paper over the page's left half, down to `floor`. Returns what moves it; `elapsed` is the page's.
function PageParts.confetti(page: Frame, floor: number, zIndex: number): (dt: number, elapsed: number) -> ()
	local bits: { { frame: Frame, x: number, y: number, speed: number, sway: number } } = {}
	local rng = Random.new()
	for index = 1, CONFETTI do
		local bit = MoreKit.frame("Confetti", at(0, 0), at(0.011, 0.011), page, zIndex)
		bit.BackgroundTransparency = 0.1
		bit.BackgroundColor3 = if index % 3 == 0 then Color3.fromHSV(rng:NextNumber(), 0.6, 1) else C.Gold
		bit.SizeConstraint = Enum.SizeConstraint.RelativeYY
		table.insert(bits, {
			frame = bit,
			x = rng:NextNumber(0.02, 0.45),
			y = rng:NextNumber(0, 0.8),
			speed = rng:NextNumber(0.04, 0.1),
			sway = rng:NextNumber(0, 2 * math.pi),
		})
	end
	return function(dt: number, elapsed: number)
		for _, bit in bits do
			bit.y += bit.speed * dt
			if bit.y > floor + 0.03 then
				bit.y = -0.02
			end
			local sway = math.sin(elapsed * 1.6 + bit.sway)
			bit.frame.Position = at(bit.x + 0.012 * sway, bit.y)
			bit.frame.Rotation = 60 * sway
		end
	end
end

-- The dark ribbon over the right half: LIMITED in the rainbow's colors, and until when. Returns what keeps it right.
function PageParts.ribbon(page: Frame, zIndex: number): (flow: ColorSequence) -> ()
	local ribbon = MoreKit.frame("Ribbon", at(0.47, 0.068), at(0.447, 0.075), page, zIndex)
	ribbon.BackgroundColor3 = C.Ink
	ribbon.BackgroundTransparency = 0.2
	Theme.corner(ribbon, 4)
	local limited = Theme.text("Limited", "LIMITED", C.White, at(0.03, 0.08), at(0.4, 0.84), ribbon, {
		align = Enum.TextXAlignment.Left,
		strokeThickness = 2.4,
		zIndex = zIndex + 1,
	})
	local rainbow = Rainbow.paint(limited)
	local clock = Theme.text("Clock", "", C.White, at(0.45, 0.18), at(0.52, 0.64), ribbon, {
		align = Enum.TextXAlignment.Right,
		strokeThickness = 1.8,
		zIndex = zIndex + 1,
	})
	return function(flow: ColorSequence)
		rainbow.Color = flow
		clock.Text = `ENDS IN {EventClock.short(EventClock.left(NewYearConfig.EVENT))}`
	end
end

-- Asks Roblox what a developer product costs now; `onPrice` gets it, once it's there.
function PageParts.askPrice(productId: number, onPrice: (robux: number) -> ())
	if productId == 0 then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(productId, Enum.InfoType.Product)
		end)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			onPrice(info.PriceInRobux)
		end
	end)
end

return PageParts
