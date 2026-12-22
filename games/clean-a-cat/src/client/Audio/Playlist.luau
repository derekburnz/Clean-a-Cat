--!strict
-- Playlist: the pure rules of the music (issue 2513), so specs cover them. Audio/init.luau plays what these pick.
--
-- Two playlists: "spa" (the two spa songs) inside a spa, "outdoor" (four soft Christmas carols, switch xmasMusic)
-- outside every spa. Shuffle is the default: each new song is a random one of the zone's list, never the one that
-- just played. A song the player picks (the music player, switch musicPlayer) turns shuffle off and keeps playing
-- (it repeats) until the player skips or turns shuffle back on; a skip with shuffle off steps to the next song in
-- the full list. A list whose songs have no upload ids yet falls back to the spa list, so nothing goes quiet.
-- For the holidays (issue 2891, switch xmasSpaMusic, only inside the Winter Bells dates) the spa list is "spaXmas":
-- the two spa songs with the two softest carols between them, so the spa feels a little Christmas.
-- While the player washes a cat (issue 4021, switch washMusic) the upbeat wash song plays over either list; it is not in
-- the player's song list, and a song the player picked stays on in its place.
--
--   Playlist.TRACKS                                    every song in list order: id (the cue), name, kind
--   Playlist.LISTS                                     zone -> its cue ids
--   Playlist.spaList(xmas)                              the spa's list: "spaXmas" in the season, else "spa"
--   Playlist.listFor(zone, outdoorOn, hasIds, xmas?)    the cue ids to shuffle in this zone
--   Playlist.shuffleNext(list, current, roll, hasIds)  a random playable song of `list`, never `current` if another fits
--   Playlist.stepNext(current, hasIds)                 the next playable song of TRACKS after `current`, wrapping
--   Playlist.washPlays(washing, shuffle, picked, hasIds)  whether the wash song takes over from the song playing
--   Playlist.settle(zone, reading, since, now, hold)   the zone once a new reading has held `hold` seconds

local Playlist = {}

export type Zone = "spa" | "outdoor"
export type Track = { id: string, name: string, kind: "spa" | "xmas" }

-- The order the music player lists them in. Names are the songs' own (the carols are public domain).
local TRACKS: { Track } = {
	{ id = "spaMusicA", name = "Warm Bubbles", kind = "spa" },
	{ id = "spaMusicB", name = "Fluff and Fold", kind = "spa" },
	{ id = "xmasBells", name = "Jingle Bells", kind = "xmas" },
	{ id = "xmasHalls", name = "Deck the Halls", kind = "xmas" },
	{ id = "xmasWish", name = "Merry Christmas", kind = "xmas" },
	{ id = "xmasNight", name = "Silent Night", kind = "xmas" },
}
Playlist.TRACKS = table.freeze(TRACKS)

local LISTS: { [string]: { string } } = {
	spa = { "spaMusicA", "spaMusicB" },
	outdoor = { "xmasBells", "xmasHalls", "xmasWish", "xmasNight" },
	-- in turn when nothing shuffles: a spa song, a carol, the other spa song, the other carol
	spaXmas = { "spaMusicA", "xmasNight", "spaMusicB", "xmasWish" },
}
Playlist.LISTS = table.freeze(LISTS)

Playlist.WASH_TRACK = "washMusicA" -- the wash song's cue (issue 4021)
Playlist.ZONE_HOLD = 1.5 -- seconds a new place must hold before the music follows it (an awning is not a door)

local function playable(list: { string }, hasIds: (string) -> boolean): { string }
	local out: { string } = {}
	for _, id in list do
		if hasIds(id) then
			table.insert(out, id)
		end
	end
	return out
end

-- The spa's list: the one with the carols mixed in while the holiday season is on (xmasSpaMusic).
function Playlist.spaList(xmas: boolean?): { string }
	if xmas == true then
		return Playlist.LISTS.spaXmas
	end
	return Playlist.LISTS.spa
end

-- The list to shuffle in `zone`: outdoor only with its switch on and at least one of its songs uploaded; else the
-- spa's list (`xmas`: the holiday season, see spaList).
function Playlist.listFor(
	zone: Zone,
	outdoorOn: boolean,
	hasIds: (string) -> boolean,
	xmas: boolean?
): { string }
	if zone == "outdoor" and outdoorOn and #playable(Playlist.LISTS.outdoor, hasIds) > 0 then
		return Playlist.LISTS.outdoor
	end
	return Playlist.spaList(xmas)
end

-- A random playable song of `list` (`roll` from 0 to 1), never `current` while another one can play.
function Playlist.shuffleNext(
	list: { string },
	current: string?,
	roll: number,
	hasIds: (string) -> boolean
): string?
	local options = playable(list, hasIds)
	if #options > 1 and current ~= nil then
		local at = table.find(options, current)
		if at then
			table.remove(options, at)
		end
	end
	if #options == 0 then
		return nil
	end
	return options[math.clamp(math.floor(math.clamp(roll, 0, 1) * #options) + 1, 1, #options)]
end

-- The next playable song in TRACKS order after `current` (the first when `current` is nil or unknown), wrapping.
function Playlist.stepNext(current: string?, hasIds: (string) -> boolean): string?
	local count = #Playlist.TRACKS
	local start = 0
	for i, track in Playlist.TRACKS do
		if track.id == current then
			start = i
			break
		end
	end
	for k = 1, count do
		local track = Playlist.TRACKS[(start + k - 1) % count + 1]
		if hasIds(track.id) then
			return track.id
		end
	end
	return nil
end

-- Whether `id` is one of the songs.
function Playlist.isTrack(id: any): boolean
	if type(id) ~= "string" then
		return false
	end
	for _, track in Playlist.TRACKS do
		if track.id == id then
			return true
		end
	end
	return false
end

-- Whether the wash song plays: during a wash, once it is uploaded, unless the player picked a song to keep.
function Playlist.washPlays(
	washing: boolean,
	shuffle: boolean,
	picked: string?,
	hasIds: (string) -> boolean
): boolean
	return washing and (shuffle or picked == nil) and hasIds(Playlist.WASH_TRACK)
end

-- The zone after a new reading at `now`. `since` is when the reading first differed from `zone` (nil while it
-- agrees). Returns the zone and the new `since`.
function Playlist.settle(
	zone: Zone,
	reading: Zone,
	since: number?,
	now: number,
	hold: number
): (Zone, number?)
	if reading == zone then
		return zone, nil
	end
	if since == nil then
		return zone, now
	end
	if now - since >= hold then
		return reading, nil
	end
	return zone, since
end

return table.freeze(Playlist)
