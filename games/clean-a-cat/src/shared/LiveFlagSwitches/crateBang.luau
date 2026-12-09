--!strict
-- crateBang (issue 2607): while unopened crates are held, a red "!" on the Cats button (a window that is a tab of
-- another lights its group lead's button; UI.setSideAlert), on the Pets tab and on the crate in the Pets window's
-- crates row; all clear once every crate is opened. Read by UI init and UI/PetsWindow. Client only; off by default.
return { default = "off" }
