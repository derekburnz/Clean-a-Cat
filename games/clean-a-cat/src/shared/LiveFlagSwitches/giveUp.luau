--!strict
-- giveUp: (issue 3363; Derek 2026-12-16: "should have a small give up button in bottom left corner of the screen when
-- washing incase a player wants to stop their cat wash or is stuck and it will just make the cat go back to owner in
-- waiting area") a small Give up button at the bottom left while a customer's cat is washed; a second tap on "Sure?"
-- sends the cat back to its owner at the counter (RequestGiveUp, SpaService.onGiveUp), the wash starts over when the
-- cat is taken again and nothing is paid. Needs customerCarry. Never the opening's kitten, a stray or a tutorial
-- customer's cat. Off: no button, the server ignores the remote.
return { default = "off" }
