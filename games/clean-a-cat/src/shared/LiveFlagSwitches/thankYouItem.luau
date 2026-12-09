--!strict
-- thankYouItem: the Thank You item (issue 2359): a 25 Robux developer product (12 on the launch sale) a player can buy
-- again. The server grants it from the receipt and keeps the count in save.thanks; a buyer gets a gold heart on their
-- spa sign and the gate name sign and a gold heart before their name in chat (the same after one buy or many), and
-- with topSupporters on each buy's Robux go on the Top Supporters board. RequestThankYou opens Roblox's prompt, at
-- most ThankYouRules.DAILY_MAX buys a UTC day and one prompt each ThankYouRules.PROMPT_SECONDS. Off: no prompt opens,
-- no heart or chat tag shows, and a receipt that still arrives is granted and counted all the same. Read by
-- ThankYouService, SpaSignController and ThankYouController.
return { default = "off" }
