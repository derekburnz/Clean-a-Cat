--!strict
-- takeWordsClear: the words by the big first arrow ("Take the Epic cat", "Take the cat") keep off the coin picture and
-- the idle hint's card, and stand on two lines where one has no clear room (issue 5019). It does nothing with
-- firstTakeBig and secondTake off. Client only: Controllers/FirstTakeController, UI/ArrowRoom (pictures),
-- Shared/FirstTakeRules (wordsAt).
return { default = "off" }
