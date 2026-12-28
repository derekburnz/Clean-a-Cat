--!strict
-- hotelHops: (issue 4731): a Cat Hotel playroom guest never crosses the room in the air. Between two high spots (a
-- window, a cat tree, a shelf, the condo's roof, a bed) it jumps down beside the first, walks round the pieces to the
-- foot of the second and jumps up; two spots a short leap apart are one jump. Before, it walked at the height of one
-- of them. Read by client/Effects/HotelStroll and HotelController through shared/HotelHopRules; looks only. Needs
-- hotelPlay, and hotelStroll or hotelLife for the walk on its legs.
return { default = "off" }
