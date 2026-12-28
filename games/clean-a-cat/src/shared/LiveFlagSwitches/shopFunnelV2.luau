--!strict
-- shopFunnelV2: the funnel shop_v2 in shop_v1's place (issue 4711, shared/ShopTrackRules.luau,
-- server/Util/ShopFunnel.luau, server/Services/ShopTrackService.luau, client/Controllers/ShopTrackController.luau): a
-- purchase prompt counts only when it was asked for from the Shop in the visit that is open. Also adds to purchase_step
-- where the prompt was asked for, "shop" or "other". Analytics only. Needs nothing.
return { default = "off" }
