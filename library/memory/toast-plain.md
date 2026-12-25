---
name: toast-plain
description: Empty pink block on notice bubbles with no picture (issue 3936, toastPlain, PR 3957)
---
- Derek 2026-12-22: "fix the popups having this weird plain pink side on the left" (picture: "Thanks! We read every one.").
- Cause: UI/ToastCard always drew the coloured tab, also when ToastRules.pictureOf found no picture. The lilac news colour turns pink under warmTheme.
- Fix (switch toastPlain, client): no picture means no tab, words centred. Notices with a picture keep the tab.
- To give a notice a picture instead, add its words to ToastRules.pictureOf.
- Gate scenes ToastPlain, ToastPlainLong, ToastPlainThenPicture. Pictures: shared folder work/3936-toast-plain/.
