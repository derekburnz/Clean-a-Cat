--!strict
-- keepPaidItems: issue 2963. With it on, a server that writes back looks packs, Winter Bells items and sources, or
-- supplies keeps the ids it does not know (a newer publish's pack or item), so an older server never erases what a
-- player paid for or won. SaveKeep.PAID_FLAG; read by LooksPackService, BellService and SupplyService. Nothing a
-- player sees changes.
return { default = "off" }
