# Data safety form (Play Console → App content → Data safety)

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (HTTPS) |
| Do you provide a way for users to request that their data is deleted? | **Yes**: in the app (Settings → delete account) and by email (privacy policy) |

**Data types collected** (none are *shared* with third parties; Firebase is a service provider):

| Data type | Collected | Optional? | Purpose | Notes |
|---|---|---|---|---|
| Personal info → **Email address** | Yes | Optional | Account management | Only when the player signs in with email or Google to move devices |
| Personal info → **User IDs** | Yes | Required for online backup | Account management, App functionality | Firebase's anonymous account id; friend code |
| Personal info → **Name** | Yes | Optional | App functionality | The in-game name the player picks for friends and leagues (not a real name) |
| App activity → **Other user-generated content** | Yes | Required for online backup | App functionality | The game's save (progress) |
| App activity → **Other actions** | Yes | Optional | App functionality | Weekly earnings and level on the leaderboard card |

Not collected: location, financial info, health, messages, photos/videos, audio, files, calendar, contacts, web history, device or other IDs (no advertising ID), app performance (crash logs stay on the phone).

**Ads:** No. **In-app purchases:** No (for now). **Target audience:** 13–15, 16–17, 18+ (not designed for children: no Families policy).
