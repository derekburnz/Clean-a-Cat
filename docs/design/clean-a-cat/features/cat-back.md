# Put a cat back

Issue 1930. Spec: Design-Agent. Build: Gameplay-Engineer. Switch `catBack`, off by default (rule 16).

Derek's words (2026-12-06):
> there should be some sort of way to drop cat instead of finishing it incase someone grabbed the wrong one but don't have it be able to abuse this by rotating customers fast for better cats, maybe make the time it takes for customers appear be the limiting factor

## The rule
1. A cat can go back while it is in the player's arms, or in a tub with no wash step started.
2. It goes back to its own place on the counter. That place is kept for it the whole time it is away, so no other cat can take it.
3. Nothing about the cat changes: same cat, same owner, same rarity, same pay. Its owner's patience bar never stopped while it was away, so putting it back gains no time.
4. A cat that has had any wash step started cannot go back. It must be finished.

## How the player does it
- While a cat is carried, its empty counter place shows a soft paw mark with a down arrow. Walking up and tapping it sets the cat down.
- For a cat in a tub with nothing started, the tub's prompt shows a second small button with the same down arrow picture. One tap carries it; then the counter place takes it.
- No words needed. No confirm window.

## Why it cannot be abused
- A put back never empties a place, so it never calls a new customer.
- New customers come only on the arrival clock. A place that empties (cat finished or owner left) is filled by the next arrival on that clock, never at once. Gameplay-Engineer checks how `counterLine` fills a place today; if it fills at once, the build moves it onto the clock, and a test says so.
- The cat a customer brings is rolled once, when the customer arrives. Taking and putting back never rolls again.
- Proposed floor: never less than 8 seconds between two arrivals, whatever the upgrades (Gameplay-Engineer may tune it).

## Server
- New remote `RequestCatBack` (no arguments: the server knows which cat the player holds). Checks: switch on, save loaded, player holds a cat or stands by a tub whose cat has no step started, player within reach of the counter place. Rate limit 1 each 2 seconds.
- Helpers never put cats back.

## Tests
- Put back keeps the cat's id, rarity, pay and patience end time.
- Put back does not change the next arrival time.
- A cat with a step started is refused.
- 20 put backs in a row give no new customer and no coins.

Template: no.
