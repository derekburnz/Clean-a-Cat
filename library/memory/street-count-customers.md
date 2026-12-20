---
name: street-count-customers
description: Street count now builds device-built customers (issue 3653, PR 3654)
---
# Street count and device-built customers (issue 3653, PR 3654, 2026-12-20)

- Since localCustomers (issue 1579) the server keeps only records in each plot's CustomerLine folder; the six-customer line read "0 at the doors" and its total was the empty street (from about 2026-12-08).
- Fix: StreetCount.luau requires the device's own Spa/LineFigure from StarterPlayerScripts and builds the records into a Customers folder of its own (attribute StreetCountBuilt), for the stress fill and again after the median redraw. New line: "door customers drawn on each device: N of M records built".
- Expect STREET_PARTS to jump by about 211 parts per door customer; it may cross 8,000. That is the real number, not a regression.
- Trap: a server-made Customers folder (switch off) is left alone; only StreetCountBuilt folders are replaced.
