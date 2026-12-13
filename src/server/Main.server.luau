--!nonstrict
-- Server entry point. Order matters: services register onLoaded callbacks in this order.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)

local Services = script.Parent.Services
local MapBuilder = require(Services.MapBuilder)
local DataService = require(Services.DataService)
local MonetizationService = require(Services.MonetizationService)
local BaseService = require(Services.BaseService)
local PackService = require(Services.PackService)
local ConveyorService = require(Services.ConveyorService)
local MarketService = require(Services.MarketService)
local ProgressionService = require(Services.ProgressionService)
local EconomyService = require(Services.EconomyService)
local StationService = require(Services.StationService)

MapBuilder.build()
Net.startServer()

MonetizationService.start()
BaseService.start()
PackService.start()
ConveyorService.start()
MarketService.start()
ProgressionService.start()
EconomyService.start()
StationService.start()
DataService.start() -- last: begins loading players once every service is listening

print("[CarCardPackTycoon] server ready")
