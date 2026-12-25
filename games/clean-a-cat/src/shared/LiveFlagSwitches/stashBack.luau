--!strict
-- stashBack (issue 4355; needs catStash): a cat nobody in the server has had for 15 minutes goes back to the
-- stash, so a server that has been up for hours does not hold every cat on every client. Read by AssetStashService.
-- Server only.
return { default = "off" }
