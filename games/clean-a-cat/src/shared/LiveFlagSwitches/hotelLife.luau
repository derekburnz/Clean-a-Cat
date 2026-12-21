--!strict
-- hotelLife (issue 3688): Cat Hotel playroom guests look alive. Each guest walks on its legs between play spots (no
-- slide, no hop in place, also with hotelStroll off), then does its spot's activity until it moves on: sits up and
-- looks round on a cat tree or shelf, dozes in a bed, eats at a bowl, runs through the tunnel, pounces at a toy. The
-- server picks each next spot from an activity no other guest is doing, so 3 guests show 3 activities. A guest drawn
-- again elsewhere walks over. Shared/HotelLifeRules, Effects/HotelStroll, Controllers/HotelController, HotelService.
-- Needs hotelPlay. Looks only: stays, pay, rewards and saves are unchanged.
return { default = "off" }
