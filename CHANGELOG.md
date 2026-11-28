# Changelog

All notable changes to dvv-build. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versions follow semantic versioning with the dvv rules: compatible = the same 0.minor and at least the
minimum version; a replaced or unused API is removed in the next 0.x minor, with no deprecation period.
This file is the release notes (there are no GitHub Releases).

## [0.6.2] - 2026-11-28

The CI image's digest is data: `ci-image/image.txt`, read by a new tool that also gives the
container's account and options, so an application's release workflow can build in the image that
CI tests in. The image gains `xz-utils`.

### Added
- `tools/ci-image-ref.cmake` (`-DOWNER=<account>`, optional `-DIMAGE_FILE=`): prints
  `image=ghcr.io/<owner>/dvv-build-ci@sha256:<digest>`, `user=<uid>:<gid>` and
  `options=<container options>` for `$GITHUB_OUTPUT`. The owner is lowercased and a repository
  after a slash is dropped; a malformed `image.txt` fails with the line it found. It runs on the
  bare runner host (CMake 3.20 or newer). Tests: `tests/tools/test_ci_image_ref.cmake`.
- `xz-utils` in the image's base group: GNU tar needs the `xz` program for `.tar.xz` archives
  (rawreel's package smoke test lists its `.tar.xz`); the image had only `liblzma5`.

### Changed
- The image digest moves from the `DVV_CI_IMAGE` env line of `dvv-ci.yml` to
  `ci-image/image.txt` (one line `dvv-build-ci@sha256:<digest>`). `dvv-build-min` checks out that
  file and the tool at the workflow's commit (sparse) for every layout and runs the tool; the
  Linux jobs take `container.image` and `container.options` from its outputs, so the options have
  one source. The owner rule is unchanged. The report of "Check the CI image" names the
  full image reference (`ghcr.io/<owner>/dvv-build-ci@sha256:...`).
- `ci-image.yml`: the follow-up commit of the two-commit flow writes the summary's
  `dvv-build-ci@<digest>` line into `ci-image/image.txt`; a push of that file alone does not run
  the workflow. `image.txt` is not an image input (`tools/ci-image-inputs.cmake`), so pinning the
  digest keeps the inputs hash. dvv-build's own CI checks the pin from `image.txt`.

Adopting: a library raises its `dvv-build` line to 0.6.2 and the workflow to `@v0.6.2`; the
application moves `libs/dvv-build` to v0.6.2 and its workflow to `@v0.6.2`. The Linux prefix cache
is rebuilt once (the image's environment hash changes).

## [0.6.1] - 2026-11-26

The CI cache keys name the toolset and SDK the third-party prefixes are built with, not the IDE, on
Windows and macOS, so Windows CI reuses the wxWidgets cache across runner images.

### Fixed
- Windows CI rebuilt wxWidgets in a build job (about 7 minutes) when the jobs of one run landed on
  runner images with different Visual Studio builds (18.12.12405.243 and 18.12.12412.261) but the
  same MSVC toolset (14.52.37025): the wxWidgets cache key hashed Visual Studio's build version, so
  the job on the newer image missed the entry its prime job had saved. The Windows keys now hash
  the default MSVC toolset (`VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt`, the
  `VC\Tools\MSVC\<version>` folder) and the newest Windows SDK with `um\windows.h`.

### Changed
- Every third-party project built with Visual Studio gets policy CMP0149 NEW
  (`dvv_third_party_common_args`), so it builds against the newest Windows SDK, the one the keys
  name. Before, a project whose `cmake_minimum_required` predates 3.27 (vk-bootstrap, the Vulkan
  and SPIRV projects, doctest) took the SDK of the host's Windows version when that one was
  installed.
- The macOS keys hash Apple clang's version line (`/usr/bin/clang --version`) and the macOS SDK's
  version and build (`xcrun --show-sdk-version`, `--show-sdk-build-version`) instead of Xcode's
  version.
- The third-party prefix key ends with the same compiler hash as the wxWidgets key on every OS,
  since the prefix holds static libraries too (vk-bootstrap); before, it left the compiler out.
- The first CI run in each cache scope (the pull request that moves the pin, then main) rebuilds:
  on Windows and macOS both the wxWidgets and the prefix entry, on Linux the prefix only (its
  wxWidgets key is unchanged). The downloaded archives are reused. A local bootstrap rebuilds the
  prefix once (its stamp covers `cmake/DvvThirdParty.cmake`), not wxWidgets.

Adopting: a library raises its `dvv-build` line to 0.6.1 and the workflow to `@v0.6.1`; the
application moves `libs/dvv-build` to v0.6.1 and its workflow to `@v0.6.1`; nothing else changes.

## [0.6.0] - 2026-11-22

The version rule is "the same 0.minor and at least the minimum", so a 0.x minor may remove; the
third-party prefix holds one set of FFmpeg and LAME release data.

### Changed
- `dvv_version_meets` (cmake/DvvDepsFile.cmake), and with it `dvv_dependencies()` and
  tools/fetch-deps.cmake, accept a dependency only on the 0.minor of its minimum and at or above
  it: 0.6.2 meets the minimum 0.6.0, 0.7.0 does not. The messages name the line ("a 0.6.x
  version"). fetch-deps reports a dependency built for an older 0.minor than the library needs.
- `dvv_ffmpeg_sdk` sets `DVV_FFMPEG_PROGRAM`, `DVV_FFMPEG_RUNTIME_DIR` and the target
  `dvv::ffmpeg_headers`, and is found when the runtime folder holds one loadable file of each of
  the six libraries. It no longer requires ffprobe, the licence folder or build-info.txt.
- The first CI run with this release rebuilds the third-party prefix cache (its key hashes deps/).

### Added
- `dvv_version_line(<out> <version>)`: the `<major>.<minor>` line of a version.

### Removed
- From `dvv_ffmpeg_sdk`: `DVV_FFMPEG_RELEASE_VERSION`, `DVV_FFMPEG_RELEASE_URL`,
  `DVV_FFMPEG_RELEASE_SHA256`, `DVV_BUNDLE_FFMPEG`, `DVV_LAME_SOURCE_URL`,
  `DVV_LAME_SOURCE_SHA256` (the same data is in `dvv-third-party-state.cmake`),
  `DVV_LAME_SOURCE_VERSION`, `DVV_FFMPEG_SOURCE_REPOSITORY` and `DVV_FFMPEG_SOURCE_TAG` (no reader;
  the repository and tag are in `DVV_CUSTOM_FFMPEG_URL`), and `DVV_FFMPEG_ROOT`, `DVV_FFMPEG_INCLUDE_DIR`,
  `DVV_FFMPEG_LIBRARY_FILES`, `DVV_FFMPEG_SHIPPED_FILES`, `DVV_FFPROBE_PROGRAM`,
  `DVV_FFMPEG_COMMAND`, `DVV_FFPROBE_COMMAND`, `DVV_FFMPEG_LICENSE_DIR`, `DVV_FFMPEG_BUILD_INFO`
  (no reader; `dvv::ffmpeg_headers` carries the include folder).
- The superbuild no longer deletes the root-level wxWidgets package that dvv-build 0.2.0
  installed.

### Fixed
- README and comments no longer describe earlier releases' behaviour as current.

Adopting: raise every dvv-deps.txt line to the new minors of this round and the workflow to
`@v0.6.0`; the dvv-build in use must be on the 0.minor of each repository's dvv-build line too;
read FFmpeg's release data from `dvv-third-party-state.cmake`.

## [0.5.1] - 2026-11-19

Linux CI runs in a prebuilt image: prime-linux, the linux matrix (clang, asan, tsan) and tidy
install no packages or tools any more. The `lint` job stays on the host (the image pull took longer
than the job) and installs the Python tools.

### Changed
- Those jobs (prime-linux, linux-clang, linux-clang-asan, linux-clang-tsan and tidy) run
  in the public CI image `ghcr.io/<owner>/dvv-build-ci`, which `dvv-ci.yml` pins by digest. The
  image is Ubuntu 24.04 from a pinned archive snapshot, with clang-19, libstdc++-14, the GTK 3 and X11
  development packages, Xvfb, Mesa's lavapipe, and setup-python's Python 3.13 build with the tools of
  `tools/requirements.txt` and the same environment variables. Those jobs no longer run `apt-get`,
  `actions/setup-python` or `pip`. The tests run as the runner's non-root user, as before. A step
  "Check the CI image" fails the job when the image's inputs, tools or packages do not match this
  dvv-build.
- The Linux wxWidgets and third-party cache keys include the image's environment hash. The first
  Linux run after the upgrade builds both entries again; the downloaded archives are reused.
- Windows and macOS: "Install tools" has a 15-minute timeout and pip retries. The macOS jobs no
  longer run `brew install ninja`; the pinned Ninja from `tools/requirements.txt` was already the
  one on PATH.

### Added
- `ci-image/` (Dockerfile, package list, build script), the image's recipe.
- `.github/workflows/ci-image.yml`, which publishes the image for new inputs.
- `tools/ci-image-inputs.cmake` (the inputs hash) and `tools/check-ci-image.cmake` (the in-job
  check). dvv-build's own CI checks that the pinned image is public and is the published image of
  its inputs.

Adopting: raise the dvv-build line to 0.5.1 and the workflow to `@v0.5.1`; nothing else changes.

## [0.5.0] - 2026-11-19

The per-OS file rule and its checks, and the naming vocabulary.

### Added
- `cmake/DvvOsSources.cmake`: one suffix list per platform (`DVV_OS_SUFFIXES_WIN32`, `_APPLE`,
  `_OTHER`, `DVV_OS_SUFFIX_FALLBACK`), the queries `dvv_os_all_suffixes`, `dvv_os_suffixes_for`
  and `dvv_os_suffixes`, and `dvv_os_sources(<target> [OPTIONAL] <stem>...)`, which adds this
  platform's `<stem>_<suffix>.{cpp,mm}` (several when layered), else `<stem>_stub.cpp`; `.mm`
  files get `-fobjc-arc`; a call without a stem fails. dvv-base installs it next to
  `DvvCompilerOptions.cmake`.
- `tools/os-blocks.cmake` and the lint step "OS blocks": an OS `#if` block over 5 lines with code
  in a file without a per-OS suffix fails, against `os-blocks.txt` in the repository (one row per
  file with its block count), which may only shrink (a missing file is an empty baseline). It
  skips character literals and raw string literals (any prefix, across lines) when it looks for
  code lines, and fails when git quotes a tracked path ("rename it").
- `tools/tidy-files.cmake`: Tidy's file list is the compile database ∩ tracked files ∩ the source
  globs, so no per-OS file of another platform reaches clang-tidy. It fails when git quotes a tracked
  path ("rename it") and when a tracked path or a compile-database path contains `;`; a path with
  `[` or `]` is listed like any other.
- README "Names" (suffix roles, glossary, known misfits) and "Per-OS code" (the rule).

### Changed
- Format also checks `*.mm`.
- Tidy no longer excludes `*_win32.cpp` / `*_msw.cpp` by name. It reads `ninja-clang`'s compile
  database; a repository's preset must keep `CMAKE_EXPORT_COMPILE_COMMANDS` on.
- Lib layout: CI checks dvv-build out at the commit of the called `dvv-ci.yml` (`job.workflow_sha`),
  which is tag `v<X>` for `@v<X>`. A library branch can call `@<dvv-build branch>` to test against
  unreleased dvv-build; `check-pins` fails until it is back on a tag.

Adopting: a repository that raises its dvv-build line to 0.5.0 commits `os-blocks.txt` (written by
`-DMODE=write`) and reformats its `.mm` files in the same commit.

## [0.4.2] - 2026-11-16

Linux AddressSanitizer tests no longer fail on memory of unloaded Vulkan layers.

### Fixed
- The `linux-clang-asan` GPU tests failed now and then with LeakSanitizer reports (direct leaks of
  128 bytes, indirect leaks of 56 and 112 bytes from threads) whose frames were all
  `<unknown module>`, in no dvv code. The Vulkan loader unloads the layers when an instance is
  destroyed; memory a layer still references from its own globals then looks lost to
  LeakSanitizer, which runs at exit and scans only the modules still loaded. Under
  `DVV_SANITIZE` with `address` on Linux, `DvvCompilerOptions.cmake` now builds a small helper
  (without sanitizers) and adds it to `DVV_TEST_ENVIRONMENT` as `LD_PRELOAD`, with
  `DVV_KEEP_LOADED` naming lavapipe, Mesa's `device_select` layer and the prefix's validation
  layer. The helper opens them with `RTLD_NODELETE | RTLD_LOCAL`: they stay loaded until exit,
  none of their symbols joins the global scope, and leak checking stays complete with no
  suppressions. Tests get it through `ENVIRONMENT_MODIFICATION "${DVV_TEST_ENVIRONMENT}"`, as
  before. Evidence: four rawreel `main` runs in a row failed this way; two diagnostic runs with the
  modules kept loaded passed all 73 tests (the libraries' included) with no leak report.

### Added
- Test `dvv_build.keep_loaded` (Linux; skipped elsewhere): the environment exists only under
  AddressSanitizer, names the prefix's layer, and the helper keeps a library loaded after its
  last `dlclose`.

## [0.4.1] - 2026-11-16

macOS CI works on GitHub's `xcode-27-arm64` image 20261112 again.

### Fixed
- The `prime-macos` and `macos` CI jobs failed at their cache keys with `SDK
  "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk" cannot be located`. The image moved the
  host and the Command Line Tools to macOS 27.2 (`MacOSX.sdk` -> `MacOSX27.2.sdk`) and left Xcode
  27.1 selected; a plain `xcrun` picks the Command Line Tools' SDK, which Xcode 27.1 cannot read. A
  first step now sets `SDKROOT` for the job to the selected Xcode's own macOS SDK
  (`xcrun --sdk macosx --show-sdk-path`), so the Xcode and its SDK always match. The SDK version
  is part of the wxWidgets cache key: if it differs from the one earlier runs used, the first run
  builds a new wxWidgets entry.

## [0.4.0] - 2026-11-08

macOS CI runs the GPU tests. GitHub's `xcode-27` runners have no Metal device that KosmicKrisp can
use, so until now the macOS jobs skipped them.

### Added
- The `macos` CI jobs run the GPU tests on Mesa's lavapipe from Homebrew's `mesa` bottle when the
  runner's Metal device cannot run KosmicKrisp, required and with synchronization validation as on
  Linux. lavapipe is a CI-only exception to U-MAC2 (KosmicKrisp only): it is never in the prefix or
  a package, and it is unpinned, as Linux CI's apt lavapipe. The display tests still run only on
  KosmicKrisp with a desktop session.
- `tools/select-vulkan-driver.cmake` chooses the driver (KosmicKrisp first) and installs lavapipe;
  it prints the `mesa` and `llvm` versions. A step checks that the Vulkan loader loads only that
  driver and the validation layer (Homebrew's `mesa` also installs MoltenVK and its own
  KosmicKrisp).
- The repository variable `DVV_MACOS_SOFTWARE_GPU=off` (or `false`, `0`, `no`, any case) skips
  lavapipe (the GPU tests skip on macOS, as before), a way out of a bad Homebrew bottle without a
  release.
- `DVV_TEST_VK_DRIVER_FILES` (cache, macOS): the Vulkan driver manifest every test runs on; empty
  keeps the prefix's KosmicKrisp.
- `tools/check-vulkan-device.cmake` takes `-DDRIVER_FILES=<manifest>`.

### Changed
- The macOS device step fails the job on a prefix without KosmicKrisp's manifest, on a failed
  `brew install mesa` (three attempts) and on a lavapipe without a Vulkan 1.4 device; it no longer
  only notes a missing device. A caller's macOS CI now runs its GPU tests, which can newly fail.
- dvv-gpu's pipeline cache tests fail on lavapipe before dvv-gpu 0.2.1 (Mesa 26.2 truncates its
  cache header): a repository that runs dvv-gpu's tests (rawreel with `test-dependencies`) needs
  dvv-gpu 0.2.1 with this release.
- `check-vulkan-device.cmake` finds the prefix's loader through `DYLD_FALLBACK_LIBRARY_PATH`
  instead of `DYLD_LIBRARY_PATH`, so another driver's own libraries load from where they are.

## [0.3.2] - 2026-11-08

### Changed
- bootstrap keeps the downloaded archives in `<root>/_build/downloads` (superbuild option
  `DVV_DOWNLOAD_DIR`), outside the build tree it removes; an archive found there is used while its
  SHA256 matches the pin. In CI the prime jobs cache that folder per OS (key: the `URL` and
  `SHA256` lines of `deps/versions.cmake`, falling back to an older entry), so a cold prime
  downloads only what the pins changed. During GitHub's incident of 2026-11-08 ("timeouts for some
  unauthenticated users") every cold job failed on downloads from github.com.
- A failed third-party build is run again after 1 and then 5 minutes (was 30 seconds twice): the
  incident above outlasted three attempts 30 seconds apart.

## [0.3.1] - 2026-11-08

### Fixed
- `bootstrap.sh` and `bootstrap.ps1` run a failed third-party build again, up to three times in
  all, 30 seconds apart. CMake's downloader does not retry HTTP errors, and GitHub answered 503
  and 504 to the CI runners' downloads of pinned archives at times (the first run of 0.3.0 on
  `main` failed so in every prime job, twice). The finished steps are stamped, so a retry repeats
  only the failed ones, usually a download.

## [0.3.0] - 2026-11-08

CI speed-up: the Vulkan validation layer is no longer built from source, wxWidgets has its own
prefix that CI caches on its own, and the reusable workflow primes the caches once per OS. In
dvv-build's own CI a cold Windows job took about 8.5 minutes instead of about 24 (the bootstrap
alone was about 24 minutes on Windows, 16 on Linux and 10 on macOS before); a warm run takes
2 minutes 52 seconds wall time, the prime jobs 11 to 28 seconds. A warm rawreel run went from
about 46 minutes (mostly clang-tidy) to about 15.

### Changed
- The validation layer is LunarG's prebuilt layer from Vulkan SDK 1.4.363.1 on all three systems
  (the Linux tarball and the Windows installer layouts; on macOS the SDK archive that already
  supplies KosmicKrisp). It is a 1.4.363 build against the 1.4.365 headers the prefix holds, so it
  only lacks checks for the newest extensions. The Linux layer is LunarG's build instead of one
  built here with the XCB, Xlib and Wayland WSI options. Its licence texts (the layer, SPIRV-Tools,
  SPIRV-Headers and, where it is embedded, mimalloc) are pinned supplements in
  `deps/licenses/Vulkan-ValidationLayers-supplement/`, checked by SHA256.
- wxWidgets installs into `<root>/_third_party/<toolchain>-wx` (`SEPARATE_PREFIX` in
  `dvv_third_party()`), marked with `dvv-inputs.sha256`, the hash of its inputs
  (`tools/separate-prefix-hash.cmake`). The superbuild skips wxWidgets while the marker matches
  and removes the stale root-level `lib/cmake/wxWidgets*` package that 0.2.0 installed. Bootstrap
  takes its fast path only when the prefix stamp and the wxWidgets marker are both current;
  `--force` (`-Force`) also removes the wxWidgets prefix.
- The presets' `CMAKE_PREFIX_PATH` has two elements, the prefix and its `-wx` sibling. A consumer
  that passes its own `CMAKE_PREFIX_PATH` must add the sibling.
- CI (`dvv-ci.yml`): a prime job per OS (`prime-windows`, `prime-linux`, `prime-macos`) restores or
  builds the third-party prefix and a wxWidgets cache keyed on its inputs and the compiler; the
  build jobs only restore and take bootstrap's fast path. The job names of the build jobs are
  unchanged. The `lint` job no longer runs clang-tidy: the new `tidy` job does, after `prime-linux`,
  one clang-tidy per core.
  A repository whose rules require `lint` should also require `tidy`.
- Windows: configuring the superbuild needs CMake 4.3.2 or newer (it reads the LunarG installer
  with the bundled libarchive); older versions stop with a message.

### Removed
- Building SPIRV-Headers, SPIRV-Tools and Vulkan-Utility-Libraries, and the source build of the
  validation layer.

### Notes
- Upgrading a 0.2.0 dvv root: delete `<root>/_third_party/<toolchain>` once and run bootstrap
  with `--force` (`-Force`). `--force` alone removes only the build tree and the wxWidgets prefix,
  so the files of the 0.2.0 source-built layer and the SPIRV libraries would stay in the prefix.

## [0.2.0] - 2026-11-07

macOS on Apple Silicon (macOS 27 or newer). The Windows and Linux builds, presets and notices are
unchanged.

### Added
- Presets `ninja-macos` (Debug and Release configurations, `ninja-macos-release`) and
  `ninja-macos-asan` in `cmake/DvvPresets.json` and `cmake/DvvAppPresets.json`, pinned to AppleClang
  (`/usr/bin/clang` and `/usr/bin/clang++` for C, C++, Objective-C and Objective-C++), arm64,
  deployment target 27.0; the test presets `ninja-macos-sanity` and `ninja-macos-small`, the macOS
  twins of `ninja-clang-sanity` and `ninja-clang-small`. There is no ThreadSanitizer preset on macOS.
- `DvvCompilerOptions.cmake` accepts Apple Clang with libc++ on macOS and rejects any other compiler
  or standard library there.
- The macOS third-party prefix `<root>/_third_party/appleclang` (`bootstrap.sh --toolchain
  appleclang`, the default on macOS): Slang, wxWidgets on the native macOS port (wxOSX),
  custom_ffmpeg 1.0.1 (`macos-arm64-shared-lgpl`, rpath `@loader_path`; Windows and Linux stay on
  1.0.0), the Vulkan loader built from source, KosmicKrisp (Mesa's Vulkan driver on Metal) from the
  LunarG SDK and `vulkaninfo`, with their licence texts and notices.
- `tools/check-vulkan-device.cmake` runs the prefix's `vulkaninfo` on the prefix's loader and the
  KosmicKrisp driver on macOS.
- `tools/sanity.sh` runs on macOS (the `ninja-macos` tree with `ninja-macos-sanity` / `-small`, the
  `appleclang` prefix, KosmicKrisp as the default Vulkan driver, uptime from `sysctl kern.boottime`,
  logs in `<root>/_build/sanity-macos/`).
- CI (`dvv-ci.yml`): the jobs `macos-appleclang` and `macos-appleclang-asan` on the `xcode-27` runner.
  The Vulkan device check never fails the job; the display tests are left out unless it finds a
  device and a desktop session. `DVV_REQUIRE_FFMPEG=1` as on Windows and Linux. A caller that
  requires the CI checks may add them.
- Licence supplements are platform-aware: `dvv_licence_supplement()` takes `PLATFORMS`, the
  platforms whose build contains the component; elsewhere the file is checked but not attached
  (custom_ffmpeg's libvpl `third-party-programs.txt` only on Windows and Linux).
- Privacy lint test: a `/Users/<name>/...` path is flagged.
- README: the macOS requirements, building on macOS, the macOS CI jobs and sanity on macOS; the
  examples name v0.2.0.

### Fixed
- The `dvv_build.dvv_deps` test passes on CMake 4.4: its leak check ignores `_FUNCTION_ARGNC`, which
  CMake 4.4 leaves behind after `function()` calls.
- No build-machine paths in the macOS third-party binaries: every superbuild project gets
  `-ffile-prefix-map` for its source, build and install folders (C, C++, Objective-C,
  Objective-C++), and the Vulkan loader is configured with `SYSCONFDIR=/etc`.

## [0.1.2] - 2026-10-29

### Added
- Branch-only dependency override: a `dvv-deps.txt` line may end with ` @<commit>` (40 lowercase hex
  digits) after the version, so a workstream branch can test against an untagged dependency commit.
  `fetch-deps.cmake` checks out that commit and still checks the minimum version; an overridden
  dependency's own overrides must be repeated in the library. The dvv-build line takes no override.
- `check-pins.cmake` rejects every override (in a library, in an application's own `dvv-deps.txt` and in
  each pinned library's), so main depends only on tagged versions; the lint job runs it as its last
  step, after the format and clang-tidy steps.
- Test presets `ninja-clang-sanity` and `ninja-clang-small`, the Linux twins of `vs2026-sanity` and
  `vs2026-small`.
- `sanity.ps1` / `sanity.sh`: `-Small`/`--small` (the small presets), `-Downstream`/`--downstream`
  (also every later repository in the sanity order) and `-Tests`/`--tests <regex>` (one repository,
  passed on as `ctest -R`). Without them the scripts behave as before.

### Changed
- CI: the Linux build and test step sets `DVV_REQUIRE_FFMPEG=1`, so a missing FFmpeg fails the FFmpeg
  tests instead of skipping them (as on Windows).
- README: the test tiers T0/T1/T2/CI, the new switches, "main depends on tags only" and the override.

## [0.1.1] - 2026-10-29

### Changed
- CI (`dvv-ci.yml`): Windows Debug and Release run as separate, parallel jobs, `windows-msvc` and
  the new `windows-msvc-release`; each runs the configure, build and test steps of its
  configuration. The Windows leg of an application run with the library tests takes about 44 min
  instead of 85-111 min. A caller that requires the CI checks should add `windows-msvc-release`.
- LICENSE: the copyright line names BarabashkaD.

### Fixed
- Privacy lint: a commit whose author is `noreply@github.com` is a finding with its own message;
  GitHub's address stays accepted as the committer of web and pull-request merge commits.

## [0.1.0] - 2026-10-28

First versioned release.

### Added
- CMake presets for libraries (`cmake/DvvPresets.json`) and applications
  (`cmake/DvvAppPresets.json`): Visual Studio 2026 and Ninja with Clang 19, Debug, Release,
  AddressSanitizer and ThreadSanitizer, build trees in `<root>/_build/<repo>/<preset>`.
- Shared compiler options (`cmake/DvvCompilerOptions.cmake`): C++23, warnings, path mapping;
  outside MSVC only Clang 19 or newer with libstdc++ 14 or newer (no GCC, no libc++).
- Dependency rules: `dvv-deps.txt` with minimum versions, read by `cmake/DvvDepsFile.cmake`;
  `dvv_dependencies()` (`cmake/DvvDeps.cmake`) checks and adds the dvv dependencies at configure.
- `bootstrap.ps1` and `bootstrap.sh`: git hooks and commit identity for the repositories of a dvv
  root, and the third-party superbuild with its licence gate into `<root>/_third_party/<toolchain>`
  (including the custom_ffmpeg LGPL release).
- Tools: `fetch-deps.cmake` (clones a library's dependencies at their minimum tags and checks the
  transitive minimums), `check-pins.cmake` (version references of a library or an application),
  the privacy lint with its pre-push hook, and the sanity cycles `sanity.ps1` and `sanity.sh`.
- The reusable CI workflow `dvv-ci.yml` for libraries, applications and dvv-build itself.
