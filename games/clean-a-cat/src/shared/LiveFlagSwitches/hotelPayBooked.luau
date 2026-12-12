--!strict
-- hotelPayBooked: (issue 2957) a Cat Hotel stay booked under hotelBig (it keeps minutes) pays its minute rate when
-- collected where hotelBig is off, not the 0 the hour table gives 10 and 30 minute stays (HotelRules.payStay). Server
-- and client.
return { default = "off" }
