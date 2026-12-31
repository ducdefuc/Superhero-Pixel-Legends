--!strict
local Trade = require(script.Parent.Parent.Trade.TradeConfig)
export type Item = Trade.Item
export type Lot = {
	id: string,
	seller: number,
	item: Item,
	start: number,
	ends: number,
	bid: number,
	bids: number,
	buyer: number,
	token: string,
	version: number,
	state: string,
	at: number,
}
export type Hold = { token: string, amount: number, version: number, item: Item, pending: boolean }
-- `lasts`: how long the seller's auction ran, for RELIST. Wins and mail from before 2026-12-31 have none.
export type Mail = {
	id: string,
	kind: string,
	item: Item,
	at: number,
	start: number,
	bid: number,
	lasts: number?,
}
export type Log = { kind: string, item: Item, at: number, amount: number }
export type Save = {
	listings: { [string]: Lot },
	holds: { [string]: Hold },
	bidOn: { [string]: number },
	slots: number,
	mail: { Mail },
	log: { Log },
	slotReceipts: { [string]: boolean },
	pending: string?,
	relist: Mail?,
}
return {}
