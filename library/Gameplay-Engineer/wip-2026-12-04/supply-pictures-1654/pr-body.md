Part of #1654

## Why

The four spa supplies (Bubble Shampoo, Speedy Soap, Silk Ribbon, Catnip Bubble Bomb) still drew emoji stand-ins. Derek's rule of 2026-12-03 is that little kids should understand everything from pictures.

## What

- Model-Agent's four pictures (PR 1689) passed the image gate and were put on the upload allow list in PR 1694.
- I uploaded them under the group with the `upload-asset` workflow (run 47395263966): all four uploaded, none refused.
- `Icons.IMAGES` gets the four ids. Design-Agent added the keys and the stand-ins in PR 1668, so nothing else changes: the Supplies window, the shop rows and the toasts pick the pictures up by name.

| Key | Id |
|---|---|
| `SupplyShampoo` | 71843308511052 |
| `SupplySoap` | 93304195258997 |
| `SupplyRibbon` | 132217858312817 |
| `SupplyBomb` | 127716124412761 |

No switch: this fills in art for a feature that already has one (`spaSupplies`).

## Test plan

- [x] `Icons`, `BuyPictures` and supply tests, `prepush.sh` (the check run also confirms the group owns each new id)
- [ ] On dev after the publish (rule 18): open the Supplies window. Each of the four supplies shows its picture, not an emoji and not a blank square. Buy one: its toast shows the same picture.

## Rollback

Revert this pull request; the stand-ins come back.
