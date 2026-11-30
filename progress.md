# Titanium development record

The authoritative state of the Titanium implementation: what exists, what
works, what is blocked and what is outstanding. The repositories, their Git
histories and their CI runs are the primary record; this file is the index.
A fresh development session should be able to resume from here alone.

## What Titanium is

An independently maintained desktop Linux operating system derived from the
current-generation Cutefish ecosystem (C++ / Skia / Wayland, not the legacy
Qt-based CutefishOS) on Debian 13 trixie. Titanium owns its source
repositories, its desktop components, its packaging, its signed archive,
its installer, its installation ISO and its website. It is not a
customization toolchain over Cutefish: there is no downstream patch system,
no branding layer, no dependency on Cutefish's repositories or archive.

Derivation and attribution: every component repository preserves the
complete imported Git history of its Cutefish upstream, the original
copyright notices and licenses (BSD-3-Clause for the components,
GPL-2.0-or-later for the Plymouth script theme), and its commits' original
authorship. The identity migration is a coherent commit on top of each
imported history.

## Component inventory

All repositories live under https://github.com/TitaniumOS. Each was created
by this project, seeded with the complete imported history of its Cutefish
upstream, and pushed with the identity migration on top.

| Repository | Upstream | Packages | Notes |
|---|---|---|---|
| titanium | cutefish | — | The distribution: ISO, release, website, docs, this record |
| packaging | packaging | every package | Centralized Debian packaging; builds, signs and publishes the APT archive |
| titanium-toolkit | cutefish-toolkit | titanium-toolkit | The UI toolkit; Skia pinned by `scripts/fetch-skia.sh` |
| titanium-framework | cutefish-framework | titanium-framework | Shared system APIs; PDFium pinned |
| titanium-compositor | cutefish-compositor | titanium-compositor | The Wayland compositor and shell |
| titanium-core | cutefish-core | titanium-core | The session supervisor and system services (`titanium-services`) |
| titanium-dm | cutefish-dm | titanium-dm | The display manager |
| titanium-installer | cutefish-installer | titanium-installer | The native installer |
| titanium-webkit | cutefish-webkit | — | The WebKit port, **kept in reserve**: no component depends on it (audited), so it is neither built nor shipped |
| titanium-computer-use | cutefish-computer-use | titanium-computer-use | The MCP agent-control server (Rust) |
| settings | settings | titanium-settings | System Settings |
| filemanager | filemanager | titanium-filemanager | Files |
| terminal | terminal | titanium-terminal | The terminal; links `titanium-ghostty-vt` (libghostty-vt pinned by SHA-256 + minisign, its own names) |
| text-editor | text-editor | titanium-text-editor | |
| video-player | video-player | titanium-video-player | libmpv |
| preview | preview | titanium-preview | Images and PDFs |
| calculator | calculator | titanium-calculator | |
| calendar | calendar | titanium-calendar | |
| clock | clock | titanium-clock | |
| disk-utility | disk-utility | titanium-disk-utility | |
| system-monitor | system-monitor | titanium-system-monitor | |
| qt-plugins | qt-plugins | titanium-qt-plugins | Qt platform integration |
| xdg-desktop-portal-titanium | xdg-desktop-portal-cutefish | xdg-desktop-portal-titanium | |
| icons | icons | titanium-icon-theme | Theme name `Titanium` |
| wallpapers | wallpapers | titanium-wallpapers | `/usr/share/backgrounds/titaniumos` |
| plymouth-theme | plymouth-theme | titanium-plymouth-theme | The boot animation, GRUB theme, silent-boot defaults |
| .github | .github | — | The reusable CI workflow every component builds with, and the organization's community health files |
| titaniumos.github.io | — | — | The deployed website (this repository's `website/` is the source of truth) |

**Third-party dependency audit** (the mandate's section 7): Debian
packages none of Skia, PDFium or libghostty-vt, and no trustworthy
compatible prebuilt binaries of them exist for this stack — each is
therefore fetched pinned and verified (Skia and PDFium by exact git
revision, libghostty-vt by SHA-256-checked, minisign-verified release
tarballs built with a pinned, checksum-verified Zig), compiled once per
input change and reused thereafter through the package fingerprints. The
Web rendering question is settled by removal: nothing needs it (see
below). No Cutefish binary archive is depended on anywhere.

## Architecture decisions

- **Repository boundaries** follow Cutefish's exactly (component per repo,
  packaging centralized, one distribution repo), per the mandate to preserve
  the ecosystem's working architecture.
- **Identity**: `titanium` is the distribution identifier (os-release
  `ID=titanium`, `ID_LIKE=debian`, `VERSION_CODENAME=trixie` kept for
  Debian compatibility, through the `titanium-release` package's
  dpkg-divert of `/usr/lib/os-release`). Display name "Titanium" (never
  "Titanium OS").
- **Identifiers migrated in source**: package and binary names
  (`titanium-*`), D-Bus names and object paths (`org.titanium.*`,
  `/org/titanium/*`), Wayland protocol interfaces (`titanium_shell_v1`,
  ...), C++ namespaces (`namespace titanium`), CMake targets and macros
  (`TitaniumToolkit`, `titanium_framework_add_package`, ...), systemd
  units (`titanium-dm.service`), PAM services (`titanium-dm`,
  `titanium-auth`), desktop files, translation domains, XDG portal name
  (`org.freedesktop.impl.portal.desktop.titanium`), the GRUB theme, the
  icon theme name, the wallpaper directory. Attribution lines
  (`SPDX-FileCopyrightText`, `Copyright`) and LICENSE files were
  deliberately left untouched by the migration.
- **Deliberate compatibility decisions**: the installer installs the UEFI
  boot loader with `--bootloader-id=debian` (Secure Boot chain from
  Debian's signed shim/grub — a Debian compatibility identifier, not a
  Cutefish one); `titanium-release` keeps `VERSION_CODENAME=trixie`.
- **Distribution is GitHub-only**: Actions build, Pages hosts the public
  signed APT repository at `https://titaniumos.github.io/packaging`
  (verified deployed URL of `TitaniumOS/packaging`), Releases keep the
  versioned package snapshots and the ISO, and the built-in workflow token
  signs everything into place. Cloudflare R2 was removed entirely — no
  credentials, no AWS commands, no bucket, no publication branches, no
  VPS or external hosting of any kind.
- **The archive**: one namespace, suite `trixie-nightly`, component
  `main`, amd64 binaries plus sources, signed with the Titanium archive
  key (ed25519, `Titanium Archive <archive@titanium.invalid>`, fingerprint
  `7A1C 9F9D 27AD 71B1 7CD0 C935 B1C6 B421 18EF 4D7F`). The public key is
  distributed by `titanium-archive-keyring` and referenced `Signed-By`
  everywhere; `trusted=yes` and its equivalents appear nowhere.
- **Incremental packaging**: every package is content-addressed over its
  inputs (`packaging/debian/libversion.sh`): the snapshot version embeds a
  hash of the packaging tree, pins, toolchain (pinned container digest,
  build script, environment) and the exact versions of the Titanium
  packages it builds against; each project also has a build fingerprint
  covering its source revision and its dependencies' fingerprints. CI
  computes the manifest, restores every fingerprint-matching package from
  the last published snapshot (or, before anything is published, from the
  artifacts of an interrupted build) and compiles only the rest — a
  Calculator change rebuilds Calculator and the metapackage, while a
  toolkit ABI change rebuilds everything that links it. A push that
  changes no input builds nothing (proven in CI: two such runs skipped
  every job). Scheduled full rebuilds are gone; `force_rebuild` exists for
  explicit full rebuilds.
- **Publication is signed-first, mandatory**: the pipeline builds →
  assembles → signs → verifies the signature against the committed
  keyring and the expected fingerprint → verifies the package set
  resolves → installs the desktop in a clean system → deploys Pages →
  publishes the snapshot → verifies the deployed archive through normal
  APT. Without `APT_SIGNING_KEY` the run fails; an unsigned repository is
  never published or consumed.
- **WebKit is excluded**: the audit found no Debian dependency, transitive
  dependency, CMake reference, linkage or source-level use of the custom
  port in any required component (the only matches outside its own
  repository were CSS `-webkit-` prefixes and a dev-only Electron test
  client). `titanium-webkit` is out of `versions` and its packaging is
  removed; the source repository and its history are kept for when
  something actually needs an embedded web engine. No browser is
  preinstalled — chromium left the ISO package list; users install one
  from Debian's or Titanium's repository.
- **AMD64 only** in the active build, indexing, validation, publication
  and ISO; the source stays portable.
- **ISO ownership**: the live-build configuration lives in the distribution
  repository (`titanium/iso`), not in `packaging`; the ISO consumes
  published packages and never compiles the desktop. Its archive source is
  the chroot-only `config/archives/titanium.list.chroot`, verified with
  the keyring package that live-build `dpkg -i`-installs into the chroot
  before the first apt update (`config/archives/*.deb`, fetched from the
  archive by `iso/build.sh`, apt-verified against the keyring committed in
  the repository); live-build removes the list again once the packages are
  installed, and the installed system's Titanium source is the deb822 file
  the `titanium-desktop` metapackage ships, Signed-By the same keyring.
- **Update architecture**: upstream's PackageKit path unchanged; installed
  systems use Debian's repositories plus Titanium's archive through the
  sources file the `titanium-desktop` metapackage ships.
- **Live session**: automatic login through `titanium-dm`'s own `[Autologin]`
  keys (live-config `0086`); no password prompts and no locking through
  live-config `0087` + the compositor's `/run/live/medium` lock guard —
  all live-overlay-only, never reaching installed systems.
- **Boot experience**: hidden 1-second GRUB menu (recovery via Esc/Shift
  and after failed boots), Debian 10_linux's echo lines silenced by the
  `0130-grub-quiet` chroot hook, `quiet loglevel=3 splash
  plymouth.force-scale=1 vt.global_cursor_default=0` on the kernel command
  line, the Titanium wordmark boot animation (below).

## Marin's relevant work, integrated as source

- `titanium-core`: the compositor-ready budget 15 s → 150 s, matching the
  DM's (below). The 0.1.x "live password prompt" symptom: the session
  supervisor killed a still-starting software-rendered compositor before
  the DM gave up on it, and the greeter — which authenticates through the
  `titanium-dm` PAM service — appeared. **The timeout extension addresses
  a startup race; it does not prove the authentication path correct.**
  Runtime verification is still pending physical testing.
- `titanium-dm`: the display-takeover budget 10 s → 150 s, plus VT-mode and
  foreground-VT diagnostics on a takeover failure.
- `titanium-compositor`: no session locking while `/run/live/medium` exists
  (every lock path funnels through `SessionController::requestLock()`).
- The live-config `0087` component (power policy + PAM sufficient rule for
  the live user) and the GRUB silence work, in the ISO configuration.
- NOT carried over: Marin's branding indirection (runtime brand identity,
  configurable theme name, about-page patching) — Titanium renames the
  identity directly in source; Marin's determinate percentage splash — the
  mandate forbids it.

## The signing key

The archive signing key was **rotated before the first publication**
(mandate section 4): the previous key's private half had been generated
inside the development workspace, so it was replaced. The fresh ed25519 key
was generated in an isolated temporary GnuPG home outside the workspace
(umask 077, tracing disabled), piped directly into
`gh secret set APT_SIGNING_KEY --repo TitaniumOS/packaging` without ever
being stored, printed or captured, and verified through non-sensitive
secret metadata. The public half is committed in
`packaging/debian/titanium-archive-keyring/keys/`, shipped by the keyring
package and the ISO, and the old local private material was deleted.

**The private key exists only as the GitHub secret.** No offline backup
exists. CI asserts the imported key's fingerprint equals the committed
public key's and signs with exactly that key (`publish.sh --key FPR`),
then verifies `InRelease` against the committed keyring. The rotation and
recovery policy is documented in `packaging/README.md`.

## The boot animation

Preserved unchanged through this infrastructure correction (mandate
section 12): the authoritative HTML design
(`plymouth-theme/design/titanium-boot-animation.html`) — the TITANIUM
wordmark alone (no ring, no emblem), Inter ExtraLight w200 with the
`#E4E3DE`→`#9C9B96` gradient, the 0.5 s-delayed 1.7 s introduction
(`cubic-bezier(.16,1,.3,1)`) fading in from `blur(10px)` while
letter-spacing settles `.85em`→`.5em` with the soft glow, and the
indeterminate indicator (220×3 track, 130 px from the bottom, 88 px
gradient sweep sliding on the original `cubic-bezier(.45,0,.2,1)` with
1.8 s delay, 1 s fade, 1.9 s loop). Implemented as 52 pre-rendered
tightly-cropped transparent frames at 30 fps (the introduction, played
once, rasterized from the real Inter ExtraLight outlines) plus a native
script animation of the indicator, scaled from the 1920×1080 design by
display height. No browser, JS, Python, Lottie or font at boot, no
artificial startup delay. The ISO includes the theme package; whether it
renders correctly on real hardware is unverified (below).

## Implementation status

### Implemented, committed and pushed (this session: infrastructure
### correction and first build)

- **Signing key rotation and secret configuration** (see above); the
  keyring package bumped to 1.1, the ISO's committed keyring replaced,
  every fingerprint reference updated (packaging README, website download
  page, this record). No private key material exists in any tracked file
  or workspace archive (audited).
- **GitHub-only distribution** in `TitaniumOS/packaging` (commit `8dfbf61`
  and its fixes through `ee969cd`): the `Build packages` workflow — plan,
  build, repository, install, deploy, snapshot, verify — with the mandatory
  signing and publication order, Pages deployment through the built-in
  token (Pages enabled on the repository through the API, source
  `workflow`), versioned `packages-<build>` snapshot releases with
  automatic 2 GiB asset splitting, R2/AWS removed, the rolling `apt-repo`
  asset mechanism removed, the scheduled nightly rebuild removed, and
  amd64-only matrices.
- **Incremental packaging** in `packaging`: `debian/libversion.sh`
  (versions, fingerprints, dependency-chained manifest),
  `debian/fingerprint.sh` (the plan job's entry point),
  `debian/commits.sh` (revision resolution), `debian/toolchain.sh` +
  `debian/build-env.txt` (pinned toolchain fingerprint:
  `debian@sha256:3cda3ca4…`),
  `debian/build.sh --resume` (restore-and-skip), `debian/publish.sh`
  `--key`/`--manifest`/flat-directory support. Verified locally: an
  unchanged tree reuses all 27 packages; a Calculator packaging change
  rebuilds only Calculator and the metapackage.
- **WebKit removal**: out of `versions`, packaging deleted, the dedicated
  job and artifact merging gone from the workflow, `chromium` and
  `chromium-sandbox` out of the ISO's package list, the install
  validation asserts `titanium-webkit` is absent, and the website/docs no
  longer claim a web engine in the initial distribution. The
  `TitaniumOS/titanium-webkit` repository is untouched and dormant.
- **ISO consumers** in `TitaniumOS/titanium` (commits `cf12434` through
  `f1c41a5`): the release workflow consumes the canonical Pages archive
  (or an explicit repository URL input) and fails explicitly when the
  archive is not published — the localhost serving fallback is gone; the
  archive source and keyring ride live-build's own mechanisms
  (`.list.chroot` + the `config/archives/*.deb` keyring package
  `dpkg -i`-installed before the first update), and nothing build-time
  reaches the installed system; the website (fingerprint, archive
  address, WebKit wording, evergreen release note) and the documentation
  (architecture, ISO README, main README) are updated.
- `WEBSITE_DEPLOY_TOKEN` configured as a secret of `TitaniumOS/titanium`
  for push-triggered site deployment; the site repository's daily
  scheduled pull remains the fallback.

### Compiled, validated, published — with evidence

- **Every package compiled.** `TitaniumOS/packaging` run 46493968017
  ("Build packages", started 2026-11-30 19:19 UTC, ~65 min of compilation)
  built all 27 packages for amd64 in dependency order inside the pinned
  Debian 13 container — the first actual compilation of the migrated
  ecosystem, Skia included. Defects found and fixed on the way (each
  committed and pushed): a missing directory creation, snapshot
  tree/tarball naming, two `debian/rules` shebangs Linux cannot execute,
  missing payload directories for the native packages, the release
  package's missing install file, restored packages missing the pool, a
  manifest that could make a no-change push skip a build whose packages
  did not exist, and a verification container without CA certificates.
- **The archive is signed, deployed and publicly verified.**
  `https://titaniumos.github.io/packaging` serves the `trixie-nightly`
  suite: 27 binary packages plus sources, **78 MB total (81,602,869
  bytes; pool 78 MB)** — far inside GitHub Pages' 1 GiB limit. The
  signature chain was verified in CI against the committed keyring and
  the expected fingerprint, the package set resolved, and the desktop
  installed in a clean system from the signed archive (CI install job).
  The final CI verify step of that run failed on a missing
  `ca-certificates` in its container (fixed for future runs); the
  deployed archive itself was then verified independently with normal
  APT from a clean environment: `apt-get update` against the public URL
  with the committed keyring, full clean-system resolution ending in
  `Conf titanium-desktop (1.0+tc59ad2e3 Titanium:trixie-nightly [all])`,
  and a checksum-verified `titanium-archive-keyring` download.
- **Snapshot published.** Release `packages-20261130191942` of
  `TitaniumOS/packaging`: `pool.tar.zst` (81,394,942 bytes), `dists.tar.zst`
  (87,740 bytes), `manifest.tsv` (the build's fingerprints) and
  `SHA256SUMS`, with build-provenance attestation. Later builds restore
  fingerprint-matching packages from it.
- **The first ISO is built and published.** `TitaniumOS/titanium` release
  `v0.1.0` (pre-release): `Titanium-0.1.0-amd64.iso` — a raw hybrid
  ISO 9660 image of **1,511,817,216 bytes (1.41 GiB)**, under GitHub's
  2 GiB per-asset limit — and `SHA256SUMS`
  (`118f0074fae1fc76564a132a06822d7735326ff64243e47c59b25853f457f759`).
  The ISO consumes the canonical signed Pages archive; nothing was
  compiled in its assembly; the installed system receives the metapackage
 's public APT source, `Signed-By` the keyring package. ISO assembly
  defects found and fixed: the chroot keyring timing (live-build installs
  `config/archives/*.deb` before the first update — the designed
  mechanism), a source-definition conflict between the build-time list
  and the metapackage's file (solved by making both verify through the
  same keyring path, empirically confirmed to coexist as benign
  duplicates), the list parser, and keyring file permissions for apt's
  unprivileged verification user.
- **The website is deployed** (live at https://titaniumos.github.io,
  reviewed page by page) and already carries the new fingerprint, the
  archive's address and the no-browser wording.

### Not verified (stated plainly)

- **Physical verification: none.** Nothing has been booted, on hardware
  or in a VM. The boot animation (Plymouth has not rendered it outside
  its design audit), the live session (including the 150 s
  startup-race timeouts — a race mitigation, not a proven root-cause
  fix), the silent boot, the installer, and the hardware coverage are
  build-time analysis only; physical verification is the owner's, per
  the mandate. The first ISO exists precisely so it can happen.
- The CI "verify the public archive" job has not yet run green after its
  ca-certificates fix (a no-change push skips every job by design); the
  archive it would check was verified manually as described above, and
  the job will exercise itself on the next package publication.

## Infrastructure requirements

None outstanding. `APT_SIGNING_KEY` is configured (the only secret the
package pipeline needs); GitHub Pages is enabled on `TitaniumOS/packaging`
with the Actions source; `WEBSITE_DEPLOY_TOKEN` is configured. The
fine-grained PAT used for this work handled secret creation, Pages
configuration, workflow dispatch and release publication throughout.

## Known defects and outstanding work

- The rolling Pages archive holds one version per package by design;
  older versions live in the `packages-*` snapshot releases. At the
  current 78 MB there is ample headroom under the 1 GiB deployment
  limit; the workflow measures and enforces it on every publish.
- The website's download page honestly presents the v0.1.0 pre-release;
  when the owner has physically verified an installation, the page and
  the release's pre-release flag should be revisited together.
- arm64: source stays portable; building and distributing it again is
  future work with its own verification.
- The `titanium-computer-use` agent server is packaged but its runtime
  behavior on a live desktop is unverified, like everything else
  physical.

## Resuming work

- Everything lives in `workspace/<repo>` of this sandbox, each a normal Git
  clone with `origin` = TitaniumOS and `upstream` = Cutefish. All work is
  committed and pushed (verify with `git -C workspace/<repo> status`).
- The archive signing key's private half exists only as the
  `APT_SIGNING_KEY` secret of `TitaniumOS/packaging`.
- To build packages: push to `TitaniumOS/packaging` (or dispatch
  `Build packages`); the pipeline reuses everything fingerprint-identical
  and rebuilds the rest. `force_rebuild` rebuilds all.
- To cut a release: dispatch `Release ISO` of `TitaniumOS/titanium` with a
  version; it resolves the published archive (or the `repository_url`
  input), builds `Titanium-<version>-amd64.iso`, and publishes it with
  `SHA256SUMS` to GitHub Releases.
- No supported `repo.tar` (or equivalent workspace-snapshot) mechanism
  exists in this sandbox — verified: the environment provides only the
  Next.js dev scripts, and no archive hook. Persistence is the workspace
  itself plus the GitHub remotes; never store credentials or signing
  material in either.
- The outer sandbox repository (this workspace's parent) records the
  workspace-level state; `workspace/` itself is excluded from it by
  design, and the component repositories' remotes are the real
  persistence.
