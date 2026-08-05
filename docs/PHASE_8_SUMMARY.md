# Phase 8 — Documentation & CI

## Phase Goal

The app was feature-complete after Phase 7; Phase 8 turns the repository into a
polished, open-source, learning-friendly project. The goal is complete
documentation (architecture, data model, notifications, background, testing,
learning & interview notes), real screenshots, the standard open-source repo
files, and a working GitHub Actions CI pipeline — with no changes to app code.

## What Was Implemented

- **Top-level docs** — finalized `README.md` (overview, features, tech stack, architecture + data-flow, folder structure, how to run, fake API / persistence, testing, docs index, screenshots, roadmap, license, and the SwiftData→Core Data note), plus `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, and `CHANGELOG.md`.
- **Guides in `docs/`** — `ARCHITECTURE.md`, `DATA_MODEL.md`, `NOTIFICATIONS.md`, `BACKGROUND_TASKS.md`, `TESTING.md`, `LEARNING_NOTES.md`, `INTERVIEW_NOTES.md`, `ROADMAP.md`, `SCREENSHOTS.md`, and this summary.
- **Real screenshots** — 11 PNGs captured from the running app on an iPhone 17 simulator into `docs/screenshots/`, surfaced in the README and `SCREENSHOTS.md`.
- **GitHub templates** — `.github/ISSUE_TEMPLATE/bug_report.md`, `feature_request.md`, and `PULL_REQUEST_TEMPLATE.md`.
- **CI** — `.github/workflows/ios-ci.yml`: on `macos-15`, selects Xcode 16, runs `xcodebuild build-for-testing` then `test-without-building` on a simulator destination, plus a non-blocking SwiftLint job gated on `.swiftlint.yml`.
- **Lint config** — `.swiftlint.yml` (lenient, advisory).

## iOS / Swift Concepts Demonstrated

This phase is documentation and tooling rather than new Swift, but it exercises:

- **GitHub Actions for iOS** — `build-for-testing` + `test-without-building` split (build once, test without rebuilding), `CODE_SIGNING_ALLOWED=NO` for CI, `set -o pipefail`, and a `continue-on-error` lint job.
- **Capturing simulator screenshots** headlessly with `xcrun simctl io … screenshot`.
- **SwiftLint configuration** tuned to the codebase (e.g. allowing the short `id` identifier).

## Important Files Added

| File | Purpose |
|---|---|
| `README.md` (finalized) | Front door: overview → run → architecture → docs → screenshots. |
| `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CHANGELOG.md` | Standard open-source files. |
| `docs/ARCHITECTURE.md`, `DATA_MODEL.md`, `NOTIFICATIONS.md`, `BACKGROUND_TASKS.md`, `TESTING.md` | Technical guides. |
| `docs/LEARNING_NOTES.md`, `INTERVIEW_NOTES.md`, `ROADMAP.md`, `SCREENSHOTS.md` | Learning & orientation. |
| `docs/screenshots/*.png` | 11 real screenshots. |
| `.github/workflows/ios-ci.yml` | Build + test CI (+ non-blocking lint). |
| `.github/ISSUE_TEMPLATE/*`, `PULL_REQUEST_TEMPLATE.md` | Contribution templates. |
| `.swiftlint.yml` | Lint configuration. |

## Folder Structure Changes

Added `.github/` (workflows + templates) and `docs/screenshots/`; filled out the
`docs/` guide set. No source folders changed.

## Interview Notes

- **Q: How is the iOS CI structured and why split build/test?**
  `build-for-testing` compiles the app and test bundle once; `test-without-building` then runs them, avoiding a redundant rebuild. Both run in one job so the built products persist between steps; code signing is disabled for the simulator.
- **Q: Why is SwiftLint non-blocking?**
  It's advisory for a learning repo — it surfaces style issues without failing the build. It only runs when `.swiftlint.yml` is present.
- **Q: How were the screenshots produced?**
  Driven on a booted simulator and captured to files with `xcrun simctl io "<device>" screenshot <path>` — real app output, not mockups.

## Learning Checklist

- ✅ Write a complete, navigable README with a data-flow diagram and the SwiftData→Core Data note
- ✅ Author architecture / data-model / notifications / background / testing guides
- ✅ Capture and embed real screenshots
- ✅ Add issue/PR templates and a code of conduct
- ✅ Stand up GitHub Actions iOS CI (build + test) and SwiftLint
- ✅ Consolidate learning & interview notes

## Future Improvements

- Add a CI status badge once the repo has a remote.
- Add code-coverage reporting and UI tests to CI.
- Automate screenshot capture (e.g. a fastlane snapshot lane) so they stay current.
