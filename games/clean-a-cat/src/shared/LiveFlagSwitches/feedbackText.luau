--!strict
-- feedbackText (issue 5033, Derek 2026-12-28: "make the feedback thing more centred around sending text and we save and
-- capture that"): the Send feedback card is about typing. A large text box comes first, the four choices are one small
-- optional row under it, Send needs typed words, and a half typed text stays when the card closes. The server keeps
-- nothing for a send without words and takes up to 300 characters. Read by client/UI/FeedbackCard, FeedbackController
-- and server/Services/FeedbackService (FeedbackRules). Needs feedback. Off: a choice alone can be sent, as before.
return { default = "off" }
