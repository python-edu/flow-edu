# Flow Edu — build and offline restoration

Target checkpoint: 0.0.17 (restore 0.0.11 handoff and apply the 0.0.12, 0.0.13, 0.0.14, 0.0.15, 0.0.16 and 0.0.17 incremental patches in order), upstream `13fa7aff`, Zig 0.17.0, Linux x86-64 terminal. The distribution build used the exact command below; do not silently substitute a native CPU or a newer compiler. This handoff is an offline source/input bundle, not a precompiled cache or a complete Windows/macOS SDK.

## Restore inputs (assistant or build machine)

The handoff consists of `flow-science-handoff.tar.gz` and seven independent ZIP archives `flow-inputs-01.zip` … `flow-inputs-07.zip`. Put them together in a directory (for example `/mnt/data` in the assistant environment). Optionally add the four `flow-reference-01.zip` … `flow-reference-04.zip` archives if the original stable/nightly Flow binaries are needed for comparison. The current test release `flow-science.tar.gz` is separate and can be uploaded to test the existing binary before building a new one.

Run from the directory containing the archives (Python 3.12+ recommended for safe tar extraction):

```bash
tar -xzf flow-science-handoff.tar.gz
python3 flow-handoff/scripts/restore_inputs.py . flow-handoff/inputs
python3 flow-handoff/scripts/prepare_build.py flow-handoff/inputs flow-handoff/work
```

The first script validates each chunk and original archive SHA-256, reconstructs the original filenames in `inputs`, and refuses to overwrite a different existing file. Add `--references` to the first Python command if all four optional reference ZIPs are also present. The second script creates a fresh workspace, extracts the source and Zig compiler, restores the 21 pinned packages and makes their relative package-cache symlinks. It refuses to modify a nonempty workspace. It also creates the workspace-level `.zig-cache` symlink needed by the uucode Unicode generator. The original dependency `source.tar.gz` is the large Tree-sitter bundle; the current project's source snapshot is `flow-science-source-0.0.11.tar.gz`. Do not confuse them.

The original z2d input contained seven standalone test fonts. They are excluded from the supplied archive (`*-no-test-fonts.tar.gz`); its SHA-256 is distinct and the exact excluded paths and original checksum are in INPUTS.json. The original archive may be placed in `inputs` if available; prepare_build verifies and prefers it. In this handoff, reconstruction, all 21 package links, Zig version and `zig build --help` were verified with the font-free variant. Full Linux terminal builds of 0.0.11, 0.0.12 and 0.0.13 with this reduced variant have since succeeded. The prior 0.0.11 successful compile used the original z2d archive. For a full z2d test suite or if the terminal build requires these test fixtures, obtain the exact original from the user or pinned upstream source (see dependency commit in manifest). Do not alter source package hashes or dependencies just to make a test appear green.

The seven required ZIPs include all other original build inputs, original upstream source, Hunspell/dictionary archives, original reference configurations and offline Python test wheels. Duplicate `(1)` archives were omitted after byte comparison. All input integrity information is retained in `INPUTS.json`, `INPUTS.sha256` and `reference/INPUT-ARCHIVES-original.sha256`. GUI/Windows/macOS lazy dependencies not used in the Linux build were not collected; this is not a full offline cross-platform build kit.

## Build Linux candidate

The restored snapshot has no `.git`; use it for an isolated test build or reproduce the upstream source + patch chain. Do not copy this temporary repo over the user's actual Git repository. The final candidate should be built from a clean committed source to avoid a large working-tree diff in --version. If using the snapshot, make a local baseline commit for that workspace (not the user's history). `git`, Python, shell tools and GNU binutils are required in the build environment.

```bash
cd flow-handoff/work/flow-science-source
../tools/zig-x86_64-linux-0.17.0/zig version
../tools/zig-x86_64-linux-0.17.0/zig build \
    -Dtarget=x86_64-linux-musl -Dcpu=baseline \
    -Doptimize=small -Dstrip=true -Duse-llvm=false -j1
```

This command built 0.0.11 successfully. Use `-j1` under constrained memory; do not launch multiple heavy builds at once. The initial 0.0.11 build failed at the Unicode generator because its relative `../../.zig-cache` resolved in the dependency directory; the workspace symlink above was the tested fix. A clean dependency build can take substantial time. Preserve local and global Zig caches where possible, but they are not shipped in the handoff: too large and path/toolchain-specific. No background work is assumed across chats.

Make a separate stripped release candidate; do not replace the only known-good executable until tests pass:

```bash
cp zig-out/bin/flow flow-candidate
strip --strip-all flow-candidate
./flow-candidate --version
./flow-candidate --health python
```

The 0.0.12–0.0.18 clean builds use the same flags and retained cache. The previous native build accidentally emitted AVX-512 and crashed on the user's Debian machine. Always explicitly target baseline CPU for portable distribution; verify generated code when changing toolchains. The 0.0.11 stripped binary is about 190 MiB uncompressed, 24 MiB in its release archive. Small size optimization does not imply a verified low-memory runtime. Actual performance and physical-machine testing remain open.

## Offline language-server test environment

From `flow-handoff` (not the source directory), if Python venv/pip are installed:

```bash
mkdir -p wheels
tar -xzf inputs/flow-test-wheels.tar.gz -C wheels
python3 -m venv --system-site-packages test-venv
source test-venv/bin/activate
python -m pip install --no-index --find-links wheels/flow-test-wheels \
    ty==1.4.0 ruff==0.17.7 jedi-language-server==0.47.0
```

The wheelhouse is Linux x86-64 and pure Python wheels, not a Windows/macOS toolchain. `pexpect` and `wcwidth` must be available separately (the wheelhouse does not contain them). The editor itself does not require Python or LSP. See TESTING.md before interpreting results. The supplied wheels and prior server versions are preserved, not re-downloaded.

## Git and packaging

The project bundle includes all eleven incremental patches and the two synchronization patches in `history`. Starting with exact original upstream `flow-source.tar.gz`, the full patch chain 0.0.1–0.0.11 was replayed in a clean temporary Git repo during handoff creation; all 412 tracked files match the released source snapshot byte for byte. Original user commit IDs are not recreated by this replay. For the actual user repo use the patch matching its current HEAD, run `git apply --check` before `git apply --index`, then commit locally. Never push without user request.

From 0.0.21 the release archive uses root `flow-edu/` and the fixed filename `flow-edu.tar.gz`. Preserve source snapshot, matching incremental patch, README, release audit, examples, license notices and SHA256SUMS. Test exact stripped binary and extraction over existing installation before delivering it. The new test directory is `~/flow-edu-test/flow-edu`; update in place. Do not create a new directory for each release. The archive overwrites example files; keep personal edits elsewhere. Public distribution requires licensing review and cross-platform tests.

## Native GitHub runner evaluation

The optional `github-actions.tar.gz` supplies a manual workflow and build script, tested locally for Linux packaging. Native runner compilation for Windows and macOS is not verified. See GITHUB-ACTIONS.md. Do not publish until license and platform acceptance checks pass.

## 0.0.20 candidate restore

Apply the incremental 0.0.20 patch to the exact 0.0.19 source snapshot, or restore the matching source.tar.gz. This preserves all pinned inputs. The Linux terminal candidate was built with the same target, CPU baseline, optimization, and compiler, using -j4 in the assistant's 4-CPU environment. Use the existing documented -j1 under constrained resources. The GitHub CI helper adds the new standalone and PTY tests.

## 0.0.21 rename and size

Keep historical handoff filenames and restore paths above unchanged. They refer to older archives. The new project uses `flow-edu` for release and config paths and `flow` for the executable. GNU `strip --strip-all` is still needed on the Linux binary. Before rename, the build was 507525397 bytes, the stripped executable 199179520 bytes, gzip level 1 output 26338245 bytes. These measurements do not certify a new renamed build.
