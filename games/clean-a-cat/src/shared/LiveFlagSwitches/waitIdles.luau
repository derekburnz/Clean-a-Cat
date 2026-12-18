--!strict
-- waitIdles: (issue 3494) seated waiting owners stop moving in step: each gets a seed of its own and plays a changing
-- mix of acts while it waits: the look round, checking a phone, dozing off and waking with a start, headphones on and
-- nodding to a beat, a stretch. Needs ownerSit (acts play only once seated). Reduced Motion: no acts. Client only
-- (Effects/WaitIdle, Effects/CustomerFigure); no remote or save field; off by default
return { default = "off" }
