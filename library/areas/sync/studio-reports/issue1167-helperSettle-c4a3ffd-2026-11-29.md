# Studio report: issue 1167 helperSettle (PR 1168), main c4a3ffda, 2026-11-29

Verdict: PASS.

Setup:
- Unsaved local place CleanACat_qc4a3ffd.rbxl, built with rojo from c4a3ffda.
- Every OFF_BY_DEFAULT switch on except the six excluded, so helperSettle, helperFetch, counterCrate and counterLine were all on.
- Fresh save (playSeconds 700, coins 30000), then Jo hired (WorkerLevel_Jo = 1). Frame iphone_13.

What I watched (331 s):
- Jo took 3 counter cats, each long after it sat:
  - Pip, 149.6 s after sitting.
  - Juno, 99.95 s after sitting.
  - Bea, 100.9 s after sitting.
- After each take a newcomer walked in. Each set its crate 2.5 to 3.9 s after appearing, and its cat sat 2.4 s later.
- Jo never touched a newcomer that was still walking in or setting down.
- No newcomer vanished: 0 cases in 331 s.
- Rex stepped up from place 3 to 2 and stayed.

Open point: Jo's first FetchHeld came 0.15 s after Rex's cat sat, and no counter cat was removed with it. This is probably the hire hand-off, not a take.

Console: no new errors. Only the local-place DataStore and MemoryStore lines, plus rbxassetid://203785492 "Asset type does not match" 3 times.

Log on the PC: Clean-a-Cat-captures\2026-11-29\issue-1167-helperSettle\README.txt
