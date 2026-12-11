--!strict
-- helperWait: (issue 2893, Derek 2026-12-11) a customer whose cat a helper takes walks to the waiting area and sits or
-- stands there like the player's own customers (Spa/OwnerPickup); when that helper's wash is done their cat goes into
-- their carrier and they walk out happy; needs ownerPickup and waitLeft (waitSeats and waitCarrier for the seats and
-- the floor carrier); off by default
return { default = "off" }
