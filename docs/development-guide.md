# Development and documentation maintenance

Updated 2026-11-05; app 1.0.0+1. Begin with [audit](project-audit.md),
[architecture](architecture.md), and [restructuring plan](restructuring-plan.md).

## Make one reviewable change

1. Inspect `git status`, branch, origin URL and recent history. Preserve existing
   changes. Do not reset, overwrite remote content, delete branches, or force-push.
2. Identify affected presentation, application, domain, and infrastructure code.
   Use the existing feature files. Avoid empty layers or dependencies without a need.
3. For extraction, preserve behavior first and add characterization where useful.
   Keep scientific corrections separate from structural changes. Document actual
   behavior before proposing a new method.
4. For algorithm changes, specify protocol version, rationale, old/new transitions,
   deterministic examples, units, test cases and approval/validation status. Do not
   silently alter threshold confirmation, masks, offsets, DIN/SRT or stimuli.
5. Run applicable checks from the project root:

   ```powershell
   dart format lib test
   flutter analyze
   flutter test
   flutter build apk --debug
   ```

   Analysis has an inherited nonzero baseline; compare categories/counts. Run
   Android UI/device checks where possible. Report skipped checks and known failures.
6. Review `git diff` and staged changes. Exclude secrets, identifiers, databases,
   signing keys, local SDK configuration, and private research records. Ignore
   rules help but do not prove an arbitrary document is safe to publish.
7. Commit verified work with a specific message. Reinspect remote refs, fetch and
   reconcile if needed, then push normally to the appropriate branch. An empty
   target repository can accept its first main branch; a nonempty target requires
   history review. Report commit/branch/push result without guessing.

## Which documentation changes with code?

| Code change | Authoritative documents | Beginner material |
| --- | --- | --- |
| File moves / ownership | architecture, project-structure, restructuring-plan | Developer Handbook |
| Setup / dependencies / platform | installation, validation, troubleshooting | Start Here, FAQ |
| PTA / masks / FS | pta-algorithm, validation, audio-calibration | Research, User Manual if visible |
| DIN / combined workflow | din-algorithm, architecture, data-dictionary, validation | User Manual, Research |
| Data or migrations | data-dictionary, architecture, validation | Developer Handbook |
| UI/navigation | README, validation, troubleshooting as needed | Application User Manual |

For each change: identify affected rows, update Markdown in the same change,
update [changelog](../CHANGELOG.md) when appropriate, and record software version,
date, evidence and limits. Distinguish planned work from completed behavior.
Keep README concise and link detailed specifications instead of duplicating them.

## Notion synchronization

GitHub technical Markdown remains authoritative. Beginner drafts are in
[docs/notion](notion/README.md). Before publishing, verify the actual Notion account,
workspace and destination; never substitute a different personal workspace.
Update corresponding authorized pages only after the source changes are settled.
Read back page content/links, record source commit, publication date and URLs in
the publishing register, and report any failed or unavailable synchronization.
Local drafts are not synchronized pages. Do not publish identifiable research data.

## Existing boundaries to respect

Do not introduce real authentication/backend, a new DIN protocol, database migration,
calibration profiles or synthetic audio under the guise of refactoring. Profile
name/email and result maps have existing device-local semantics. Current scientific
claims are unverified; retain the documented distinction when adding UI or docs.

## Completion report template

Report changes/files, documentation, tests passed/failed/unavailable, Android
verification limits, remaining issues, repository branch/commit/push, and exact
Notion publication/draft status. Do not mark the later plan stages complete merely
because the first extraction builds.
