# Dashboard, profile, language and history

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf8152a7cdf2b9eeed8b89?pvs=204). Source application commit: `e63a88f`.

1. On demo login, tap Login. Expected: dashboard with Standard Audiometry and FS
   Test Battery cards. Email/password fields are not validated. Create Account
   opens a name form whose Register button also opens the dashboard.
2. Sign in with Google is a demo that waits one second and opens the dashboard.
   It does not connect a Google account.
3. Tap My Profile in the bottom navigation. Tap Edit Profile, enter a made-up name
   and email such as Demo User / demo@example.com, then Save. Expected: updated
   profile text saved on this device. It does not update an online account.
4. Tap Language. The choice is saved, but only English translations exist. Other
   options currently fall back to English; some labels are always English.
5. Tap Test History. With no results, expect No tests yet. After a successful saved
   test, tap its dated row to open the score, then View Clinical Report for charts.
   This checkout's missing stimuli prevent a verified real test; do not invent one
   to populate history. Automated tests use synthetic data in memory.
6. Tap Logout in Profile to return to login. Name/email/history remain stored.
   There is no account-level isolation, cloud sync or user-facing history export.

Do not use real participant identifiers while learning. Local storage details:
[data dictionary](../../data-dictionary.md). Back to [User Manual](../03-user-manual.md).
