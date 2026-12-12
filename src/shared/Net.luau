--!nonstrict
-- Tiny networking layer: one RemoteFunction for client requests, one RemoteEvent for server pushes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local IS_SERVER = RunService:IsServer()
local folder
local requestRemote: RemoteFunction
local pushRemote: RemoteEvent

local handlers = {}
local listeners = {}
local rate = {} -- [player] = { t, count }

local MAX_REQUESTS_PER_SECOND = 25

local function getFolder()
	if folder then
		return folder
	end
	if IS_SERVER then
		folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
		folder.Name = "Remotes"
		requestRemote = folder:FindFirstChild("Request") or Instance.new("RemoteFunction")
		requestRemote.Name = "Request"
		requestRemote.Parent = folder
		pushRemote = folder:FindFirstChild("Push") or Instance.new("RemoteEvent")
		pushRemote.Name = "Push"
		pushRemote.Parent = folder
		folder.Parent = ReplicatedStorage
	else
		folder = ReplicatedStorage:WaitForChild("Remotes")
		requestRemote = folder:WaitForChild("Request")
		pushRemote = folder:WaitForChild("Push")
	end
	return folder
end

-- SERVER ---------------------------------------------------------------

function Net.handle(action: string, fn)
	handlers[action] = fn
end

function Net.push(player: Player, kind: string, payload)
	getFolder()
	pushRemote:FireClient(player, kind, payload)
end

function Net.pushAll(kind: string, payload)
	getFolder()
	pushRemote:FireAllClients(kind, payload)
end

function Net.startServer()
	getFolder()
	requestRemote.OnServerInvoke = function(player, action, payload)
		if type(action) ~= "string" then
			return { ok = false, err = "bad request" }
		end
		local now = os.clock()
		local r = rate[player]
		if not r or now - r.t > 1 then
			r = { t = now, count = 0 }
			rate[player] = r
		end
		r.count += 1
		if r.count > MAX_REQUESTS_PER_SECOND then
			return { ok = false, err = "Slow down!" }
		end
		local fn = handlers[action]
		if not fn then
			return { ok = false, err = "unknown action" }
		end
		local success, result = pcall(fn, player, payload)
		if not success then
			warn("[Net] " .. action .. " failed: " .. tostring(result))
			return { ok = false, err = "server error" }
		end
		return result or { ok = true }
	end
	Players.PlayerRemoving:Connect(function(p)
		rate[p] = nil
	end)
end

-- CLIENT ---------------------------------------------------------------

function Net.request(action: string, payload)
	getFolder()
	local ok, result = pcall(requestRemote.InvokeServer, requestRemote, action, payload)
	if not ok then
		return { ok = false, err = tostring(result) }
	end
	return result or { ok = false }
end

function Net.on(kind: string, fn)
	listeners[kind] = listeners[kind] or {}
	table.insert(listeners[kind], fn)
end

function Net.startClient()
	getFolder()
	pushRemote.OnClientEvent:Connect(function(kind, payload)
		for _, fn in listeners[kind] or {} do
			task.spawn(fn, payload)
		end
	end)
end

return Net
