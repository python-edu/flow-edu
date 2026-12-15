# Native GitHub Actions evaluation builds

Optional separate workflow, no editor changes. Extract `github-actions.tar.gz` at the root of the local source repository after committing the editor patch through 0.0.18. Review, stage and commit `.github/workflows/build.yml`, `scripts/ci_build.py`, `README.md`, `THIRD-PARTY-NOTICES.md`, and this guide. The owner accepts a public repository; audit source provenance, licenses and local history before uploading. Do not send anything until the owner explicitly requests the push. For the initial private evaluation, set `science` as the default remote branch, then run **Actions → Flow Edu builds → Run workflow** on that branch. No automatic release or tag push. GitHub-hosted runners install the pinned Zig version and fetch pinned dependencies; a local compiler, Windows SDK or Xcode is not needed. Standard GitHub-hosted runners for public repositories are free; private and larger runners are subject to billing and plan settings.

The initial evaluation targeted Linux x86-64 (tar.gz). The current evaluation matrix also includes Windows x86-64 (zip); macOS remains a target platform. Each job checks its executable version and CLI; Linux also runs the current automated unit and PTY suite. By default the workflow builds, checks and packages without uploading binary artifacts to the public repository. Once the redistribution review is complete, enable the boolean `upload_packages` input when dispatching the workflow (CLI: `gh workflow run build.yml --ref science -f upload_packages=true`). Download job artifacts and test native interactive use before publishing a release. Retention: seven days when uploaded. No code signing or notarization configured. The workflow has been reviewed and the Linux packaging path locally exercised, but the hosted workflow and Windows/macOS builds have not run. Pinned lazy OS dependencies (including xcode-frameworks on macOS) need to be fetched by the runners. Failures must be resolved from actual job logs, not by changing dependency hashes blindly. License collection is not a completed redistribution audit.

0.0.19 adds shared-profile PTY tests and a controlled PTY test runner. The remote native workflow remains unexecuted.

## 0.0.20

The Linux verification helper includes the four new unit modules and `science_020_picker_pty.py`. No workflow run on GitHub has been executed in this checkpoint. Public redistribution remains blocked on licensing/provenance and native platform evaluation.

## 0.0.21

Workflow and artifact names are Flow Edu. Retain the `science` branch unless the owner explicitly requests a branch rename. Linux packaging strips the binary before compression. The remote workflow has not yet been executed.

Initial Flow Edu evaluation: Linux only; use a private repository pending provenance and redistribution review.

## CI iteration

The workflow separates compilation, cache saving, packaging, optional evaluation upload and tests. The Linux runner uses four build jobs and restores Zig caches from compatible earlier commits. The full regression suite remains the default. For changes to file or content pickers, select `test_scope=picker` to run the unit tests and the two picker-related PTY suites. This is not a full release verification.

```bash
gh workflow run build.yml -f test_scope=picker
gh workflow run build.yml -f test_scope=full
```

Evaluation uploads remain opt-in (`upload_packages=true` after redistribution review). They occur before regression testing, so a failed test does not discard an uploaded evaluation package. The project targets Linux, Windows and macOS; the current evaluation runs Linux and Windows jobs.

## Focused editor testing (0.0.22)

Use `gh workflow run build.yml -f test_scope=editor -f upload_packages=true` for navigation and indentation changes. The focused run verifies the HX2 keymap, Python/TOML indentation units and the new PTY suite. Full regression runs include these checks and the existing full suite. The compiler/cache configuration is unchanged. Linux and Windows CI are enabled for the current evaluation; Linux, Windows and macOS remain target platforms.

## Linux and Windows evaluation

The current matrix includes Linux x86-64 and Windows x86-64. macOS remains a target platform. Run `gh workflow run build.yml -f test_scope=editor -f upload_packages=true` to build both. Linux runs focused PTY tests; Windows runs native CLI smoke checks and requires interactive acceptance separately. Artifacts are ZIP-wrapped by GitHub for CLI download compatibility.

## 0.0.23 native evaluation

The matrix includes Linux x86-64, Windows x86-64 and macOS ARM64 and Intel. Run `gh workflow run build.yml -f test_scope=editor -f upload_packages=true` for a focused evaluation of editing changes. Linux runs interactive PTY tests; Windows and macOS run native CLI checks. Native interactive acceptance is separate. Unique per-platform artifact names allow CLI downloads.
