--!strict
-- petFit: the Pets window's round pet pictures are bigger in their tiles and show the whole pet, framed on its own
-- size so wings, fans and tall crowns stay inside the circle (issue 3511). Read by UI/PetsWindow, which draws through Portraits.drawPet.
-- Its go-live line is docs/growth/go-live/petFit.md.
return { default = "off" }
