--!strict
-- loadingScreen (issue 2719): a quick full-screen loading screen on every join after the first (never the first join's
-- tutorial): a soft pink snowy hill with Suds, the game's name, a percent and a Skip button that just hides it. It
-- fades by itself in about a second, at most MAX_SECONDS. The background fills the whole screen (no bars on a phone);
-- the words and Skip stay inside the safe area (UI/LoadingScreen, shared/LoadingScreenRules). Client only.
return { default = "off" }
