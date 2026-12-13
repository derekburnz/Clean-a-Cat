--!strict
-- pickOneEarly: (issue 2948) a customer pushed back from the front by a pick loses the early and heart flags a pick
-- stamped on them, so repeated picks cannot stamp every waiting customer (SpaService onPickCustomer). Server only.
return { default = "off" }
