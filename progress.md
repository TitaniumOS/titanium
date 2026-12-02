# Titanium development record

The authoritative state of the Titanium implementation: what exists, what
works, what is blocked and what is outstanding. The repositories, their Git
histories and their CI runs are the primary record; this file is the index.
A fresh development session should be able to resume from here alone.

Session: the Titanium 0.2.0 milestone (2026-12-01) — the Titanium Silver
design system and the native software ecosystem: the App Store, graphical
package installation, Flatpak and Flathub, and Firefox ESR as the
preinstalled, independently removable browser. Published as Titanium
0.2.0; see "Implementation status".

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
| store | — | titanium-store | The App Store (original Titanium work, no Cutefish upstream): the software catalog and its package operations, through PackageKit and Flatpak |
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
  "Titanium OS"). The release identity is separated from the base (see
  "The branding and release-identity correction"): Titanium's os-release
  carries the project's own release number, the diverted Debian original
  at `/usr/lib/os-release.debian` identifies the base, and the shared
  wordmark `/usr/share/titanium/wordmark.png` — packaged by
  `titanium-release`, drawn by the installer and Settings — is the one OS
  mark every program presents.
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
  something actually needs an embedded web engine. The browser question
  is settled from 0.2.0 on by Debian's own prebuilt Firefox ESR —
  recommended by the desktop metapackage and selected explicitly by the
  ISO's package list, so it is preinstalled yet independently removable —
  and nothing here compiles a web engine.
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
  sources file the `titanium-desktop` metapackage ships. From 0.2.0 the
  App Store drives the same path — the store and Settings share the
  framework's `titanium/packagekit` client and the one system PackageKit
  daemon, so both see the same updates and neither conflicts with the
  other's transactions.
- **Live session**: automatic login through `titanium-dm`'s own `[Autologin]`
  keys (live-config `0086`); no password prompts and no locking through
  live-config `0087` + the compositor's `/run/live/medium` lock guard —
  all live-overlay-only, never reaching installed systems.
- **Boot experience** (corrected — see "The boot screen"): hidden
  one-second GRUB menu on both firmware paths (recovery via Esc within
  it and after failed boots), no boot beep, the BIOS menu's background
  the boot screen's pure black, Debian 10_linux's echo lines silenced by
  the `0130-grub-quiet` chroot hook, `quiet loglevel=3 splash
  plymouth.force-scale=1 vt.global_cursor_default=0` on the kernel
  command line (the installed system's GRUB defaults include `quiet`
  unconditionally), the static metallic Titanium logo with the original
  loading indicator (below), and the display manager's GDM-style
  `plymouth deactivate` → `quit --retain-splash` handover.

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

## The boot screen

Corrected per the boot-experience mandate. The screen is exactly two
elements on pure black (`#000000`): the supplied metallic Titanium
wordmark, centered and never animated, and the original loading
indicator near the bottom center — the 220×3 translucent track, its
bottom edge 12% of the screen height above the bottom, the 88 px
metallic silver segment sweeping left-to-right on the original
`cubic-bezier(.45,0,.2,1)` easing (baked lookup table), clipped by
background-colored covers, 1.9 s per sweep, repeating continuously and
visible from the first frame (no introductory delay, no fade, never a
determinate bar).

**The missing-logo defect, found and fixed.** The v0.1.0 boot screen
never showed the centered wordmark because the previous script computed
its centered position (`word_x`, `word_y`) but never applied it — the
sprite stayed at `(0,0)`, rendering in the screen's top-left corner.
This was established by full pipeline inspection, not guessing: the
published ISO's actual initramfs was downloaded and unpacked, and the
whole chain was verified working — the theme and all 52 frames inside
the initramfs, `Theme=titanium-logo` in its `plymouthd.conf`, the
`splash` parameter on the live kernel command line, the init-premount
Plymouth start, live-build's end-of-chroot `update-initramfs` that
guarantees the theme's embedding, and the initramfs hook's theme-copy
logic (Debian trixie's all-comment `plymouthd.conf` conffile makes the
theme postinst's `plymouth-set-default-theme` insertion work — the
`[Daemon]` section it writes lands at the top, active). The script bug
was the failure; the new script positions the logo sprite when it
creates it. A second supplied upload of the same wordmark on a
4096×4096 canvas confirmed the asset's identity (pixel-identical crop).

**The logo asset.** The supplied image (3243×477 RGBA, wordmark at alpha
bbox 3222×440) is used as supplied: transparent padding cropped, then
downscaled once with an area-average (BOX) filter to 845 px wide — the
largest size the logo is ever drawn at — and encoded as a lossless PNG
(`logo.png`, 845×115, 86 KB). Plymouth's `Image.Scale` is bilinear; a
measured comparison showed that scaling the full-resolution asset down
at runtime aliases visibly (blotchy grain, jagged edges, color
fringing), while the pre-filtered 845 px asset renders at ≤2:1 on every
common display — 1:1 at 4K, 2:1 at 1080p — preserving the metallic
texture, letter shapes, colors, reflections, proportions and edge
details. The sprite is drawn at about 22% of the screen width of the
1920×1080 design reference, scaled by the smaller of the display's two
design-normalized factors: exactly 22% of the width on every 16:9
resolution, height-proportionate on ultrawide (16.4% at 3440×1440), and
never more than 22% of the normalized width on any geometry — the
built-in maximum-size constraint. The bar scales by display height
alone, keeping its 12%-of-height margin on every display.

**Removed**: the 52 pre-rendered wordmark frames, the theme generator
with its embedded Inter ExtraLight outlines, the HTML design reference,
the Inter license file and the old screenshots — 1010 lines and ~1 MB of
obsolete animation infrastructure. **Kept**: the loading indicator's
exact assets and animation, the encrypted-boot password dialog, the
message function, the text fallback theme (now on `#000000`), the GRUB
theme (now on `#000000`), and the installed system's GRUB defaults.
No browser, JavaScript runtime, Python interpreter, Lottie engine, font
or network is needed at boot.

## The branding and release-identity correction

The previous session left two Cutefish fish logos in product surfaces and
an os-release that assigned Debian's version to Titanium. All of it is
corrected; the boot experience, the silent boot, the recovery access and
the live session's behavior are untouched, and the 150 s startup-race
timeouts stand as they were (the reported boot delay was the VM's, and
that investigation is withdrawn — this is not a rollback of anything).

**The fish artwork, audited and replaced.** A case-insensitive search for
"Cutefish" across every component finds nothing — the string migration
was thorough — so the audit went by asset: every `*logo*`, `*wordmark*`,
`*brand*` and `*fish*` file in every repository, every SVG/PNG payload,
the icon theme's app icons, the GRUB theme, the fastfetch logo, the
greeter and the shell. Two fish remained, both the upstream Cutefish
emblem: `titanium-installer/data/logo.svg` (the Inkscape original) and
`settings/src/images/logo.svg` (the blue-gradient fish), each shown as
the current OS's identity on the installer's welcome and progress
screens and on Settings' About page. Everything else was already
Titanium's own (the boot theme's wordmark, the GRUB theme, the fastfetch
ASCII wordmark, the website's wordmark) or genuine third-party/app
material (app icons, the Calculator/Terminal/filemanager About dialogs,
which keep their application identities by design). Both fish files are
deleted.

**The shared wordmark.** The authoritative artwork is the supplied
metallic wordmark master (3243×477 RGBA; the second 4096×4096 upload
crops to a pixel-identical image, re-verified this session). The display
asset is its exact alpha-bbox crop — 3222×440, no resampling, lettering,
proportions, metallic texture, colors and edge pixels preserved —
packaged once, as `/usr/share/titanium/wordmark.png` in `titanium-release`
1.1, beside the avatars that already live under `/usr/share/titanium/`.
The installer and Settings both `Depends: titanium-release`, so the
fingerprint machinery re-versions and rebuilds them when the mark
changes, and no repository carries an unmanaged copy. The boot theme
keeps its own pre-filtered 845 px derivative — Plymouth scales bilinearly,
so that asset is pre-averaged for it — and the packaging README documents
that both derive from the one supplied master and no repository redraws
the mark.

**Rendering, not a filename swap.** Both logo widgets were SVG-only
(`Painter::drawSvg`). The installer's `Picture` now decodes once at
construction (`Image::fromFile`) and draws through the toolkit's native
raster path (`Painter::drawImage`, which uploads and caches the copy by
its pixels and samples with mipmaps when shrinking), fitted whole into
the view and centred on snapped device pixels. Settings' shared `Picture`
keeps its SVG path for the icons, sidebar glyphs and previews it has
always drawn, and gains the same raster path — decoded once, on first
paint — for everything else; its wallpaper/preview users are unaffected.
The wordmark areas are wide wordmark areas now, not the fish's square
emblem boxes: 240×33 on the installer's pages, 200×28 on Settings' About
page, aspect-fitted inside them at any scale.

**Duplicate headings removed.** The wordmark already reads "Titanium",
so the decorative text that repeated it is gone: the installer's
"Welcome to Titanium" became "Welcome" and "Installing Titanium" became
"Installing…" (the stage text under the bar keeps the real status); the
Settings About page's separate "Titanium" heading and its "Running on
Titanium 13" line are removed entirely — no empty rows, no orphaned
spacing, the layout code and its margins went with them. The success and
error badges on the installer's result page, the "Titanium Is Installed"
status, the "Install Titanium" launcher entry and the screen-reader
names all keep their function. Every catalog (the installer's 19, the
settings' 19) carries the change in its own language's established
phrasing, and every one passes `msgfmt --check`.

**The release identity, separated from the base.** Titanium's os-release
now carries the project's own release — `VERSION="0.1.2"`,
`VERSION_ID="0.1.2"`, `PRETTY_NAME="Titanium 0.1.2"` — instead of
Debian's `13`. `NAME="Titanium"`, `ID=titanium`, `ID_LIKE=debian` and
`VERSION_CODENAME=trixie` are unchanged: the installer resolves its
live-medium APT suite from `VERSION_CODENAME` (`daemon/installjob.cpp`),
and the medium's repo is laid out as `trixie`. The Debian base's own
identity stays where the `titanium-release` diversion puts it —
`/usr/lib/os-release.debian`, verified populated with Debian's
`PRETTY_NAME="Debian GNU/Linux 13 (trixie)"` in the published v0.1.1
image's own squashfs — and the Settings About page now shows a
"Titanium release" row (its value from Titanium's own os-release, read
from `/usr/lib/os-release` first, since on older images `/etc/os-release`
is a stale base snapshot) and a "Base system" row (its value from
`os-release.debian`'s PRETTY_NAME, shown only when that file exists —
never an invented value). Kernel and architecture rows were already the
real running system's. The release number has one source — the os-release
payload in the packaging repository — and the ISO release workflow now
verifies it: it downloads the archive's `titanium-release` through normal
APT, signed-by the committed keyring, and refuses to build a release
whose number disagrees with the archive's `VERSION_ID`. The next release
is **0.1.2** under the 0.1.x policy of v0.1.0/v0.1.1.

**The `/etc/os-release` defect, found on the published image.** Verifying
the diversion on the real v0.1.1 squashfs (re-downloaded and
checksum-verified against the published SHA-256) exposed a second,
pre-existing identity defect: live-build's bootstrap copies the base
distribution's `/usr/lib/os-release` — Debian's, taken before any
Titanium package exists — to `/etc/os-release` as a plain file with
`IMAGE_ID=live` appended, and nothing revises it. The live medium, and
every system installed from it, answered "Debian GNU/Linux 13 (trixie)"
to everything that reads `/etc/os-release`, while `/usr/lib/os-release`
said Titanium all along. A chroot hook (`0140-os-release.hook.chroot`,
which live-build runs after the packages are installed, before its own
diversion cleanup in `chroot_hacks`) restores what base-files ships:
`/etc/os-release` as a link to `../usr/lib/os-release`, resolving to
Titanium's identity on the live medium and on every installed system.

## Implementation status

### Implemented, pushed, built, published (the follow-up session: the
### description conversion correction, published as titanium-store 0.1.2)

The 0.2.1 correction still did not survive the real desktop: a physical
test aborted `/usr/bin/titanium-store` at launch again — `SIGSEGV
(signal 11)` on a Titanium Toolkit ThreadPool worker, two crashes
repeating the executable offsets `0x8d58a` and `0x8f39d`. Both
symbolized against the exact shipped binary (titanium-store
`0.1.1~git20261201211134.e2d155f-1+t40f42696`, BuildID `62f1d864…`,
stripped — disassembled, not rebuilt against): `+0x8d58a` is the return
address of the `strlen@plt` call whose argument was the second member of
a `std::pair<const char*, const char*>` — the replacement column of the
description markup table — and `+0x8f39d` is the return address just
after the inlined `descriptionText` call in `readComponents`' component
loop on the worker thread. The table's empty values were
brace-initialized null `const char*`s (`{"<em>", {}}`), so the first
catalog description carrying `<em>` or `<code>` — which a stock Debian
desktop's AppStream catalog has — died inside `strlen(nullptr)` under
`std::string::replace`. The original function, verbatim from `e2d155f`,
reproduces the exact SEGV under AddressSanitizer.

Corrected in `store` (`bad64ba`, plus the test-suite entry point at
`ed63eda`): the conversion lives as its own tested unit
(`catalog/descriptiontext`), the empty replacements are empty strings,
the reader skips what it cannot show instead of assigning it
(components without an identifier, screenshot images without a URL, null
categories and keywords), the component box the pool transfers is
released, and the trailing-space collapse now matches its own contract.
Seven description regression tests and a window close-and-reopen test;
all green locally under ASan/UBSan and TSan and in the store's CI
(`ed63eda`). Published through the signed archive as titanium-store
`0.1.2~git20261202072526.bad64ba-1+teb48bb5c` (snapshot
`packages-20261202072546`, all seven jobs green; the binary is
functionally the fix complete — `ed63eda` after it only added the test
entry point, and package builds compile with tests off). **No ISO was
rebuilt for the correction**, per the mandate: the 0.2.1 release and its
assets stand; installed systems receive the correction as a normal APT
update. Verified against the 0.2.0 ISO's own dpkg status: the 0.1.2
package's dependencies are exactly the shape 0.1 carried (the same
versioned toolkit and framework constraints those systems satisfy), and
APT orders `0.1.2~git…` over both `0.1~git…` (0.2.0) and `0.1.1~git…`
(0.2.1) — `apt update && apt upgrade` delivers it. Stated plainly: the
corrected application has still not run on the affected machine; the
physical launch check remains the owner's.

### Implemented, pushed, built, released and published (the previous session:
### the App Store startup-crash correction, published as 0.2.1)

The installed 0.2.0 desktop could install the App Store but not start
it: `/usr/bin/titanium-store` aborted at launch (`std::bad_alloc`, core
dumped, ~11 GiB free). The correction is published as Titanium 0.2.1,
and it is two defects, not one:

- **The catalog's record ownership** (`store` `3bef2c3`, the previous
  session's work, inherited complete): `Catalog::installedApplications()`
  collected pointers into `m_localRecords` while still appending to that
  vector, then sorted through the pointers — with a desktop's worth of
  locally discovered applications the sort read freed memory (reproduced
  as a heap-use-after-free under AddressSanitizer by the record-builder
  tests). The record set is now built by one pure builder
  (`recordbuilder`) and held by shared ownership: the catalog keeps the
  authoritative set, every answer hands out `shared_ptr`s, and nothing
  the window, the pages or an answer still in flight holds can dangle
  under a refresh or a rebuild. The applications only a desktop entry
  describes are part of the set — listed, found by their id and opened
  like every other, which 0.1 could not do at all. The Flatpak worker's
  thread owns its GLib context for its whole life (made before the
  thread starts, pushed and popped on the worker itself; the progress
  replies carry their sink by value).
- **The Flathub question a machine without Flatpak could not survive**
  (`store` `e2d155f`, found this session): the sources page, constructed
  with the window at startup, asks the worker whether Flathub is
  configured; `hasFlathub` passed a null error pointer to
  `openInstallation`, and on a machine where the system installation
  does not exist — a fresh system, before anything installed a Flatpak —
  the failure wrote through that null pointer on the worker thread and
  took the whole store down. Present since the store's first release;
  the catalog correction could not touch it. `openInstallation` now
  treats the error as optional; the question is answered, never fatal.

**How the second was found:** the fix commit added the window scenario
tests (the whole window built, answered and torn down through the real
startup path, headless). All six record-builder tests were green from
the first run; both window tests segfaulted in CI. Reproduced locally
against the archive's own binary packages (titanium-toolkit and
titanium-framework from the published archive in a sysroot, the store
built from the workspace, the tests run under `dbus-run-session` on a
machine with no system bus and no Flatpak — the same shape as the CI
container), and the gdb backtrace named the defect:
`openInstallation(system=true, error=0x0)` from `hasFlathub`. The same
run exposed a test defect of the fix itself — the scenario expected
`Catalog::State::Empty`, but a machine with AppStream metadata of its
own (the CI machine carries the store's own metainfo, installed by the
build) answers Ready; the test now asserts the answer, not the machine.

**Test evidence:** all eight tests pass in CI
(`TitaniumOS/store` run `46746121541`, attempt 3 — attempts 1 and 2
died at the framework's Pdfium fetch, a googlesource 503 rate-limiting
the runner network, not code; the same fetch works from elsewhere) and
locally under AddressSanitizer and UndefinedBehaviorSanitizer with zero
reports (leak detection off only for fontconfig's own one-time init).

**Packaging defects the pipeline found, fixed as found:**

- The store's `debian/rules` said the package build compiles the store
  alone but never told CMake: `BUILD_TESTING` defaults on, so the
  package configure evaluated the tests' GTest requirement with no
  GTest installed (`packaging` `2c237db`). The configure now passes
  `-DBUILD_TESTING=OFF` — the same override the installer's rules
  already carry.
- The installer's `Build-Depends` never listed `libicu-dev` although
  its source requires ICU's pkg-config modules; every earlier build hid
  this because a full rebuild's container had other packages'
  build-deps install it first. A partial rebuild — exactly what a
  maintenance release is — surfaced it (`packaging` `50b31be`).

**Publication** (`packaging` `6fccaf7` + the two fixes above): pipeline
run `46752176829`, all seven jobs green — plan, build, repository
(signed), install (clean-system validation), deploy, snapshot
(`packages-20261201214427`), verify (the public archive through normal
APT). The rebuild was dependency-aware as designed: store,
titanium-release, titanium-desktop, settings and titanium-installer
rebuilt (the release identity the latter three build against moved);
the other 23 packages reused at their published versions and
fingerprints. The deploy needed two extra attempts — a transient
GitHub Pages API outage, then the duplicate `github-pages` artifact a
re-run of the deploy job leaves behind (the job uploads the artifact
itself; the duplicate was deleted and the job re-run) — infrastructure,
not the publication's content.

**The archive serves the correction:** `titanium-store
0.1.1~git20261201211134.e2d155f-1+t40f42696`, `titanium-release
1.2.1+td4ae73ee` (VERSION, VERSION_ID and PRETTY_NAME carry 0.2.1),
`titanium-desktop 1.2+td0b3bb83`, `titanium-settings
1.1~git20261201155945.72c56d2-1+t479be7ed`, `titanium-installer
1.1~git20261201082452.3af8a96-1+t6386c9a4`.

**The upgrade path from an installed 0.2.0, verified:** simulated
against the 0.2.0 ISO's own 918-package dpkg status, a completely
normal `apt update && apt upgrade` takes the store to 0.1.1, the
release identity to 1.2.1 and the metapackage along. Settings and the
installer keep their 0.2.0 versions: their sources are identical (only
the dependency fingerprint in the version suffix moved, and the
content-addressed suffix does not sort forward), their runtime depends
are unversioned, so this is harmless; functional changes always sort
through the changelog version. The commands an installed system needs
are exactly:

```
sudo apt update
sudo apt upgrade
```

**v0.2.1 released and verified from the downloaded image**
(`TitaniumOS/titanium` run `46755982859`, pre-release as every release
so far — physical verification pending, as below):
`Titanium-0.2.1-amd64.iso`, 1,619,443,712 bytes, SHA-256
`95102b1bf33e09e81f9870d0a0301494c4a3875cc5b5074d9c9210ce743483ba`,
with `SHA256SUMS` at
https://github.com/TitaniumOS/titanium/releases/tag/v0.2.1. Verified
from the image itself: `/usr/lib/os-release` answers Titanium 0.2.1
with the diverted Debian base intact; the 918-package image carries
exactly the archive's versions — the corrected store 0.1.1 at
`e2d155f`, the release 1.2.1, the desktop `td0b3bb83` — and the
store's metainfo carries the 0.1.1 release entry. The 0.2.0 release
and its assets are untouched.

**Not verified (stated plainly):** the corrected application has not
run on the user's hardware. The startup path is verified in
CI-equivalent environments (the same base distribution, no system bus,
no Flatpak installation — the shape of a fresh system) and under
sanitizers, but the user's exact crash is only conclusively closed by
the physical check: `sudo apt update && sudo apt upgrade` on the
installed system, then launch the App Store. The 0.2.1 ISO likewise
awaits a real installation. Everything else physical that 0.2.0
awaited — the portal, the agent server, the whole desktop on hardware
— still awaits it.

### Implemented, pushed, built, released and verified (the 0.2.0 milestone:
### Titanium Silver and the native software ecosystem)

The milestone's mandate — the Silver design system and the native
software ecosystem — is implemented whole and published as Titanium
0.2.0:

- **Titanium Silver, the design system** — in the toolkit
  (`titanium-toolkit` `3ca9056`): the neutral metallic palette
  replacing the blue-dominant default in `Theme::light()` and
  `Theme::dark()`, the new `Theme::border` role the separators draw
  with, accents as a first-class choice with their own readable ink
  (Titanium Silver appended at index 7 — graphite in light, silver in
  dark — the default of every unconfigured system, the seven existing
  indexes keeping their meaning), and the geometry ladder — 4 px small
  controls, 6 px buttons and fields, 8 px cards, 10 px menus, 12 px
  windows — that turns the pill-shaped controls softly rectangular
  while the intentionally circular elements keep their geometry.
  Adopted across the shell and the window decorations
  (`titanium-compositor` `00fa22c`), in Qt applications
  (`qt-plugins` `dc284a8`), in the appearance stack — the framework's
  client (`9ccae93`), the session's service (`titanium-core`
  `0c0df55`), the settings portal announcing the accent beside the
  colour scheme (`xdg-desktop-portal-titanium` `45fe572`) — and in
  Settings' accent list (`3c96edd`). The glass effects, the blur and
  the frame-paced animations are untouched by it.
- **The App Store** — the new `TitaniumOS/store` repository (through
  `20b98fe`), implemented whole: the catalog merging the system's
  AppStream metadata with the state PackageKit and the Flatpak
  installations answer; operations through the package systems
  themselves — native installs, updates and removals through PackageKit
  with the session's polkit agent, Flatpaks through the authorized
  system helper, one of each at a time, cancellable, candidates
  resolved as APT itself would choose them, removals simulated before
  anything goes; package files — `.deb`, `.flatpak`, `.flatpakref`,
  `.flatpakrepo` — opened for inspection before anything installs, a
  local `.deb` installing only after its lack of a repository's
  signature is said plainly and confirmed; Flathub offered on the
  sources page, its configuration and GPG key pinned in the package
  (`data/flathub.flatpakrepo`), added only through the system helper
  and only when the user asks; a finished operation announced in the
  notification centre through `org.freedesktop.Notifications`; and the
  store's own first-party metainfo. The package-management extensions
  it builds on are the framework's (`f866e62`) — the PackageKit 1.3
  result protocol, the catalog and installer requests, and the shared
  `titanium/packagekit` client Settings' update interface already
  uses, so the store and Settings coordinate on the one system
  PackageKit daemon.
- **The archive's own AppStream catalog (DEP-11)** — `packaging`
  `20c470d`: `publish.sh` composes the catalog with `appstreamcli`
  from the metainfo files the pool's packages ship — every first-party
  application describes itself now, the eleven application
  repositories plus the store — rasterizes their icons from the
  Titanium theme, gives every component its package name
  (`debian/dep11.py`'s map and inject, closing the gap between
  composed catalogs and Debian package names), and serves it where
  apt's appstream integration fetches it, so an `apt update` brings
  the store its own catalog. The repository job verifies the catalog
  as part of the signed archive.
- **Firefox ESR, the preinstalled and independently removable
  browser** — Debian's own prebuilt package; nothing compiles a web
  engine and the reserved WebKit port stays reserved. The metapackage
  recommends it and its description states the relationship
  (`titanium-desktop` 1.2, `packaging` `cd5369c` — corrected from the
  initial Depends, see below); the ISO's package list selects it
  explicitly (`titanium` `94e3345`), so the live session — and every
  system installed from it, the installer copying the live filesystem
  — ships it while it stays removable on its own; the desktop's
  mimeapps defaults name it for the web's schemes and documents, and
  its global-menu integration ships configured.
- **The 0.2.0 release identity** — `titanium-release` 1.2: `VERSION`,
  `VERSION_ID` and `PRETTY_NAME` carry 0.2.0; everything else about
  the identity, and the base's own, is unchanged.

**The build's own defects, found and fixed.** The first 0.2.0 archive
build (run `46690703019`) died in `build.sh`'s dependency-closure
handling — the closure is an array and was passed as one argument:
fixed by `757fadd` ("pass the closure as the array it is"). The second
(run `46695274426`) compiled fifteen packages in order and died at
`titanium-store`: its `debian/rules` carried `#!/usr/bin/env bash`
over make syntax, so bash parsed `%:` as its job-control `fg` builtin
and `override_dh_auto_test:` as a missing command — exit 127 before
the store compiled. Fixed by `70dcb99`: the `#!/usr/bin/make -f`
shebang, the tab-indented recipe and the executable bit every other
package's rules carries. The recovery run `46704875051` then restored
the fifteen finished packages fingerprint-identical from the failed
run's `packages-amd64` artifact and compiled only the rest — the
store, the applications, `titanium-computer-use`, `titanium-installer`,
the keyring and the corrected metapackage.

**The one mandate deviation, corrected before the release.**
`firefox-esr` had landed in `titanium-desktop`'s mandatory `Depends`,
which would have made the browser unremovable without removing the
Titanium desktop with it. Corrected by `packaging` `cd5369c`
(`Depends` → `Recommends`, the description saying so plainly) and
`titanium` `94e3345` (the ISO's explicit selection), coordinated with
the recovery build so the published archive and the ISO never carried
the deviation.

**The publication, with evidence.** The archive build
(`TitaniumOS/packaging` run `46721599232`, commit `9980b9a`, all seven
jobs green) recovered the fifteen finished packages of the failure
chain and compiled the rest; the repository job composed the DEP-11
catalog, signed the archive, verified the signature against the
committed keyring and the set's resolution, the install job installed
the desktop in a clean system from the signed archive, and the verify
job did the same from the public URL through normal APT. One
transient platform fault on the way: the first Pages deployment died
fetching its artifact metadata ("Please re-run the deployment at a
later time"), and its re-run left a duplicate `github-pages` artifact
that deploy-pages refuses; deleting the duplicates and re-running the
failed job deployed cleanly. Snapshot `packages-20261201190159`
published (pool 81,504,203 bytes).

Verified against the deployed archive itself: `InRelease` carries a
good signature from the archive key
(`7A1C 9F9D 27AD 71B1 7CD0 C935 B1C6 B421 18EF 4D7F`), the published
`titanium-release` answers `VERSION="0.2.0"`, the DEP-11 catalog at
`dists/trixie-nightly/main/dep11/Components-amd64.yml.gz` describes
all twelve first-party components — the eleven applications and the
store — each carrying its package name, and the pool serves the
corrected metapackage `titanium-desktop 1.2+t5278bdd2`: `firefox-esr`
in Recommends, not in Depends, with the store and the portal among
its dependencies.

**Titanium 0.2.0 is released.** `Release ISO` run `46728781751`
(dispatched with `version: 0.2.0`, Build the ISO ~11 min, success)
verified the archive's release identity agrees — its check installed
`titanium-release` through normal APT, signed-by the committed
keyring, and both said 0.2.0 — and published `v0.2.0` (pre-release,
per the mandate's physical-verification policy): `Titanium-0.2.0-amd64.iso`
— 1,619,443,712 bytes (1.51 GiB) — and `SHA256SUMS`
(`3245549eb6b2120533678fae6b0ba5d5a3c5c0f402f830e3fb76fb565f507431`).

**Verified from the released image itself** (re-downloaded,
checksum-verified against the published SHA-256, then extracted —
`iso-inspect/0.2.0/` holds the evidence): `/etc/os-release` is a
symlink to `../usr/lib/os-release` and answers `NAME="Titanium"`,
`VERSION="0.2.0"`, `PRETTY_NAME="Titanium 0.2.0"`; the installed dpkg
status carries 918 packages at exactly the archive's versions —
`titanium-desktop 1.2+t5278bdd2` (the corrected metapackage),
`titanium-store 0.1~git20261201164332.20b98fe-1+t20366857`, the
Silver toolkit `6bfffe9`, framework `43b2f27`, core `f3684c4`,
compositor `8527204`, Qt plugins `dc284a8`, settings `72c56d2`,
terminal `ef80bca`, the portal `c2143a6` — and `firefox-esr
153.8.0esr-1~deb13u1` is preinstalled (Debian's own prebuilt, from
the ISO's explicit selection), removable on its own under the
metapackage's Recommends. `xdg-desktop-portal-titanium` ships on the
image for the first time, closing the 0.1.x gap; flatpak, packagekit
and appstream are all installed for the store's runtime.
`/etc/xdg/titanium-mimeapps.list` carries both halves of the
desktop's defaults — the browser's web schemes and the store's
package-file types — and `/usr/share/titanium/wordmark.png` extracted
from the image is byte-identical to the committed master.

### Implemented, pushed, built, released and verified (the previous
### session: the branding and release-identity correction, published as
### 0.1.2)

All of the correction above is committed and pushed, at exactly the
revisions this record listed:

- **`titanium-installer`** `3af8a96` — the raster wordmark widget, the
  wordmark-sized header area, "Welcome"/"Installing…", `logo.svg`
  deleted, CMake 1.1, all 20 catalogs updated.
- **`settings`** `4a1b5cf` — the Picture raster path, the About page
  wordmark with the "Titanium" heading and "Running on" line removed,
  "Titanium release"/"Base system" rows, `logo.svg` deleted, the
  accounts layout test's fixture and the About scenario test's row count
  updated, CMake 1.1, all 20 catalogs updated.
- **`packaging`** `4874480` — `titanium-release` 1.1 (the 0.1.2
  os-release, the `wordmark.png` payload, the install/rules/control
  updates), `settings`/`titanium-installer` 1.1 changelogs and their
  `Depends: titanium-release`, the README's release-identity and
  wordmark documentation.
- **`titanium`** `fa9aca4` (the release-identity verification in
  `Release ISO`, default 0.1.2) and `2a8a1ea` (the `/etc/os-release`
  chroot hook).

Verified locally, with evidence: the packaging plan resolves the whole
27-package graph (no cycles, changelogs and versions agree) and marks
exactly four builds — `titanium-release 1.1+tedf39d15`, `settings
1.1~git20261201083319.4a1b5cf-1+taf488dba`, `titanium-installer
1.1~git20261201082452.3af8a96-1+t4b31e817` and the metapackage
`1.0+t65ac8086` — reusing the other 23 published packages; the
`titanium-release` package assembles with both payloads at exactly
`/usr/lib/os-release` and `/usr/share/titanium/wordmark.png`
(dpkg-deb-verified); every changed C++ file — the installer's
`components.cpp` and `pages.cpp`, the settings' `picture.cpp`,
`aboutinfo.cpp`, `aboutpage.cpp` and the two updated tests — passes
`g++ -fsyntax-only -std=c++20` (full semantic analysis, the toolkit's
and framework's own headers) against the workspace trees;
`wordmark.png` is byte-identical to the supplied
master's crop, and a rendered fit at display size is legible on dark and
light backgrounds (measured contrast and a vision-model check) with no
scaling artifacts; every `.po` passes `msgfmt --check`; the v0.1.1 image
evidence above came from the published ISO itself, re-downloaded and
verified against its published SHA-256.

**Published, with evidence.** A PAT was supplied in-conversation (used
through a credential helper only; never stored, committed or archived):

- **All four repositories pushed** and their remote HEADs verified
  equal to the intended revisions: `titanium-installer` `3af8a96`,
  `settings` `4a1b5cf`, `packaging` `4874480` (+ `88ccea6`, see below),
  `titanium` `fa9aca4`+`2a8a1ea`+`a0655c8`.
- **The first package build** (`Build packages` run `46611461617`,
  08:55 UTC) resolved exactly the planned four builds —
  `titanium-release` 1.1, `settings` 1.1, `titanium-installer` 1.1 and
  the metapackage — reusing the published 23. Its Build job failed
  inside `resume()` on a path no earlier run had exercised with real
  packages: the restored `.deb`s were handed to `apt` as bare relative
  paths, which `apt` refuses ("Unable to locate package"). Fixed by
  `packaging` `88ccea6` ("install the restored binaries apt can actually
  accept") — the restored files are now passed by explicit path.
- **The republish** (run `46614760876`, started 09:16 UTC, all seven
  jobs green) rebuilt the full 27-package set — legitimate, not a
  regression: every package version embeds the packaging tree's own
  fingerprint (`+t<pkg8>`), so fixing `build.sh` is a dependency change
  for every package and the plan correctly refused to reuse stale
  versions. Build 69.5 min, then Repository, Install (clean-system
  desktop install from the signed archive), Deploy, Verify the public
  archive (through normal APT) and Publish the snapshot all green.
  Snapshot `packages-20261201091613` published (pool 81,177,066 bytes).
  The resume path that failed is now fixed for every future build.
- **`Release ISO` run `46632369995`** (dispatched with `version: 0.1.2`,
  11:01 UTC, Build the ISO 10.0 min, success): its new verification step
  resolved the published archive, installed `titanium-release` through
  normal APT signed-by the committed keyring, and agreed on 0.1.2.
- **Titanium 0.1.2 is released:** `v0.1.2` (pre-release) carries
  `Titanium-0.1.2-amd64.iso` — 1,509,949,440 bytes (1.41 GiB) — and
  `SHA256SUMS`
  (`5628cdb04a5f796f710decca2371834add9f7ba17b18854a4bad1f44dd973642`).

**Verified from the released image itself** (re-downloaded, checksum-
verified against the published SHA-256, then extracted): `/etc/os-release`
is a symlink to `../usr/lib/os-release` and answers `NAME="Titanium"`,
`VERSION="0.1.2"`, `PRETTY_NAME="Titanium 0.1.2"`;
`/usr/lib/os-release.debian` answers `PRETTY_NAME="Debian GNU/Linux 13
(trixie)"` with `DEBIAN_VERSION_FULL=13.8` — the chroot hook works on the
real image. The installed `dpkg` status carries `titanium-release`
`1.1+t1bd4ca74`, `titanium-settings`
`1.1~git20261201083319.4a1b5cf-1+t8997cf61` and `titanium-installer`
`1.1~git20261201082452.3af8a96-1+t803c0349` — the corrected sources,
not the previous versions — and `/usr/share/titanium/wordmark.png`
extracted from the image is byte-identical
(`d5fb652e…`) to the committed master in `packaging`. The image's
package list matches the published archive (the only archive packages
absent from the live image are the `-dev` package and
`xdg-desktop-portal-titanium`, which the desktop metapackage does not
pull in — noted below under outstanding work for the 0.2.0 portal
integration).

### Implemented, pushed, built and published (the previous session:
### the boot-experience correction)

- **`TitaniumOS/plymouth-theme`** (commit `7596732`, pushed): the corrected
  boot screen — the supplied static metallic logo (see "The boot screen"),
  the missing-logo fix (the sprite's position is now applied), pure black
  everywhere (script background, covers, GRUB theme, text fallback), the
  loading indicator starting immediately, `quiet` unconditional in the
  installed system's GRUB defaults, and the obsolete animation
  infrastructure removed (66 files changed: +114 / -1010).
- **`TitaniumOS/packaging`** (commits `ecb2304`, `5720b36`, pushed):
  `plymouth-theme` 1.1 in `versions` and the changelog, and a critical
  fix to the incremental machinery found during this session's first
  build (below).
- **`TitaniumOS/titanium`** (commits `9a5b989` through the record update,
  pushed): the live medium's GRUB beep removed, a pure-black BIOS-menu
  splash, the ISO README and the website's boot wording updated.
- **The archive is republished and verified.** `Build packages` run
  `46583257314` (commit `5720b36`) built the full 27-package set —
  the corrected toolchain re-versions every package once — signed,
  validated and deployed it: snapshot `packages-20261201052905`, all
  seven jobs green, including the public-archive verify job through
  normal APT (its first green run after the ca-certificates fix). The
  deployed `titanium-plymouth-theme`
  `1.1~git20261201045023.7596732-1+t6b6fe128` was downloaded from the
  public archive and unpacked: `logo.png` byte-identical to the committed
  asset, no `wordmark/` frames, the positioning fix present, the GRUB
  theme, the text fallback and the GRUB defaults all packaged.
- **Titanium 0.1.1 is released.** `Titanium-0.1.1-amd64.iso` —
  1,508,474,880 bytes (1.41 GiB) — and `SHA256SUMS`
  (`e8c3ea086f8196add8360c3b4962695f1042ff2cac116d128b840cdabfd6655b`)
  on release `v0.1.1` (pre-release). Verified from the published image
  itself, not the source tree: the live initramfs carries the corrected
  theme (logo asset md5-identical, fixed script, `Theme=titanium-logo`,
  zero wordmark frames); the GRUB configuration on both firmware paths
  has no beep, the hidden one-second menu and
  `quiet loglevel=3 splash plymouth.force-scale=1
  vt.global_cursor_default=0`; the BIOS menu's splash is pure black and
  the GRUB theme's desktop color is `#000000`; the ISO's package list
  contains the 1.1 theme.

### The toolchain fingerprint defect, found and fixed

The first build attempt of this session (run `46579457446`, cancelled)
revealed that the incremental machinery had never actually worked in CI:
the plan restored nothing and rebuilt everything. The root cause, found
by reproducing the version computation against the published manifests
and the previous run's artifacts: `debian/toolchain.sh`'s build-env line
piped `sha256sum`'s full output — hash **and absolute file path** — into
the toolchain fingerprint. The plan job's container sees the checkout at
`/work` and the build job's at `/work/packaging`, so the two jobs
computed different toolchains for the same tree: every published version
(the build's) differed from every version the plan computed, the reuse
match against the published manifest never succeeded, and the recovery
globs — keyed by the plan's version strings — matched none of the build
artifact's file names. Local builds in any other directory produced yet
another set of versions. The full build of the previous session worked
only because it was the first build (nothing to reuse), and the
no-change pushes skipped everything because their skip decision compares
manifests, not files.

The fix (commit `5720b36`) hashes `build-env.txt` by content only, as
the build-sh and libversion lines already did; the fingerprint is now
path-independent — verified identical from three different directories,
and the plan, build and any local checkout compute the same versions.
The fix changes the toolchain fingerprint, so every package version
changed once and run `46583257314` compiled the full set one more time;
from that build on, the published manifest matches the plan's
computation and fingerprint-based reuse works. Proven in CI: a no-change
dispatch afterwards (run `46594380731`) resolved **all 27 packages as
reusable from the published archive, nothing to build**, and skipped
every job — the first time the reuse path has ever matched the live
archive.

### Implemented, committed and pushed (the previous session:
### infrastructure correction and first build)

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
  compiled in its assembly; the installed system receives the metapackage's
  public APT source, `Signed-By` the keyring package. ISO assembly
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
  or in a VM. The corrected boot screen (the static logo has not been
  rendered by Plymouth outside its measured static design audit and the
  asset-fidelity comparison), the live session (including the 150 s
  startup-race timeouts — a race mitigation, not a proven root-cause
  fix), the silent boot, the installer, and the hardware coverage are
  build-time analysis only; physical verification is the owner's, per
  the mandate. A successful ISO build will not prove the boot screen
  right either — only booting it will.
- **If the logo still fails on hardware** after the position fix, the
  remaining suspects are Plymouth-side, not theme-side. Capture, from a
  live boot with `plymouth.enable=0` removed and `plymouth.debug` added
  to the kernel command line: `journalctl -b -u plymouth-start`
  (or `/var/log/boot.log` from the initramfs), the output of
  `plymouth --debug --ping` and `plymouth-set-default-theme` inside the
  early console, and whether `/sys/class/drm/` shows a card before the
  splash should appear. Those logs decide between DRM renderer
  initialization (hardware/driver-specific), theme loading, and
  anything else. No speculative fix should precede them.
- The v0.1.x and 0.2.0 archives and ISOs are verified as build
  artifacts, exactly as described in their sessions' records — 0.2.0
  verified from its own released image, all the way to the os-release
  payload, the installed package versions, the DEP-11 catalog, the
  corrected metapackage relationships and the wordmark bytes; what
  remains unverified about them is physical runtime behavior, like
  everything else.
- The 0.2.0 runtime surfaces — the store's package transactions against
  a live PackageKit, a Flathub add through the system helper, Firefox
  opening from the dock and the global menu, Silver's palette on real
  displays — are verified as source and as build artifacts only.
  Compilation and publication are not runtime verification; those wait
  for the physical pass, with everything else.

## Infrastructure requirements

All configured and working. `APT_SIGNING_KEY` remains a secret of
`TitaniumOS/packaging` (used by the two green publication runs above);
GitHub Pages is enabled on `TitaniumOS/packaging` with the Actions
source; `WEBSITE_DEPLOY_TOKEN` is configured. The sessions' PAT is
supplied in-conversation when needed and used through a temporary
credential helper; no credentials exist in any repository or the
workspace snapshot.

## Known defects and outstanding work

- **Titanium 0.2.1 is the current release** — the App Store
  startup-crash correction, published as a normal APT update over 0.2.0
  and as the 0.2.1 ISO (see "Implementation status"). The archive
  serves it; the 0.2.0 release and its assets are untouched. The
  corrected store has not run on real hardware yet — the physical check
  (apt upgrade on an installed 0.2.0 system, then launch the store)
  remains.
- **titanium-store 0.1.2 is the current store package** — the
  description-conversion correction of the second SIGSEGV (see
  "Implementation status"), served by the archive as a normal APT update
  over both 0.2.0's and 0.2.1's store packages; the ISOs stand
  unchanged. The corrected store has still not run on the affected
  machine — the physical launch check remains the owner's. The Tilanux
  migration mandate this session also executes carries the distribution
  forward under a new identity; this repository and the TitaniumOS
  organization remain the historical record, untouched.
- The recovery machinery's own defects, found on the 0.2.0 builds and
  fixed, are recorded under "Implementation status": the store's
  `debian/rules` shebang, the artifact copy's source-name assumption
  (a source's binaries do not carry its name), the flat `restored/`
  layout the restore did not read, and `fingerprint.sh`'s `changed`
  decision treating an interrupted build's manifest as satisfying the
  archive. A no-change push after a green publication still skips
  every job, as designed.
- **The "branches: ain]" workflow defect does not exist** — it was a
  false finding, retired with evidence. This sandbox's output display
  rewrites the literal sequence `[m` out of command output, so
  `branches: [main]` *displays* as `branches: ain]`; the previous
  session read the workflows through that display and recorded a
  migration artifact that is not in any file. Verified by hex-dumping
  the branch line of every workflow (locally and through the GitHub
  contents API): all say `branches: [main]`, and pushes do trigger the
  per-repository Build workflows (for example `TitaniumOS/settings`
  run `46611251138`, event `push`, commit `4a1b5cf`, success). Any
  session that sees `[m`-shaped strings look wrong in command output
  must hex-encode before believing it.
- The rolling Pages archive holds one version per package by design;
  older versions live in the `packages-*` snapshot releases. At the
  current 78 MB there is ample headroom under the 1 GiB deployment
  limit; the workflow measures and enforces it on every publish.
- The website's download page honestly presents the pre-releases; when
  the owner has physically verified an installation, the page and the
  releases' pre-release flag should be revisited together.
- arm64: source stays portable; building and distributing it again is
  future work with its own verification.
- `xdg-desktop-portal-titanium` ships from 0.2.0 on: the metapackage
  depends on it and the ISO installs it with the desktop, closing the
  0.1.x gap where the archive built it but the image carried only the
  generic frontends. Its runtime behaviour on hardware is part of the
  physical verification everything else awaits.
- The `titanium-computer-use` agent server is packaged but its runtime
  behavior on a live desktop is unverified, like everything else
  physical.

## Resuming work

- The component repositories are the persistence. Every repository is
  pushed and clean at its published revision. Any repo a session modifies
  must be pushed before the session ends, or its work is lost with the
  sandbox.
- **The 0.2.1 publication is complete** (see "Implementation status"):
  every repository pushed (`store` through `e2d155f`, `packaging`
  through `50b31be`, this repository at its record update), the archive
  republished (snapshot `packages-20261201214427`, all seven jobs
  green), and `v0.2.1` released with its ISO and `SHA256SUMS`, verified
  from the image. A session that finds the archive anywhere else should
  re-check the GitHub state before acting.
- To build packages: push to `TitaniumOS/packaging` (or dispatch
  `Build packages`); the pipeline reuses everything fingerprint-identical,
  recovers a failure chain's finished packages from the runs' artifacts
  (whole sources only — anything partial rebuilds), and rebuilds the
  rest. `force_rebuild` rebuilds all. A no-change push after a green
  publication skips every job, as designed; the recovery machinery's
  own defects of this session (the artifact copy's name assumptions,
  the flat `restored/` the restore did not read, `fingerprint.sh`'s
  changed-decision trusting an interrupted run's manifest,
  `publish.sh`'s silent death on a nameless source) are fixed and
  recorded above. Note that any change to the packaging tree itself
  (`build.sh`, `libversion.sh`, `toolchain.sh`, `build-env.txt`,
  `versions`, the packaging templates) is an input to every package
  version and legitimately forces a full rebuild — batch packaging
  changes accordingly.
- The boot-experience correction is pushed, built and published
  (`plymouth-theme` 7596732, `packaging` 5720b36, `titanium` at its
  record update); the archive serves theme 1.1 and `v0.1.1` carries it.
- The archive signing key's private half exists only as the
  `APT_SIGNING_KEY` secret of `TitaniumOS/packaging`.
- To build packages: push to `TitaniumOS/packaging` (or dispatch
  `Build packages`); the pipeline reuses everything fingerprint-identical
  and rebuilds the rest. `force_rebuild` rebuilds all. Note that any
  change to the packaging tree itself (`build.sh`, `libversion.sh`,
  `toolchain.sh`, `build-env.txt`, `versions`, the packaging templates)
  is an input to every package version and legitimately forces a full
  rebuild — batch packaging changes accordingly.
- To cut a release: dispatch `Release ISO` of `TitaniumOS/titanium` with a
  version; it resolves the published archive (or the `repository_url`
  input), verifies the archive's release identity matches, builds
  `Titanium-<version>-amd64.iso`, and publishes it with `SHA256SUMS` to
  GitHub Releases. The current release is **0.2.1** (the App Store
  startup-crash correction — titanium-store 0.1.1, titanium-release
  1.2.1, the metapackage 1.2); the next release's number is the
  owner's to set.
- `repo.tar` exists at `/home/sync/repo.tar` (world-writable, snapshotted
  at session end); the previous session's note that no such mechanism
  exists was wrong, or the mechanism arrived since. Refreshing it after
  committing the outer repository is the supported workspace-snapshot
  mechanism; never store credentials or signing material in it.
- The outer sandbox repository (this workspace's parent) records the
  workspace-level state; `workspace/` itself is excluded from its Git
  tree by design, and the component repositories' remotes are the real
  persistence.
