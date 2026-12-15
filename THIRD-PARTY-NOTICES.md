# Third-party notices and publication checklist

- Flow Control: https://github.com/neurocyte/flow, baseline `13fa7affadecadcf60d75a0676509c21196ee155`, MIT. Preserve the root LICENSE and original Git history.
- Hunspell 1.7.2: bundled source and original notices are in `src/vendor/hunspell/`; Flow Science uses the MPL 1.1 option (see FLOW-SCIENCE.md and COPYING.MPL). Include the covered source in binary distributions and retain all source notices.
- en_US: Debian hunspell-en-us / SCOWL, notices in `src/tui/spell_assets/LICENSE-en_US.txt`.
- pl_PL: SJP.PL, 2026-12-04, Apache-2.0 option; original multilingual notice, license, and UTF-8 conversion described in `src/tui/spell_assets/`.
- Terminal component: `src/terminal/LICENSE`.
- Pinned external code and generated assets: see `build.zig.zon` and transitive package manifests. Build packaging collects available LICENSE, COPYING, NOTICE and COPYRIGHT files from resolved dependencies. The generated flow-themes package has no standalone license file in the supplied archive; upstream theme compiler is MIT, but its source-theme attribution requires separate review. Native lazy Windows/macOS dependencies have not yet been collected or checked here. No GUI fonts are intentionally shipped with the terminal package.

The available local source snapshot was inspected for bundled notices and large/credential-like filenames. This is not a complete license or secret audit of the user's original Git history. Before first public push, review that history, and before public binary redistribution verify all generated theme and platform dependency notices. Do not equate an Actions build or successful test with release authorization.
