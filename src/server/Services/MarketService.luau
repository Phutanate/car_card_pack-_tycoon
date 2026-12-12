--!nonstrict
-- Card Market: offers refresh for everyone at the same moment every 12 minutes (seeded by the time window,
-- so every server shows the same stock). Each player has their own limited stock counts.

local Shared = game:GetService("ReplicatedStorage").Shared
local GameData = require(Shared.GameData)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local PackService = require(script.Parent.PackService)
local MonetizationService = require(script.Parent.MonetizationService)
local MapBuilder = require(script.Parent.MapBuilder)

local MarketService = {}

MarketService.REFRESH_SECONDS = 12 * 60
MarketService.OFFER_COUNT = 6

local currentId, currentOffers

local function windowId()
	return math.floor(workspace:GetServerTimeNow() / MarketService.REFRESH_SECONDS)
end

local function generateOffers(id)
	local r = Random.new(id * 7919 + 17)
	local offers = {}
	for i = 1, MarketService.OFFER_COUNT do
		local kindRoll = r:NextNumber()
		local kind = kindRoll < 0.08 and "Diamond" or kindRoll < 0.3 and "Gold" or "Standard"
		-- lower brands are more common
		local brandIndex = math.clamp(math.floor(1 + (r:NextNumber() ^ 1.6) * #GameData.Brands), 1, #GameData.Brands)
		local brand = GameData.Brands[brandIndex]
		local packId = kind == "Standard" and brand.id or (brand.id .. "_" .. kind)
		local pack = GameData.Packs[packId]
		local discountRoll = r:NextNumber()
		local discount = discountRoll < 0.1 and 0.4 or discountRoll < 0.3 and 0.25 or discountRoll < 0.5 and 0.1 or 0
		local stock = kind == "Diamond" and r:NextInteger(1, 2) or kind == "Gold" and r:NextInteger(1, 3) or r:NextInteger(2, 5)
		offers[i] = {
			index = i,
			packId = packId,
			stock = stock,
			discount = discount,
			price = math.floor(pack.price * (1 - discount)),
		}
	end
	return offers
end

function MarketService.offers()
	local id = windowId()
	if id ~= currentId then
		currentId = id
		currentOffers = generateOffers(id)
	end
	return currentOffers, currentId
end

local function playerMarket(data)
	local _, id = MarketService.offers()
	if data.market.id ~= id then
		data.market = { id = id, bought = {} }
	end
	return data.market
end

local function remaining(data, offer)
	local m = playerMarket(data)
	return offer.stock - (m.bought[tostring(offer.index)] or 0)
end

function MarketService.buy(player, index, free)
	local data = DataService.get(player)
	local offers = MarketService.offers()
	local offer = offers[index]
	if not offer then
		return { ok = false, err = "Offer not found" }
	end
	if not free then
		if remaining(data, offer) <= 0 then
			return { ok = false, err = "Sold out" }
		end
		if data.cash < offer.price then
			return { ok = false, err = "Not enough cash" }
		end
		data.cash -= offer.price
	end
	local m = playerMarket(data)
	local key = tostring(offer.index)
	m.bought[key] = math.min(offer.stock, (m.bought[key] or 0) + 1)
	PackService.givePack(player, offer.packId, 1)
	DataService.markDirty(player)
	return { ok = true }
end

function MarketService.start()
	Net.handle("GetMarket", function(player)
		local data = DataService.get(player)
		local offers, id = MarketService.offers()
		local list = {}
		for _, o in offers do
			local c = table.clone(o)
			c.remaining = remaining(data, o)
			table.insert(list, c)
		end
		return {
			ok = true,
			offers = list,
			refreshAt = (id + 1) * MarketService.REFRESH_SECONDS,
		}
	end)

	Net.handle("MarketBuy", function(player, index)
		if typeof(index) ~= "number" then
			return { ok = false }
		end
		return MarketService.buy(player, index)
	end)

	Net.handle("MarketBuyAll", function(player)
		local data = DataService.get(player)
		local bought = 0
		for _, o in MarketService.offers() do
			while remaining(data, o) > 0 and data.cash >= o.price do
				if not MarketService.buy(player, o.index).ok then
					break
				end
				bought += 1
			end
		end
		return { ok = bought > 0, err = bought == 0 and "Nothing affordable" or nil, count = bought }
	end)

	MonetizationService.registerProduct("RestockMarket", function(player, session)
		playerMarket(session.data).bought = {}
		Net.push(player, "MarketChanged")
		return true
	end)

	MonetizationService.registerProduct("InstantMarketPack", function(player, session, index)
		local offers = MarketService.offers()
		index = typeof(index) == "number" and offers[index] and index or 1
		local r = MarketService.buy(player, index, true)
		Net.push(player, "MarketChanged")
		return r.ok
	end)

	-- countdown sign + broadcast refresh + Auto-Buy Market
	task.spawn(function()
		local lastId
		while true do
			task.wait(1)
			local _, id = MarketService.offers()
			local left = (id + 1) * MarketService.REFRESH_SECONDS - workspace:GetServerTimeNow()
			local timer = MapBuilder.getMap().Hub:FindFirstChild("MarketTimer")
			if timer then
				timer:FindFirstChildWhichIsA("SurfaceGui").Timer.Text = "Restock in " .. Format.time(left)
			end
			if lastId and id ~= lastId then
				Net.pushAll("Notify", { text = "The Card Market has restocked!", color = "Purple" })
				Net.pushAll("MarketChanged")
			end
			lastId = id
		end
	end)

	task.spawn(function()
		while true do
			task.wait(5)
			for player, s in DataService.all() do
				local data = s.data
				if s.passes.AutoBuy and data.toggles.autoBuy then
					local any = false
					for _, o in MarketService.offers() do
						local pack = GameData.Packs[o.packId]
						if pack.brandIndex >= (data.autoBuyMinBrand or 1) then
							while remaining(data, o) > 0 and data.cash >= o.price do
								if not MarketService.buy(player, o.index).ok then
									break
								end
								any = true
							end
						end
					end
					if any then
						Net.push(player, "MarketChanged")
					end
				end
			end
		end
	end)
end

return MarketService
