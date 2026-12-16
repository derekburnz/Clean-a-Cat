--!strict
-- washLabelsLate: a world label that turns on while the wash screen is up goes off too (issue 3438, found in PR 3404's
-- foam work). WashQuiet left a gui that was already off when the wash began to its owner, so a cat bubble (tagAlways) or
-- name tag that came on mid wash showed over the wash. With this switch such a gui is watched, and switched off when it
-- turns on, and put back when the wash ends (client/Spa/WashQuiet).
return { default = "off" }
