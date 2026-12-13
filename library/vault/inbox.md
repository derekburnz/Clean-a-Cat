---
name: inbox
description: What the nightly vault run found that needs a person's judgment. Review-QA empties it into pages.
tags: [vault, inbox]
---
# Vault inbox

The nightly vault run (`.github/workflows/vault-nightly.yml`, issue 2918) writes below the marker: Review-QA verdicts no page matches, Derek's quoted calls from new issues that are not in the vault yet, and dated memory lines not in it yet. Everything certain (a verdict that matches a page) it adds to that page's Seen line itself.

**Who empties it:** Review-QA, in its next status PR. For each line: a lasting call gets one dated line on its [preferences](README.md#preferences) page; a verdict reason seen twice gets a page and a [checks](checks.md) line; a one-off is dropped. Then delete the lines below the marker (keep the marker). The run rewrites this part every night, so a line still here the next night is still waiting.

Back to [vault home](README.md)

<!-- nightly -->
