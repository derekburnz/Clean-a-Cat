--!strict
-- sudsHop: (issue 4130) in the opening Suds hops into the tub in view, as a customer's cat does. The wash screen hid
-- him as a figure the moment its room appeared, part way through his hop, so the tub stood empty until the server's
-- kitten came. With the switch on, OpeningController sets him down straight under Workspace under the carried cat's
-- name (WashScreenRules.heldName), which the wash screen leaves alone. Read by Controllers/OpeningController.
return { default = "off" }
