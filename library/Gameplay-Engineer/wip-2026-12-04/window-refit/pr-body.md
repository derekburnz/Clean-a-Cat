Part of #1598 (phone overlaps)

## Why

Sync-Agent's Studio run on dev `3bdf1688` (posted on #1599): a panel that is already open does not re-centre when the screen size changes. The crate card sat mostly above the top of the screen until it was opened again. It only shows when a phone turns or a desktop window is resized (or goes full screen) with a window open.

## What I found

`Window.fit` takes the screen's scale once, when a window opens. Nothing looked again when the screen changed, so a card fitted for a big screen kept that scale on a small one and hung off it.

## What

Switch `windowRefit` (off by default; goes on in dev by itself). Client only.

- `Window.new`: when the window's layer changes size while it shows, the window takes the new screen's scale and `keepOnScreen` places it again (the same placing an opening window gets). The card's inner sizes stay as they were built for the old screen until it is opened again; the scale and the place are what kept it off the screen.
- No loop: the layer is not under the window's own scale, so placing the card does not change the layer.

## Test plan

- [x] strict types, `prepush.sh` (all three UI gate modes unchanged)
- [ ] In Studio's device emulator: open the crate window, change the device (for example iPad to iPhone 7), and the card is whole on the new screen without reopening. Not checked on a device; the UI gate has no scene that changes the screen under an open window.

## Rollback

Turn `windowRefit` off on dev.


