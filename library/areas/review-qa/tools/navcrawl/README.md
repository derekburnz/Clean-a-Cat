# Navigation crawler (issue 2714)

Use it for any UI or navigation QA pass, and after a change to the HUD's buttons or to how a window opens or closes. It needs no Studio.

```
cd games/clean-a-cat/tools/cloudcheck && npm ci && cd -      # once
W=667 H=375 node library/areas/review-qa/tools/navcrawl/navcrawl.mjs > /tmp/nav-667x375.txt
```

It starts the real UI in the UI gate's fake Roblox with every switch dev has on (all but `dev-switch-hold.txt`), then `crawl.luau` taps every HUD button and every button in every window. The map it prints says which window each button opens, each window's X, and every way into each window (`ENTRY` lines). A window with no way in, two ways in, or no X is a finding (Derek's HUD rule: one way into each screen). Windows opened from the world (Board, Stall, Hotel, Gift, Queue) or from rows that need save state show `NONE`.

- Sizes for a pass: 667 x 375, 705 x 338, 844 x 390 and a tablet (1133 x 744). `TOUCH=0` is a mouse. About ten minutes a size.
- Keep each pass's maps in the shared folder under `work/<issue>-<name>/` and diff against the last pass.
- It runs in place and reads the gate's files; never copy it into `tools/cloudcheck`.
- A new HUD button or core gui call the shim lacks shows as `CRAWL ERROR`: stub it at the top of `crawl.luau`, as `GetCoreGuiEnabled` is.
