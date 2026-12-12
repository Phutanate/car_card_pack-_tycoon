--!nonstrict
-- Gamepass ownership, Developer Product receipts and PolicyService checks for paid random items.

local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Monetization = require(Shared.Monetization)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)

local MonetizationService = {}

local productHandlers = {} -- [productKey] = fn(player, session, arg) -> granted
local pendingArg = {} -- [player][productKey] = arg
local passChangedCallbacks = {}

function MonetizationService.owns(player, passKey)
	local s = DataService.getSession(player)
	return s ~= nil and s.passes[passKey] == true
end

function MonetizationService.onPassChanged(fn)
	table.insert(passChangedCallbacks, fn)
end

function MonetizationService.registerProduct(productKey, fn)
	productHandlers[productKey] = fn
end

function MonetizationService.isPaidRandomRestricted(player)
	local s = DataService.getSession(player)
	return s == nil or s.paidRandomRestricted
end

local function setPass(player, key, owned)
	local s = DataService.getSession(player)
	if not s then
		return
	end
	s.passes[key] = owned or nil
	DataService.markDirty(player)
	for _, fn in passChangedCallbacks do
		task.spawn(fn, player, key)
	end
end

local function refreshPasses(player)
	for _, pass in Monetization.Passes do
		local owned = false
		if Monetization.DevGrantAllPasses and RunService:IsStudio() then
			owned = true
		elseif pass.passId ~= 0 then
			local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.passId)
			owned = ok and result
		end
		if owned then
			setPass(player, pass.id, true)
		end
	end
end

local function productKeyFromId(productId)
	for _, p in Monetization.Products do
		if p.productId == productId and productId ~= 0 then
			return p.id, p
		end
	end
	return nil
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local session = player and DataService.getSession(player)
	if not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = session.data
	if data.purchases[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key, product = productKeyFromId(info.ProductId)
	local handler = key and productHandlers[key]
	if not handler then
		warn("[Monetization] no handler for product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if product.paidRandom and session.paidRandomRestricted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local arg = pendingArg[player] and pendingArg[player][key]
	local ok, granted = pcall(handler, player, session, arg)
	if not ok or not granted then
		warn("[Monetization] grant failed: " .. tostring(granted))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	data.purchases[info.PurchaseId] = true
	table.insert(data.purchaseOrder, info.PurchaseId)
	while #data.purchaseOrder > 100 do
		data.purchases[table.remove(data.purchaseOrder, 1)] = nil
	end
	DataService.markDirty(player)
	DataService.save(player)
	Net.push(player, "Notify", { text = "Purchase complete: " .. product.name, color = "Purple" })
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, pass in Monetization.Passes do
			if pass.passId == passId then
				setPass(player, pass.id, true)
				Net.push(player, "Notify", { text = "Unlocked " .. pass.name .. "!", color = "Purple" })
			end
		end
	end)

	DataService.onLoaded(function(player, session)
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		session.paidRandomRestricted = not ok or info.ArePaidRandomItemsRestricted
		refreshPasses(player)
		DataService.markDirty(player)
	end)

	DataService.onRemoving(function(player)
		pendingArg[player] = nil
	end)

	Net.handle("BuyPass", function(player, key)
		local pass = Monetization.PassById[key]
		if not pass then
			return { ok = false }
		end
		if MonetizationService.owns(player, key) then
			return { ok = false, err = "Already owned" }
		end
		if pass.passId == 0 then
			return { ok = false, err = "This gamepass isn't set up yet (passId = 0)" }
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.passId)
		return { ok = true }
	end)

	Net.handle("BuyProduct", function(player, payload)
		if typeof(payload) ~= "table" then
			return { ok = false }
		end
		local product = Monetization.ProductById[payload.id]
		if not product then
			return { ok = false }
		end
		if product.paidRandom and MonetizationService.isPaidRandomRestricted(player) then
			return { ok = false, err = "Not available in your region" }
		end
		if product.productId == 0 then
			return { ok = false, err = "This product isn't set up yet (productId = 0)" }
		end
		pendingArg[player] = pendingArg[player] or {}
		pendingArg[player][product.id] = payload.arg
		MarketplaceService:PromptProductPurchase(player, product.productId)
		return { ok = true }
	end)
end

return MonetizationService
