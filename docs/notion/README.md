# Notion manual drafts and publication register

Last updated: 2026-11-05. Source version: app 1.0.0+1, modular foundation.
**All pages below are local drafts. Published pages: none.**

The account/workspace identity lookup returned an app connection error:
`This app tool requires a non-empty string link_id argument`.
The intended project workspace therefore could not be verified. No page was
created, updated, or synchronized in any workspace. These drafts implement the
requested local fallback. The technical Markdown in the parent docs directory
remains authoritative.

## Proposed page tree

1. [Project Home](01-project-home.md)
   - [Project status and glossary](project-home/status-and-glossary.md)
2. [Start Here — For Beginners](02-start-here.md)
   - [Install tools](start-here/install-tools.md)
   - [Open the project and run on Android](start-here/first-run.md)
3. [Application User Manual](03-user-manual.md)
   - [Dashboard, profile, language and history](user-manual/everyday-navigation.md)
   - [Standard and FS assessment walkthrough](user-manual/assessment-walkthrough.md)
4. [Developer Handbook](04-developer-handbook.md)
   - [Understand the source code](developer/source-code-tour.md)
   - [Make and check a change](developer/change-checklist.md)
5. [Research and Validation](05-research-and-validation.md)
   - [Current algorithms and research limits](research/current-methods.md)
   - [Planned validation and calibration](research/validation-checklist.md)
6. [Development Progress](06-development-progress.md)
   - [Milestones and verification log](progress/milestones.md)
7. [Troubleshooting and FAQ](07-troubleshooting-and-faq.md)
   - [Common problems](troubleshooting/common-problems.md)

## Publishing checklist (not executed)

1. Reconnect Notion through the app connection settings. Read the authenticated
   account and workspace identity. Confirm it is the dedicated Flutter project
   workspace; a successful connection alone does not identify the right destination.
2. Verify the authorized parent page and edit permission. If identity/destination
   cannot be established, keep these files local and ask for the exact project
   workspace/parent before writing. Do not select another personal workspace.
3. Check all drafts against the final GitHub source commit. Record
   `git rev-parse HEAD`, source version, and date in each published section.
4. Review for private records, identifiable screenshots, consent forms and secrets.
   This manual uses synthetic examples only. No screenshots were supplied or captured.
5. Create/update the seven sections and their child pages, preserving unrelated
   content. Convert local draft links to published page links and technical links
   to the corresponding GitHub document at the source commit.
6. Read back every published page. Check content, child-page navigation, technical
   references, access and version/date. Publication is successful only after that.
7. Fill the register below with actual page URLs, source commit, publish date and
   verification result. Keep failed/unsynchronized sections marked incomplete.

| Section | Current state | Published URL / source commit |
| --- | --- | --- |
| Project Home | Local draft | None |
| Start Here | Local draft | None |
| Application User Manual | Local draft | None |
| Developer Handbook | Local draft | None |
| Research and Validation | Local draft | None |
| Development Progress | Local draft | None |
| Troubleshooting and FAQ | Local draft | None |

Before publication the local technical links below work in the repository. The
publisher should replace them with commit-specific GitHub links. The requested
repository's [technical docs](https://github.com/YongJun1020/Mobile-Hearing-Assessment/tree/main/docs)
are the intended online destination after a successful push, not evidence of a
successful Notion synchronization.
