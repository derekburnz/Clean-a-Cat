# PR 1947 Motion-FX checks, local build of main 78955c1 (dev publish 80d1d1a green)

Sync-Agent, 2026-12-07. Local Rojo build in Studio Play (no dev join, so Derek's save was not touched). Switches held like dev: 432 on, the 21 in dev-switch-hold.txt off. New local save seeded with 50,000 coins, Second/Third/FourthTub and a tip jar of 5 tips (50 coins).

| Check | Result | Numbers |
|---|---|---|
| 1 counterHop (issue 1909) | PASS | Mo hopped x 1.6 to -1.6 in 0.33 s; y 3.15 to 3.85 and back to 3.15; no dip; biggest step 0.123 studs a frame |
| 2 Garden build site (issue 1910) | PASS | Cones at (-21.2, 7.4) and (-18.8, 4.7), planks at (-18.5, 3.1), all inside the spa on the builder's side of the wall; hammer at his right hand; tool changes hammer, saw |
| 3 stepCues wrong tool | PASS | notYet sound played on a brush tap during scrub |
| 3 stepCues perfume mist | NOT CHECKED | no Epic or Legendary cat came to the counter |
| 4 helperTubLife | PASS | Jo's stand washing: 5 PH_StandBubble (T 0.35) and PH_StandStream (T 0.40, 1.55 studs) shown |
| 5 jarFullFx collect | PASS | +150 (bonus), coinPop then giftClaim 0.25 s later, sparkles over the jar |
| 5 jarFullFx full jar wobble | FAIL | never runs: JarFull.luau looks for CleanACat_Prop_TipJar, the plot's jar is named TipJar; 0 degrees of tilt measured |

Also seen: the jar cannot be clicked from in front, the counter barrier (CanCollide on) takes the click; from the side it works.
Console: no new errors (only local-only MemoryStore and DataStore notes and asset 203785492 type mismatch).

Files: helperTubLife-washing.png, buildSite-garden-1910.png, jarFullFx-collect.png.
