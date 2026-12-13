--!nonstrict
-- Gamepass and Developer Product IDs.
-- Replace the 0s with your real IDs from Creator Hub > Monetization. While an ID is 0 the item shows as
-- "not set up" and can't be bought. In Studio, set DevGrantAllPasses = true to test pass features.

local Monetization = {}

Monetization.DevGrantAllPasses = false -- Studio-only testing switch (ignored on live servers)

Monetization.Passes = {
	{ id = "AutoOpen", name = "Auto-Open", desc = "Open packs as soon as they're ready", passId = 0, price = 199 },
	{ id = "AutoPlace", name = "Auto-Place", desc = "Fill your floor with packs automatically", passId = 0, price = 149 },
	{ id = "AutoBuy", name = "Auto-Buy", desc = "Buy conveyor & market packs automatically", passId = 0, price = 249 },
	{ id = "ConveyorX2", name = "Conveyor Speed x2", desc = "Packs flow twice as often", passId = 0, price = 129 },
	{ id = "AutoCollect", name = "Auto-Collect", desc = "Cash goes straight to your wallet", passId = 0, price = 179 },
	{ id = "Cash2x", name = "2x Cash", desc = "Permanent 2x $/s", passId = 0, price = 99, cashMult = 2 },
	{ id = "Cash3x", name = "3x Cash", desc = "Permanent 3x $/s", passId = 0, price = 249, cashMult = 3 },
	{ id = "Cash4x", name = "4x Cash", desc = "Permanent 4x $/s", passId = 0, price = 399, cashMult = 4 },
	{ id = "Cash12x", name = "12x Cash", desc = "Permanent 12x $/s", passId = 0, price = 1299, cashMult = 12 },
}

-- `paidRandom = true` marks products that give a random item: they are hidden/blocked for players whose
-- PolicyService ArePaidRandomItemsRestricted is true, and the odds window must be shown before purchase.
Monetization.Products = {
	{ id = "RestockMarket", name = "Restock Market Now", desc = "Refill your Card Market stock instantly", productId = 0, price = 29 },
	{ id = "InstantMarketPack", name = "Instant Market Pack", desc = "Buy one Market pack without cash", productId = 0, price = 19, paidRandom = true },
	{ id = "UpgradeLevel", name = "Instant Upgrade", desc = "+1 level to the chosen upgrade", productId = 0, price = 25 },
	-- Instant cash. Cash buys random packs, so these count as paid random items too (hidden when restricted).
	{ id = "CashSmall", name = "Cash Bag", desc = "10 minutes of income", productId = 0, price = 49, paidRandom = true, cashMinutes = 10 },
	{ id = "CashMedium", name = "Cash Crate", desc = "1 hour of income", productId = 0, price = 199, paidRandom = true, cashMinutes = 60 },
	{ id = "CashLarge", name = "Cash Vault", desc = "6 hours of income", productId = 0, price = 799, paidRandom = true, cashMinutes = 360 },
}

-- Cash given by an instant-cash product (minimum so new players still get something).
function Monetization.cashAmount(product, income)
	return math.max(income * 60 * product.cashMinutes, 1000 * product.cashMinutes)
end

Monetization.PassById = {}
for _, p in Monetization.Passes do
	Monetization.PassById[p.id] = p
end
Monetization.ProductById = {}
for _, p in Monetization.Products do
	Monetization.ProductById[p.id] = p
end

return Monetization
