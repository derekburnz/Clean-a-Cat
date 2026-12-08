# Issue 2000: take and put back on the counter (Studio, main 5b0e7c3, 2026-12-07)

Local `rojo build` place of main 5b0e7c3. Nothing saved or published. Live not touched. Nothing bought.

Switches: the dev set (451 on), set on the server by a local plugin. catBack, counterLine, counterCrate, customerCarry, counterSteps, benchSix and buildLines are on.

Save: past the tutorial (playSeconds 700, stars 40, suds done), stations SecondTub and Counter1. That gives 4 counter places, refill 5 s (BuildRules.refillSeconds) and 1 built tub besides the first. Only one tub model is drawn in the spa on this seeded save.

Place 1 is the front (left). Each row is name, cat, heart bar.

## Results

| Step | What happened |
|---|---|
| 1. Counter full | 4 of 4: Sunny Pepper 1.00, Vivi WhiteTiger 0.92, Bea Inky 1.00, Theo Pepper 1.00 |
| 2. Take place 2, wait 10 s | Vivi's cat in arms. Vivi walks off the counter to a wait spot by the gift stand. Counter 3: Sunny, Bea, Theo shift left. **No new customer or cat for 15 s.** Front bar (Sunny) starts to drop (1.00 to 0.84). |
| 3. Put back with Q | Same cat, same place: Vivi WhiteTiger at place 2. Its bar kept running in the arms (0.92 to 0.88), no refill. Front bar back to 1.00. No other cat changed. **But Vivi is moved out to the street and walks in through the door again, and her crate is set down again** (CounterSetAt new), like a new customer. After 10 s: 4 customers, same 4 cats. |
| 4. 5 fast take and put backs (places 3, 4, 2, 3, 4) | Before: 4 cats (Pepper, WhiteTiger, Inky, Pepper). After: the same 4 in the same places, no new cat. Each put back sends the owner to the street (seen at x -10, z -34) to walk in again. Takes 4 and 5 were refused while that cat's crate was still being set down. No heart bar jumped to full. |
| 5. Front cat (place 1) | Sunny leaves the line at once and the line shifts left (3 customers, nobody new in 10 s). Put back: Sunny pops in at the street (z -39.5) and walks to place 1, the others shift right. Same 4 cats after 10 s. |
| Tub timing | Cat put in the tub: the next customer (Kit, Copper) appears at the street **5.3 s** later and reaches the counter about 8 s after that. This matches refill 5 s (6 less 1 per built tub). Tubs on the save: the first tub plus SecondTub; one drawn. While a cat is in the tub no other cat can be taken. |

## Answer

- Take then put back does not roll a new cat or call a new customer. The same cats come back to the same places.
- What looks like a new customer: after every put back the owner is moved out to the street and walks back in with a crate. Five fast cycles look like five new arrivals.
- The real fast turnover is the tub: a free place is refilled about 5 s after a cat goes into the tub. That is the refill timer, not an arrival clock.

## Captures

- `01-counter-full.jpg` counter full, 4 places
- `02-took-place-2-owner-waits.jpg` place 2 taken; owner waits by the gift stand; 3 on the counter
- `03-put-back-same-cat.jpg` put back: same cat back at place 2

Studio's capture tool does not draw prompts or BillboardGuis.

## Side note

Some heart bars stay at 1.00 for over 2 minutes (Bea, Theo, Kit). Others drop fast: Mo went from 0.16 to 0.08 in about 6 s. Not looked into.
