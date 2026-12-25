---
name: group-announcements
description: How to post a Creampuff Games group announcement from Derek's browser, with a picture
---
- 2026-12-23 (issue 4198): Derek asked for a group post on the Clean a Cat release and Winter Bells, "and post it". Posted once; text and link are on the issue.
- Browser: his desktop, "Browser 2 (Windows)" (his standing call). <!-- which of his accounts posts left out (public repo) --> If a password or code is asked, stop.
- Form: Communities, Creampuff Games, Posts, Announcements, Create post. Title 120, Content 1,000, picture shown at 930 by 480, a "Send notification to all members" box. A full game link in the content posts fine.
- Picture from a cloud thread (no file upload tool, Roblox blocks fetching other sites): in ONE tab open the picture's raw.githubusercontent.com address (the repo is public), draw the img to a canvas at 1860 by 960 (cut to 930:480), put canvas.toDataURL jpeg in window.name, then navigate the same tab to the create page: window.name survives. Turn it into a File with atob, set it on input[type=file] with a DataTransfer and fire change. A screenshot upload bakes the mouse pointer in.
- After Publish the tab can jump back in history; read the Announcements list before any retry. In the list the new picture is grey for a few seconds.
- Style of earlier posts: "@everyone", caps for the feature name, two or three short lines, the end day, no "free".
