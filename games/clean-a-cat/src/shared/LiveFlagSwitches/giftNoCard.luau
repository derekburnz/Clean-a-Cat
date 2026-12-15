--!strict
-- giftNoCard (issue 3158, the wash loop timing run: Suds's "A gift for you! A free pet is waiting" card opened by
-- itself at join, against "no menu opens by itself"): the gift ask is never queued while the group reward stand's red
-- "!" shows in town (GiftRules.askDue, GiftCardController). Without the stand the ask stays. Client only. First session.
return { default = "off" }
