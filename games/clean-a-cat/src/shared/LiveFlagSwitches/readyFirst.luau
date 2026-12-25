--!strict
-- readyFirst: (issue 4535) what the server sends a player who is still joining waits until their client listens, so a
-- slow device's Build window, Pets and more never miss the first state. Nothing looks different on a fast one.
-- Read by NetService (Util/JoinHold.FLAG).
return { default = "off" }
