--!strict
-- bigPrint: (issue 3229, the last item of the wash loop polish) the photo's print big enough to see on a phone. The
-- final wash check measured washFinal's upright card at about 15 x 20 px. With the switch on a large copy of the
-- photo, the clean cat's portrait in it (its picture 17% of the screen's height: 66 px on an iPhone 14, 57 px on a
-- Galaxy A06), pops out of the camera's top as the print starts, develops, and flies into the recap card as the
-- print ends, so the card still comes about 1.06 s after the snap. Clear of the touch controls; with Reduced Motion
-- it shows still and fades. Read by Effects/PhotoFx at each tap, drawn by Effects/BigPrint. Client only. Needs
-- printTick (and photoFx); made for washFinal's timings (with quickPrint, quickerPrint, washNoWait, loopQuick).
return { default = "off" }
