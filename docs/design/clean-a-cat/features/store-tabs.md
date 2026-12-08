# Store with picture tabs, Featured first and codes inside

Issue 1769. Spec: Design-Agent. Build: Gameplay-Engineer (window in `UI/ShopWindow`). Stall model: Model-Agent. Switches, each off by default (rule 16): `storeTabs` (the window), `codes` (the Codes tab and its server half), `codeStall` (the stall on the street, needs `codes`).

Derek's words (2026-12-04):
> the actual store from the catch a cat cafe design is quite good ... made it to claim codes you go through store and it starts on the top featured so people see it

> used a little code station to help entice people to go over to it and then have it open store

The layout comes from Derek's own Catch a Cat Cafe. Names, art and items are ours.

## The window
A column of round picture tabs on the left, the cards on the right. On a phone (667 x 375) the tabs are 44 px circles with no words; on a desktop a short word sits under each picture.

| Tab | Picture | Holds |
|---|---|---|
| Featured | star | Opens here every time. The Starter Pack as one wide card while its clock runs, then the launch sale items, then the two best selling passes |
| Passes | ticket | Golden Sponge, 2nd pet slot, Second Builder, third helper, VIP and every other game pass |
| Boosts | lightning | What is bought with Robux and lasts or skips: 2x coins and the other timed boosts, the Finish now products. Coin supplies stay in their own supply shop; the Starter Pack is on Featured only |
| Crates | crate | One card a crate type inside the store, the same buy flow as today, with its round "i" that opens the full chance list |
| CatPass | paw | One card that opens the existing CatPass window, so the paid track has one place to buy. Shown only with `catPass` on |
| Codes | gift tag | The code box. Shown only with `codes` on |

No Deal tab. A daily deal with a refresh clock is a hurry on a child (rule 10), and with split tests off there is no way to check it is fair. It can come back as its own issue after launch.

## Cards
- One picture, one name, one price button. The round "i" opens what it does (`shopInfo`). No sentence on the card.
- Sale: the launch sale's struck regular price sits over the sale price, only while `launchSale` is on (Derek's call, 2026-12-02).
- Owned: the price button becomes a green tick and the word "Yours", the card dims a little and moves to the end of its tab.
- Anything random shows its chances before the buy button can be pressed, and uses the PolicyService gate as today (rule 9).
- No red dots on tabs, no timers except the Starter Pack's real one, no pop up when the window closes.

## Codes
- The Codes tab: a text box, a Redeem button, and under it the codes this player has used, each with its reward picture.
- A code is typed text, so it is filtered nowhere and shown to nobody else; it is compared on the server only.
- Server (`CodeService`): the code list lives in a DataStore set by a workflow (`tools/opencloud/codes.sh add|remove|list`), never in the public repo. A code has a reward (coins, supplies, a free crate or a Finish now credit; never Robux items), an end date and a use limit of one per player. The used list is in the save as `codesUsed`, a new field (claim work on `SaveSchema.luau` first).
- Rate limit: one try each 2 seconds and 10 a minute a player. A wrong code and a used code get the same short shake and the line "Not a code", so codes cannot be guessed by the answers.
- Results: right code, the reward flies to the wallet with the usual toast; nothing opens by itself.

## The stall
- `CleanACat_Prop_CodeStall` on the street near the spawn: a small striped booth with a gift tag sign and a cat behind the counter, under 500 triangles (street budget, issue 1490).
- A soft ring on the pavement. Stepping in shows a hand prompt; a tap opens the store on the Codes tab. Stepping in alone opens nothing (project rule: no menu opens by itself).

## Phone and desktop
- Phone: tabs column 60 px wide, two cards a row, the list scrolls, the close button stays in the corner.
- Desktop: three cards a row. Gate scenes for every tab at smallphone, phone and desktop, with one owned card and one sale card.

## Economy and retention answers
- Faucet: codes only. Each is small and one time, and Growth decides when to give one out.
- Sink: none new. The same items at the same prices.
- Pressure: none added. One real clock (the Starter Pack), no daily deal.

## Tests
- The window opens on Featured every time.
- An owned pass shows "Yours" and cannot be bought twice.
- A random item's buy button is dead until its chances are on screen.
- A code pays once a player, never after its end date, and the tries are rate limited.

Template: yes for the tab layout and `CodeService`; no for the items.
