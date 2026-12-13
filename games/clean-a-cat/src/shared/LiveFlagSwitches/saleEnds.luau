--!strict
-- saleEnds: the launch sale's end date (issue 3062). With it on, sale cards say "Sale ends Jan 4" as a plain date (no
-- countdown) and from SaleRules.ENDS_AT (2027-01-04 00:00 UTC) no struck price shows. Read by SaleRules (running,
-- endsWords, labelOf, was), ShopLook and ShopWindow. Off by default.
return { default = "off" }
