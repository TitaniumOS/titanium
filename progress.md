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
| packaging | packaging | every package | Centralized Debian packaging and the APT archive; the ISO moved to `titanium` |
| titanium-toolkit | cutefish-toolkit | titanium-toolkit | The UI toolkit; Skia pinned by `scripts/fetch-skia.sh` |
| titanium-framework | cutefish-framework | titanium-framework | Shared system APIs; PDFium pinned |
| titanium-compositor | cutefish-compositor | titanium-compositor | The Wayland compositor and shell |
| titanium-core | cutefish-core | titanium-core | The session supervisor and system services (`titanium-services`) |
| titanium-dm | cutefish-dm | titanium-dm | The display manager |
| titanium-installer | cutefish-installer | titanium-installer | The native installer |
| titanium-webkit | cutefish-webkit | titanium-webkit | The WebKit port (version 2.54.2, built in its own CI job) |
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

Third-party dependencies that stay third-party (not forked): Skia, PDFium,
WebKit's own tree (consumed through titanium-webkit), libghostty-vt
(released tarballs, packaged as `titanium-ghostty-vt` under its own library
names), Debian's everything.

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
- **The archive**: one namespace, suite `trixie-nightly`, signed with the
  Titanium archive key (ed25519, `Titanium Archive <archive@titanium.invalid>`,
  fingerprint `9961 B5B1 1288 CE9C 0A14 E34A BFF8 5D81 234C A9AC`). The
  public key is distributed by `titanium-archive-keyring` and referenced
  `Signed-By` everywhere. The archive's address is currently
  `https://titaniumos.github.io/debian` — a single constant in
  `packaging/debian/titanium-desktop/debian/titanium.sources`,
  `titanium/iso/config/archives/titanium.list` and the website; when the
  owner picks real hosting (see Blockers) it changes in those three places.
- **ISO ownership**: the live-build configuration lives in the distribution
  repository (`titanium/iso`), not in `packaging`, per the mandate's
  responsibility split; the ISO consumes published packages and never
  compiles the desktop.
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
- **The boot animation** (the mandate's section 20): the authoritative HTML
  design (`plymouth-theme/design/titanium-boot-animation.html`) — the
  TITANIUM wordmark alone (no ring, no emblem), Inter ExtraLight w200 with
  the `#E4E3DE`→`#9C9B96` gradient, the 0.5 s-delayed 1.7 s introduction
  (`cubic-bezier(.16,1,.3,1)`) fading in from `blur(10px)` while
  letter-spacing settles `.85em`→`.5em` with the soft glow, and the
  indeterminate indicator (220×3 track, 130 px from the bottom, 88 px
  gradient sweep sliding on the original `cubic-bezier(.45,0,.2,1)` with
  1.8 s delay, 1 s fade, 1.9 s loop). Implemented as 52 pre-rendered
  tightly-cropped transparent frames at 30 fps (the introduction, played
  once, rasterized from the real Inter ExtraLight outlines) plus a native
  script animation of the indicator, scaled from the 1920×1080 design by
  display height. No browser, JS, Python, Lottie or font at boot. The
  HTML's silver glow is the visual authority over the mandate text's
  "blue" phrasing (both supplied references render silver).

## Marin's relevant work, integrated as source

- `titanium-core`: the compositor-ready budget 15 s → 150 s, matching the
  DM's (below). The 0.1.x "live password prompt" root cause: the session
  supervisor killed a still-starting software-rendered compositor before
  the DM gave up on it, and the greeter — which authenticates through the
  `titanium-dm` PAM service — appeared.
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

## Implementation status

Done, in this workspace, committed:

- Workspace preparation: the default Next.js application removed; the
  sandbox's infrastructure (`.zscripts/`, `.env`, `Caddyfile`, `download/`,
  `upload/`, `skills/`, the outer Git repository) preserved and the
  workspace re-dedicated under `workspace/` (excluded from the outer
  repository so the component repositories are never submodules).
- All 28 repositories created under TitaniumOS and pushed, each with the
  complete imported upstream history plus the identity migration commit
  (the 26 component repositories seeded from their Cutefish upstreams,
  `.github` with the reusable build workflow, and the website's
  `titaniumos.github.io`).
- The identity migration across ~3 600 files / ~17 000 references,
  attribution preserved (verified: zero remaining non-attribution
  references in every repository).
- The three Marin engineering fixes, committed in their components.
- The centralized packaging: `versions`, `debian/build.sh` (dependency
  order, snapshots, vendor trees, pinned tarballs) and
  `debian/publish.sh` (per-suite pool, signed indexes) adapted from
  upstream; the `titanium-release` and `titanium-archive-keyring` packages
  added; the metapackage consolidated to one archive namespace with
  `Signed-By`; the install check refuses unsigned repositories (no
  `trusted=yes` fallback); the CI builds amd64 and arm64, WebKit in its
  own cached job, publishes the repository to R2 when configured and
  always as the rolling `apt-repo` release asset.
- The boot theme: generated and verified (frame-by-frame pixel audit and
  visual review against the design).
- The ISO: live-build configuration with the audited firmware set, the
  live-session policy, silent boot, the archive key in the chroot; the
  release workflow (`Titanium-<version>-amd64.iso` + `SHA256SUMS` to
  GitHub Releases) with archive resolution (published URL → explicit input
  → the rolling repository asset served locally, signature verified).
- The website: six pages in the distribution repository, deployed live at
  https://titaniumos.github.io (GitHub Pages, built), with the scheduled
  pull deployment in the site repository and the optional push deployment
  workflow.
- This record.

## Build evidence and publication status

Honest state at the time of writing:

- **No package has been built yet.** The packaging CI
  (`TitaniumOS/packaging`, `Build packages`) is prepared but has not run:
  it needs the secrets below for its signed path, and nothing has been
  compiled in this sandbox (the mandate assigns heavy builds to CI). The
  dependency-ordered build, the Skia/PDFium pinning and caching, and the
  WebKit separation are upstream-proven mechanisms adapted, not invented.
- **No ISO has been built and no release is published.** The release
  workflow consumes the archive (see its resolution order); running it
  before a package build exists would fail explicitly by design.
- **The website is deployed and verified** (live at
  https://titaniumos.github.io, reviewed page by page).
- **The boot theme is generated and verified** (assets committed; no
  runtime verification outside the design audit has happened — Plymouth
  itself has not rendered it, see Known defects / outstanding).

## Infrastructure requirements (blockers on the owner)

Three pieces of configuration only the project owner can provide, each with
its exact remedy:

1. **`APT_SIGNING_KEY`** — the archive signing key, as a secret of
   `TitaniumOS/packaging`. The key already exists (its public half is
   committed in `debian/titanium-archive-keyring/keys/`); the private half
   must be added as the secret:
   ```shell
   gpg --batch --passphrase '' --armor --export-secret-keys archive@titanium.invalid \
     | gh secret set APT_SIGNING_KEY --repo TitaniumOS/packaging
   ```
   Without it the archive is built unsigned, the install check is skipped
   (never bypassed), and the release ISO refuses the repository asset.
   (The private key currently also exists in this sandbox under
   `workspace/secrets-titanium/`, gitignored; if it is not saved and the
   sandbox is lost, rotate: generate a new key, replace the committed
   public half, and set the secret — an archive with no published packages
   yet can rotate freely.)
2. **R2 (or other hosting) for the public archive** — `R2_ACCOUNT_ID`,
   `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` secrets of
   `TitaniumOS/packaging` and a bucket named `titanium-deb`. Without them
   the repository travels as the `apt-repo` release asset (which the ISO
   consumes today), and the published URL
   `https://titaniumos.github.io/debian` stays a placeholder that resolves
   nowhere.
3. **`WEBSITE_DEPLOY_TOKEN`** (optional) — a PAT with contents write on
   `TitaniumOS/titaniumos.github.io`, as a secret of `TitaniumOS/titanium`,
   for push-triggered site deployment. Without it the site repository's
   daily scheduled pull deploys the site (the site is current either way).

Also observed: the fine-grained PAT used for this work cannot write
repository secrets or workflow-dispatch through the API (Administration and
Contents only), which is why these are listed for the owner rather than
done.

## Known defects and outstanding work

- **Compile verification of the whole ecosystem has not run.** The identity
  migration is mechanical, and every component repository carries its own
  build workflow (the reusable `titaniumos/.github` one, with ccache and
  Skia caching, that upstream used for the same purpose), which will run on
  the next push to each; the first package build is also the first compile
  of the migrated tree. Failures there are expected to be small (missed
  renames in generated code, vendor paths) and should be fixed in the
  component repositories and re-pushed.
- **Runtime and physical verification: none.** Nothing has been booted, on
  hardware or in a VM. The boot theme, the live session, the silent boot,
  the installer and the hardware coverage are all build-time analysis;
  physical verification is the owner's, per the mandate.
- The `cutefish-ghostty-vt` → `titanium-ghostty-vt` pin fetch is untested
  (minisign + Zig pinned toolchain in CI).
- The rolling `apt-repo` release asset grows one repository snapshot per
  publish (clobbered, not accumulated) — adequate for now, replaced by the
  real hosting when configured.
- arm64: the ISO and packages are wired for it (upstream's architecture),
  but the mandate's initial target is amd64; arm64 verification is future
  work.
- The website's download page honestly reports that no ISO is published
  yet; it must be revisited when the first release goes out.

## Resuming work

- Everything lives in `workspace/<repo>` of this sandbox, each a normal Git
  clone with `origin` = TitaniumOS and `upstream` = Cutefish. All work is
  committed and pushed (verify with `git -C workspace/<repo> status`).
- The archive signing key material: `workspace/secrets-titanium/`
  (gitignored by the outer repository; contains the private key until the
  owner sets the GitHub secret).
- To attempt the first package build: configure the secrets above (at
  minimum `APT_SIGNING_KEY`), then run the `Build packages` workflow of
  `TitaniumOS/packaging` manually. It builds both architectures, WebKit
  separately, install-tests the desktop in a clean container with signature
  verification, and publishes.
- To cut the first release: run the `Release ISO` workflow of
  `TitaniumOS/titanium` with a version; it resolves the archive (asset
  fallback works without R2), builds `Titanium-<version>-amd64.iso`, and
  publishes it with `SHA256SUMS`.
- The outer sandbox repository (this workspace's parent) records the
  workspace-level state; `workspace/` itself is excluded from it by
  design, and the component repositories' remotes are the real
  persistence.
