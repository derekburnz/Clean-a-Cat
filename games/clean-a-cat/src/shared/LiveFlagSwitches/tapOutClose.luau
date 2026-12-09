--!strict
-- tapOutClose (issue 2533, Derek 2026-12-09): a tap or click on the dim around an open window closes it, as its X
-- does; a tap on the window itself does nothing new. A window whose X is hidden stays open. Read by
-- client/UI/Window.luau (and ShopWindow resets its info card on close). Client only, no remote or save.
return { default = "off" }
