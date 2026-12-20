--!strict
-- zRest: (issue 3698, Derek 2026-12-20) sleep Z's show only over resting cats: never over a cat in a crate or carrier
-- (marked Idle carrier, or inside a Carrier, a CleanACat_Prop_Carrier look or CounterCrate's counter copy), held still
-- or not, and with sleepStill's checks (no Z's over a hidden or moving cat) on as well; and a hotel guest dozing in a
-- bed (hotelLife) shows them (Effects/SleepZ, ZCloud, CatMotion, HotelStroll); client only; off by default
return { default = "off" }
