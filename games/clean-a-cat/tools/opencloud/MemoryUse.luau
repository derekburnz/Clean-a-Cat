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

-- Whether this place may make web requests at all, which every message needs. No key, and nothing is sent.
local asked, answer = pcall(function()
	return HttpService:RequestAsync({
		Url = "https://apis.roblox.com/cloud/v2/users/1",
		Method = "GET",
	})
end)
print(
	`WEB|{if not asked and string.find(tostring(answer), "not enabled", 1, true)
		then "off"
		else "on"}`
)
