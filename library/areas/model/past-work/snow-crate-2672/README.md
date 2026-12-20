# Snow Crate pictures (issue 2672)

Nine pictures for upload under the group (Creampuff Games), after Review-QA's image gate. Lines in the upload-allow format (sha256 and path):

```
b88e3018b36403dda497318537fe55c2934d8f2c83a44e73af0482e003b0e923  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Flurry.png
07b61af1fbdaebf50ecaaf30962321b3225cda10d225a7d8f73f3275a44efdc1  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Mitten.png
f86399d4d20d419cbcd44bb34389ac71df95979f1d2736ee4afac89f3ee5ac82  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Pom.png
15838fa74edeae40f2d5a48c932bde41573b1e67b6a1ec65715fa52de9b59b67  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Tassel.png
29e1e03139ad343244c31f408435e5a61089e3f25f883052c1b9dc4131243055  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Frost.png
006d1ed0f5f1f68609607323dee5837ce7ac486a24c0684f8082b1d12ee20b0e  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Sleet.png
6d99ae3fbfb9615ee6d0a7a0955cc780f9624abb0bf5367ef3505a7ae7e2daa6  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Icicle.png
b49585dcab2559b45c67d007676409059694c67e2bee1b40b667ee1f9e4cfcfd  assets/clean-a-cat/ui/icons/portraits/CleanACat_UI_Portrait_Pet_Snowball.png
dc2d634f04ee59849ad991a1558669c26ae0e24569a41c9f02bdd9d70a6c0f93  assets/clean-a-cat/ui/icons/shop/CleanACat_UI_Shop_CrateSnow.png
```

Sheets: `gate-sheet.png` (each picture full, at 48 px and 24 px, and its black silhouette), `scale-sheet.png` (the Snow Crate, the roster cat Muffin at scale 1 and the eight pets at PetScale 0.7; `tools/snow_sheet.py`).

Gate notes for Review-QA: Mitten's cap has no thumb (a mitten shape would fail); Pom's coat is pale cream, not beige; Sleet's bobble hat has a small bobble on top, as Jingle's portrait has; Snowball's carrot nose is short and sits on the face.
