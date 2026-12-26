# Maintainer: WMDE <https://wmde.fun>
# Metapackage: pulls the whole WMDE environment in one `pacman -S wmde-desktop`.
# Grows as components land: wmde-files, wmde-config, inter-font.
# Also carries the system-wide pacman policy of WMDE: hooks that merge the .pacnew files
# the installer's edits cause and note updates that need a reboot (hooks/, lib/). They
# live here rather than in Settings because they must act on a `pacman -Syu` run from a
# terminal just the same.
pkgname=wmde-desktop
# Four numbers like every package of the stack: <COSMIC>.<WMDE release>.<version within
# the release>. This metapackage has a STATIC pkgver - no pkgver() function - so the fourth
# number is bumped by hand (back to 0 with a new release), and a depends-only change
# without it ships a package pacman considers identical to the installed one. That is
# exactly what happened once: the theme defaults left the old packages, the new dependency
# was never seen, and the desktop lost every appearance default it had.
# 1.10.2.1: rtkit below.
# 1.10.2.2: accountsservice below.
# 1.10.3.0: release 1.10.3.
# 1.11.0.0: release 1.11.0 (COSMIC 1.11).
# 1.11.1.0: release 1.11.1.
# 1.12.0.0: release 1.12.0 (COSMIC 1.12).
# 1.12.0.1: kernel-modules-hook, the .pacnew and reboot-required pacman hooks.
# 1.12.1.0: release 1.12.1.
# 1.12.2.0: release 1.12.2.
# 1.12.2.1: wmde-components below.
# 1.12.2.2: the polkit rule for mounting internal disks.
# 1.12.3.0: release 1.12.3.
# 1.12.3.1: vlc and xdg-terminal-exec below.
# 1.12.3.2: usb_modeswitch and modemmanager below.
# 1.12.3.3: the NetworkManager profile for mobile modems.
# 1.12.3.4: wmde-calc below.
# 1.12.3.5: modem mode and the port rule for the ZOWEE E3372-325 stick.
# 1.12.3.6: wmde-modemmanager-daemon below.
# 1.12.4.0: release 1.12.4.
# 1.12.5.0: release 1.12.5.
# 1.12.5.1: removal switches off the units the package had switched on.
# 1.12.5.2: an upgrade does not claim ModemManager, which Plasma brings in as well.
# 1.12.5.3: wmde-font-cjk below.
# 1.12.5.4: removal switches off ModemManager that only WMDE needed.
pkgver=1.12.5.4
pkgrel=1
pkgdesc="WMDE desktop metapackage: installs the full WMDE environment"
arch=('any')
url="https://wmde.fun"
license=('GPL-3.0-only')
# qt6ct: Qt6 and KDE applications pick up the WMDE palette through it - start-wmde exports
# QT_QPA_PLATFORMTHEME=qt5ct, a plugin key qt6ct also answers to, and wmde-settings-daemon
# writes the palette into ~/.config/qt6ct. Without the plugin nothing reads it.
# wmde-sysinfo was absorbed by wmde-settings (Hardware sub-page); wmde-settings
# replaces it, so pacman removes the old package on upgrade.
# wmde-themes is mandatory, not cosmetic: it carries every default that decides how the
# desktop looks. Without it the stack falls back to the values compiled into libcosmic,
# which are upstream COSMIC's and drift on every merge.
# The four font packages cover the fallback list hardcoded in cosmic-text
# (src/font/fallback/unix.rs): noto-fonts gives Noto Sans, Noto Sans Mono and Noto Sans
# Symbols, noto-fonts-emoji gives Noto Color Emoji, ttf-dejavu gives DejaVu Sans and DejaVu
# Sans Mono, gnu-free-fonts gives FreeSans and FreeMono. They are mandatory, not cosmetic:
# a family that is missing does NOT degrade to a missing glyph, it makes cosmic-text walk
# the ENTIRE font database, uncached, once per character. Measured on a VM where six of the
# nine families did not resolve: 11607 such walks in one wmde-files run, 12 s of CPU and
# 155 MB of RSS on top of a 45 MB baseline.
# wmde-font-cjk is outside that list: one 5 MB font that has Chinese, Japanese and Korean, so
# that they are not empty boxes. noto-fonts-cjk takes about 300 MB, and wins when installed.
# Vulkan is the ONLY backend compiled into the renderer: iced_wgpu's default feature is
# wgpu/vulkan (forks/libcosmic/iced/wgpu/Cargo.toml), there is no GL or software backend to
# fall back on inside wgpu. vulkan-icd-loader carries libvulkan.so.1 and vulkan-driver is the
# virtual package every real ICD provides - pacman asks which one on install.
# Neither can be detected automatically: ash dlopens libvulkan.so.1 through libloading, so it
# never appears in ldd and makepkg's dependency scan cannot see it. Without them the whole
# stack falls to the tiny-skia software renderer - it still draws, but every process pays for
# it in CPU. A software ICD (vulkan-swrast) satisfies vulkan-driver yet buys nothing: the
# compositor rejects llvmpipe/lavapipe adapters on purpose and goes to tiny-skia anyway
# (is_rejected_software_adapter in iced/wgpu/src/window/compositor.rs).
# power-profiles-daemon: the power profiles (power saver, balanced, performance) that the
# Power mode section of the settings and the battery applet switch; without it the
# settings say "Backend not found" and the applet's profile rows do nothing. It is D-Bus
# activated, nothing has to enable it. tlp conflicts with it: whoever picks tlp drops
# this metapackage, the components stay.
# wmde-edit: the notepad. wmde-session's mimeapps list assigns it plain text, configs,
# scripts and source code; it is in the Start menu, not pinned to the panel.
# wmde-calc: the calculator; nothing else in the stack does arithmetic.
# rtkit: real-time priority for PipeWire, which runs without it but then crackles under
# load. Policy for the whole desktop, so here and not in a component.
# accountsservice: org.freedesktop.Accounts, the user's display name and avatar. The Start
# menu footer shows the user from it (without the daemon the footer is empty), and the
# Users and Region & Language pages of the settings read and write accounts through it.
# D-Bus activated, nothing has to enable it.
# kernel-modules-hook: keeps the running kernel's modules on disk after a kernel upgrade,
# so a USB stick or any device whose driver is not loaded yet still works until the
# reboot. Its cleanup service ships disabled; wmde-desktop.install enables it.
# wmde-components: the descriptions of the optional components (.ron files only). The
# Optional components page of the settings and the VPN plugin install buttons read them;
# without the package the page is empty and every install button fails. The
# wmde-component-* metapackages themselves stay on demand.
# vlc: the default player, wmde-session's mimeapps list assigns it video and audio. Arch
# splits its plugins: vlc alone opens a window but plays next to nothing. ffmpeg decodes
# (h264, h265, aac and the rest), ass and freetype draw subtitles, pulse is the sound
# output; vlc-plugins-base (mkv, av1, vpx, opus, flac, mp3, MPRIS) comes in through them.
# vlc-plugins-all would add another 97 MiB for discs, network shares, encoders and
# visualizations: that is wmde-component-vlc.
# xdg-terminal-exec: starts the user's terminal for everything outside the stack. GLib tries
# it first for launchers with Terminal=true, and its own list has no wmde-term.
# usb_modeswitch: a USB modem first shows up as a CD-ROM with drivers on it; the udev rule of
# this package turns it into a modem or a network card. Nothing has to enable it.
# modemmanager: drives the modems that take AT, QMI or MBIM commands, USB sticks and the ones
# built into laptops: connection through NetworkManager, SMS, USSD, signal. Its service ships
# disabled; wmde-desktop.install enables it.
# wmde-modemmanager-daemon: the same daemon with fixes for the USSD and SMS of Huawei modems,
# run in place of the stock one, which stays installed as the fallback.
depends=('wmde-session' 'wmde-files' 'wmde-term' 'wmde-edit' 'wmde-settings' 'wmde-themes'
         'wmde-calc' 'qt6ct'
         'noto-fonts' 'noto-fonts-emoji' 'ttf-dejavu' 'gnu-free-fonts'
         'wmde-font-cjk'
         'vulkan-icd-loader' 'vulkan-driver' 'power-profiles-daemon' 'rtkit'
         'accountsservice' 'kernel-modules-hook' 'wmde-components'
         'vlc' 'vlc-plugin-ffmpeg' 'vlc-plugin-ass' 'vlc-plugin-freetype' 'vlc-plugin-pulse'
         'xdg-terminal-exec' 'usb_modeswitch' 'modemmanager'
         'wmde-modemmanager-daemon')
# TODO (as they land): 'wmde-config' 'inter-font'
makedepends=('git')
install="$pkgname.install"
source=("$pkgname::git+https://github.com/Lin-WMDE/wmde-desktop.git#branch=master")
sha256sums=('SKIP')

package() {
  cd "$srcdir/$pkgname"
  install -Dm644 -t "$pkgdir/usr/share/libalpm/hooks" \
    hooks/90-wmde-pacnew.hook hooks/95-wmde-reboot-required.hook
  install -Dm755 -t "$pkgdir/usr/lib/wmde" lib/pacnew-merge lib/reboot-required
  install -Dm644 -t "$pkgdir/usr/share/polkit-1/rules.d" polkit/50-wmde-udisks-mount.rules
  # 600: NetworkManager refuses a profile that others can read.
  install -Dm600 -t "$pkgdir/usr/lib/NetworkManager/system-connections" \
    networkmanager/wmde-mobile.nmconnection
  install -Dm644 -t "$pkgdir/usr/share/usb_modeswitch" 'usb_modeswitch/12d1:1f01:uMa=Mobile'
  install -Dm644 -t "$pkgdir/usr/lib/udev/rules.d" udev/78-wmde-modem.rules
}
