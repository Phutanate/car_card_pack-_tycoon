--!nonstrict
-- Big number formatting: K, M, B, T, Q, QN, S, SP, OC, N, DC ...

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Q", "QN", "S", "SP", "OC", "N", "DC", "UD", "DD" }

function Format.number(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	local result
	if n < 1000 then
		if n < 10 and n ~= math.floor(n) then
			result = string.format("%.1f", n)
		else
			result = tostring(math.floor(n))
		end
	else
		local tier = math.min(math.floor(math.log10(n) / 3), #SUFFIXES - 1)
		local scaled = n / 10 ^ (tier * 3)
		local text
		if scaled >= 100 then
			text = string.format("%d", math.floor(scaled))
		elseif scaled >= 10 then
			text = string.format("%.1f", math.floor(scaled * 10) / 10)
		else
			text = string.format("%.2f", math.floor(scaled * 100) / 100)
		end
		result = text .. SUFFIXES[tier + 1]
	end
	return (negative and "-" or "") .. result
end

function Format.cash(n: number): string
	return "$" .. Format.number(n)
end

function Format.perSec(n: number): string
	return "$" .. Format.number(n) .. "/s"
end

function Format.time(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	if m >= 60 then
		return string.format("%d:%02d:%02d", math.floor(m / 60), m % 60, s)
	end
	return string.format("%d:%02d", m, s)
end

return Format
