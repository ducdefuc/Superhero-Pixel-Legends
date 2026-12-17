--!strict
-- The client only sends the key of one of its own items and the requested count.
-- quality and rank are snapshots of the specific copy both players review.
export type Item = {
	key: string,
	kind: string,
	id: string,
	count: number,
	uid: number?,
	quality: number?,
	rank: number?,
	paid: boolean?,
	equipped: string?,
}
export type Pending = {
	id: string,
	outgoing: { Item },
	incoming: { Item },
	gearSlots: number,
	petSlots: number,
}
return {
	LEVEL = 30,
	SLOTS = 6,
	INVITE_SECONDS = 25,
	IDLE_SECONDS = 120,
	REVIEW_SECONDS = 4,
	REQUEST_GAP = 10,
}
