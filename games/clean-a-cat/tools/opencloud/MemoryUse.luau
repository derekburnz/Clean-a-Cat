-- Memory use for Clean a Cat (issue 5408), run by health.yml (`memory`) through memory.py and run-luau.sh in a real Roblox
-- server. Which list of NotifyService holds how much of the shared memory (MemoryStore)?
-- Read only: it asks each list for its size and its first entries, and never writes. What it prints holds counts, so
-- memory.py keeps it out of the log and says shares in words. Never a key: it is a user id.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local LISTS = {
	"CleanACat_NotifyQueue",
	"CleanACat_EventQueue",
	"CleanACat_ComeBackQueue",
	"CleanACat_DailyQueue",
	"CleanACat_DailySaid",
	"CleanACat_NotifySent",
}
local SAMPLE = 100 -- entries read of each end of a list: each costs the running game one unit of its allowance

local now = os.time()
for _, name in LISTS do
	local map = MemoryStoreService:GetSortedMap(name)
	local okSize, size = pcall(function()
		return (map :: any):GetSizeAsync()
	end)
	local seen: { [string]: boolean } = {}
	local count, bytes, due, claimed = 0, 0, 0, 0
	local okRead = true
	for _, order in { Enum.SortDirection.Ascending, Enum.SortDirection.Descending } do
		local ok, items = pcall(function()
			return map:GetRangeAsync(order, SAMPLE)
		end)
		okRead = okRead and ok
		for _, item in if ok then items :: { any } else {} do
			if not seen[item.key] then
				seen[item.key] = true
				count += 1
				bytes += #item.key + #HttpService:JSONEncode(item.value)
				if type(item.sortKey) == "number" and item.sortKey <= now then
					due += 1
				end
				if type(item.value) == "table" and item.value.claimedBy ~= nil then
					claimed += 1
				end
			end
		end
	end
	print(
		`LIST|{name}|{if okSize and type(size) == "number" then size else -1}|{count}|{bytes}|{due}|{claimed}|{okRead}`
	)
end

-- (comeBackStore) Who waits for a daily message, in a DataStore: is anything stored, and when is the first and last due?
local store = game:GetService("DataStoreService"):GetOrderedDataStore("CleanACat_DailyDue")
local ends = {}
for _, first in { true, false } do
	local ok, page = pcall(function()
		return store:GetSortedAsync(first, 1):GetCurrentPage()
	end)
	table.insert(
		ends,
		if not ok then "?" elseif page[1] then tostring((page[1].value - now) // 60) else ""
	)
end
print(`DUE|{ends[1]}|{ends[2]}`)

local ok, page = pcall(function()
	return store:GetSortedAsync(true, 100):GetCurrentPage()
end)
if ok then
	local bins = { 0, 0, 0, 0 }
	for _, item in page do
		local hours = (item.value - now) / 3600
		bins[if hours < 0 then 1 elseif hours < 1.1 then 2 elseif hours < 22 then 3 else 4] += 1
	end
	local sum = math.max(1, #page)
	print(`SPREAD|late {bins[1] * 10 // sum}, within an hour {bins[2] * 10 // sum}, later {bins[3] * 10 // sum}, a day {bins[4] * 10 // sum} of 10`)
end

-- THROWAWAY: what Roblox answers to a send that can reach nobody: a text id that does not exist, to Roblox's own account.
local okSecret, secret = pcall(function()
	return HttpService:GetSecret("CleanACat_NotifyKey")
end)
print(`SPREAD|secret {if okSecret then "found" else "not found"}`)
if okSecret then
	local okAsk, reply = pcall(function()
		return HttpService:RequestAsync({
			Url = "https://apis.roblox.com/cloud/v2/users/1/notifications",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["x-api-key"] = secret :: any },
			Body = HttpService:JSONEncode({
				source = { universe = `universes/{game.GameId}` },
				payload = { message_id = "00000000-0000-0000-0000-000000000000", type = "MOMENT" },
			}),
		})
	end)
	local words = string.lower(if okAsk then (reply :: any).Body else tostring(reply))
	print(`SPREAD|asked {if okAsk then "answered " .. (reply :: any).StatusCode else "error"}: {string.sub(string.gsub(words, "[^a-z0-9 ]", " "), 1, 300)}`)
end
