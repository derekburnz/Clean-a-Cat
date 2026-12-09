"""Contact sheet for the feedback stand port (issue 2346): the town's first mailbox, Catch a Cat Cafe's feedback
stand and our new stand, each drawn from its Part model file by one camera, a customer beside each for scale.

    python library/areas/model/tools/feedback_sheet.py OLD.model.json THEIRS.model.json OUT.png [--random]

OLD is the mailbox's file before the port (git show <old commit>:assets/clean-a-cat/rbx/CleanACat_Prop_FeedbackMailbox.model.json),
THEIRS is Cat-Cafe's assets/cat-cafe/rbx/CatCafe_Town_FeedbackStand.model.json. The new stand is read from
assets/clean-a-cat/rbx. The sheet is codes_sheet.py's: from the front, from behind, then three more looks at the new
stand (its side, the keeper close up, from above with the pad). --random gives every part of the new stand its own
colour in the third row, which shows a loose or doubled piece. Needs bpy, numpy and pillow.
"""

import sys

import codes_sheet

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    codes_sheet.FIGURE_AT = (5.4, 0, -3.0)
    codes_sheet.main(*args[:3], rand="--random" in sys.argv, new="CleanACat_Prop_FeedbackMailbox",
                     labels={"old": "Ours before", "theirs": "Catch a Cat Cafe: feedback stand"},
                     look=(0.5, 3.6, -1.0),
                     more=(("its side", 90, True, (-8, 6.5, -19.5), (0.5, 3.6, 0.0), 40),
                           ("the keeper", 0, False, (-0.5, 4.0, -7.5), (0.9, 3.2, 0.5), 40),
                           ("from above", 0, True, (-4, 17, -13), (0.2, 1.5, -2.0), 40)))
