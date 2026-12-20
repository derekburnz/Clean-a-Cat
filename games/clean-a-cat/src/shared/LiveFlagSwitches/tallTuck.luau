--!strict
-- tallTuck (issue 3561): a tab group's tallest window that fits the room but not with its X above it hangs from the
-- room's top with its X tucked in, at its own scale, as on its first open. Before, after a shorter tab of its group
-- had been drawn, it shrank to fit its X (Pets after Looks on a Fire 7: 2 % smaller, 43.1 px taps). Read by UI/Window.
-- Client only.
return { default = "off" }
