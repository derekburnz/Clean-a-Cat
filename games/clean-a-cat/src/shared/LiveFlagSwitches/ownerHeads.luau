--!strict
-- ownerHeads: (issue 2610, Derek 2026-12-09) each spa owner's Roblox headshot and display name float high in the sky
-- over their spa, so players find their own spa (gold ring) and their friends' spas from anywhere in town; a head
-- goes when its player leaves. Read by OwnerHeadController with OwnerHeadRules; client only, nothing over the
-- network, no save change; off by default
return { default = "off" }
