# Make and check a change

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf81b686d4c0218a87f88b?pvs=204). Source application commit: `e63a88f`.

1. In the project terminal run `git status`. Read which files already changed;
   do not delete somebody else's work. Run `git branch --show-current` to see the branch.
2. Choose one small task and find its file using the source tour. Save the file
   after editing. Separate file moves from changes to hearing-test rules.
3. Run `dart format lib test` for consistent Dart formatting.
4. Run `flutter analyze`. It checks code without running the phone app. There are
   24 inherited findings in this audit; compare with the technical validation record.
5. Run `flutter test`. Expected final suite: all tests pass. Tests do not prove
   sound levels or clinical accuracy. Run Android checks for meaningful UI changes
   when a phone is available.
6. Update the relevant technical docs and changelog. For example, changing a
   saved field also changes the data dictionary. Changing a scientific rule requires
   separate rationale, versioning, meaningful unit tests and research review.
7. Review `git diff` and `git diff --cached`. Do not include real names, participant
   files, database files or keys. A commit records changes locally; a push sends
   commits to GitHub. Never force-push or discard work to bypass conflicts.
8. After authorized Notion publication, update the corresponding manual pages,
   verify them and record source commit/date. If publishing fails, leave a clear
   unsynchronized status rather than claiming success.

Detailed commands and responsibilities: [development guide](../../development-guide.md).
Back to [Developer Handbook](../04-developer-handbook.md).
