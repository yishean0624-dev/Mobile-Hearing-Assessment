# Visual Project Guide

Last updated: 2026-11-05. App 1.0.0+1. Source application commit: `e63a88f`.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf8153a5e6e009ae468f50?pvs=204). Source application commit: `e63a88f`.
Notion status: published and read back.

[Open the published visual guide](https://app.notion.com/p/40ff7c8ed9cf8153a5e6e009ae468f50)
or the [project portal](https://app.notion.com/p/40ff7c8ed9cf81b9a6fff8afd2a2a77c).
The [editable guide](assets/project-guide.html) contains three views:

| View | What it shows |
| --- | --- |
| Manual map | The seven manual sections with links to the live Notion pages |
| Assessment flow | Source-code Standard PTA and two-phase FS paths, with DIN marked planned |
| Code map | Presentation, application state, domain and infrastructure responsibilities |

## Text alternative

The manual contains Project Home, Start Here, Application User Manual, Developer
Handbook, Research and Validation, Development Progress, and Troubleshooting/FAQ.
Use [the publication register](README.md) to open a section or child page.

The existing source workflow is demo login → Dashboard → noise screen → practice.
Standard PTA then measures left/right and saves a score/audiogram. FS measures
left/right with narrowband noise, repeats with notched noise, and saves a phase-
comparison report. Missing stimuli and microphone/lifecycle issues prevent a
verified full assessment. DIN, SRT and combined PTA/DIN results are planned.

Presentation means what users see; application state coordinates a session;
domain code contains rules/calculations; infrastructure accesses storage/devices.
The current PTA State still mixes these responsibilities. GP/Matrix are extracted
domain code. Storage and ambient monitoring are shared core infrastructure; the
PTA screen still owns stimulus playback. See [architecture](../architecture.md).

The guide is a conceptual explanation, not a captured app screen or proof of
calibrated/clinically validated output. It uses no participant data.
