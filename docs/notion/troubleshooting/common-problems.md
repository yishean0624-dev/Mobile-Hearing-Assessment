# Common problems

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf81da86e2efed8dabab89?pvs=204). Source application commit: `e63a88f`.

**The terminal cannot find Flutter.** Check SDK installation and PATH, then reopen
the terminal. `flutter --version` should print versions.

**My phone does not appear.** Unlock it, check USB debugging and authorization,
and try a data cable. Run `flutter devices` again. A browser row is not a phone.

**There is no tone.** Audio files are missing in this checkout. Do not increase
volume or download arbitrary replacements. Ask the project maintainer to recover
the approved stimuli and complete calibration work.

**The microphone check errors or passes suspiciously.** Permission setup is
incomplete, and progress does not require a valid reading. This is a known source
issue. Passing the screen does not prove a suitably quiet room.

**Why does Google sign-in work without signing in?** It is a demo stub. No Google
account is connected and no credentials are checked.

**Why are results still here after logout?** Logout only returns to login.
Profile/history stay on this device; there is no account isolation or cloud sync.

**Where is DIN?** It is planned. FS Test Battery is a different existing assessment.

**Does clinical report mean a diagnosis?** No clinical validation was demonstrated.
Read the research limitations before interpreting any labels.

**Why does analysis report issues if tests pass?** Analysis checks source patterns;
tests execute selected examples. The audit has 24 inherited findings. See the
[validation record](../../validation.md), which also lists unexecuted checks.

**Where are the Notion pages?** The manual is published in Wong Yong Jun’s Notion, the workspace selected for this project. See the [publication register](../README.md) for the live home and section links.

Back to [FAQ](../07-troubleshooting-and-faq.md).
