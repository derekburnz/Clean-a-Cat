--!strict
-- giveUpSure: a Give up button that shows always works (issue 4169; Derek 2026-12-23: "give up not working sometimes
-- after used last cat"). The device names its cat and asks again until the cat is gone, the server clears a cat it does
-- not have in the tub from the device, and one of a new spa's first customers may be given up once the first minutes
-- are over (Shared.GiveUpRules; ScrubController.giveUp, SpaService.onGiveUp). Needs giveUp.
return { default = "off" }
