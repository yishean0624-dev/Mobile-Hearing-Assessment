# Understand the source code

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf81bbad0ad8a86f2d1682?pvs=204). Source application commit: `e63a88f`.

Open the editor's file explorer and expand lib. Dart files hold the app's code.

1. Open `lib/main.dart`: it prepares Flutter, loads saved data and starts the app.
   It is the entry point, like opening a shop before customers enter.
2. Open `lib/app/app.dart`: theme, first screen and app setup live here.
   `app/router/app_router.dart` maps screen names to destinations.
3. Open `lib/features/`: code is grouped by purpose. Auth has demo sign-in and
   profile; assessment has Dashboard and the noise check; PTA has hearing-test
   logic; results has score/history/report screens.
4. Open `lib/core/`: shared storage, settings, translations and ambient service.
5. Open `test/`: automated checks use made-up examples to detect some regressions.
6. Open `pubspec.yaml`: it lists external packages. Do not change package versions
   simply because a tutorial uses a different one. pubspec.lock records resolved versions.

| Idea | Plain meaning | Existing example |
| --- | --- | --- |
| UI / presentation | What appears and accepts taps | LoginScreen |
| Application logic/state | What step happens next and what is remembered | Ear/phase fields in the PTA screen |
| Algorithm/domain | Rules or calculations | GP frequency uncertainty |
| Storage/data | Saving/loading information | DatabaseHelper and preferences |

These boundaries are only partly separated. The PTA screen still mixes display,
audio, state and threshold rules. The first refactor moved existing classes without
correcting their science. DIN and a separate calibration module do not exist yet.
Full map: [project structure](../../project-structure.md). Back to
[Developer Handbook](../04-developer-handbook.md).
