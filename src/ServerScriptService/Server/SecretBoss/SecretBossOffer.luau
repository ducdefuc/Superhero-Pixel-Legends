--!strict
-- The secret boss is waiting for an answer (SecretBoss): the Infinite battle stands still while this clock runs. He
-- shows up DELAY seconds after the wave is cleared; the clock to choose starts when the pop-up is on the screen
-- (`seen`), and MORE INFO stops it once.
local SecretBoss = require(game:GetService("ReplicatedStorage").Features.SecretBoss.SecretBoss)

export type Offer = {
	-- Seconds until he shows up; nil once he has.
	delay: number?,
	-- Seconds the pop-up may still wait for a menu to close; nil once it's on the screen.
	hold: number?,
	-- Seconds left to choose.
	left: number,
	-- MORE INFO is open, with this many seconds of standing still left; nil when it's closed.
	reading: number?,
	-- MORE INFO's stop was used.
	read: boolean,
}

local SecretBossOffer = {}

function SecretBossOffer.new(): Offer
	return { delay = SecretBoss.DELAY, hold = SecretBoss.HOLD, left = SecretBoss.CHOOSE, reading = nil, read = false }
end

-- Moves the clock on. "Appear" the moment he shows up, "Leave" when it ran out, nil otherwise.
function SecretBossOffer.step(offer: Offer, dt: number): "Appear" | "Leave" | nil
	if offer.delay then
		offer.delay -= dt
		if offer.delay <= 0 then
			offer.delay = nil
			return "Appear"
		end
		return nil
	end
	if offer.hold then
		offer.hold -= dt
		return if offer.hold <= 0 then "Leave" else nil
	end
	if offer.reading then
		offer.reading -= dt
		if offer.reading <= 0 then
			offer.reading = nil
		end
		return nil
	end
	offer.left -= dt
	return if offer.left <= 0 then "Leave" else nil
end

-- He's there to be answered (his DELAY is over).
function SecretBossOffer.up(offer: Offer): boolean
	return offer.delay == nil
end

-- The pop-up is on the player's screen: the clock to choose starts.
function SecretBossOffer.seen(offer: Offer)
	if offer.delay == nil then
		offer.hold = nil
	end
end

-- MORE INFO opened or closed.
function SecretBossOffer.info(offer: Offer, open: boolean)
	if not open then
		offer.reading = nil
	elseif not offer.read and SecretBossOffer.up(offer) then
		offer.read = true
		offer.reading = SecretBoss.READ
	end
end

return SecretBossOffer
