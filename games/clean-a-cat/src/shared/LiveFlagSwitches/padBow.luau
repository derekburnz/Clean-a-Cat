--!strict
-- padBow: issue 5113: at the bow step on a controller the wash hand goes to the bow by itself, the guide shows A and
-- "Press", the hint says "Press the bow" with no drag, and a press anywhere picks the one bow. Before, the hand stayed on
-- the cat, where a press does nothing, under a guide that said to hold and drag. Needs padWash and padGaps. Client only.
-- First session.
return { default = "off" }
