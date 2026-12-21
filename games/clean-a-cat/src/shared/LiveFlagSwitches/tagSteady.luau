--!strict
-- tagSteady (issue 3743, Derek 2026-12-21: "dont move the circles up and down when cat stands/lies down"): the face
-- bubble and heart bar over each waiting counter cat hang from a small invisible part at the cat's rest height, so
-- they hold still while the cat loafs, sleeps or stretches (CounterCardController, steadyFor and moveSteady). This
-- device only, nothing on the server. Off: they ride the cat's Body as before.
return { default = "off" }
