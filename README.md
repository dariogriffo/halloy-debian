<h1>
   <p align="center">
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/halloy-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104"></a>
     <a href="https://halloy.chat/"><img src="https://github.com/dariogriffo/halloy-debian/blob/main/halloy-logo.png" alt="Halloy Logo" width="104"></a>
     <br>Halloy for Debian
   </p>
</h1>
<p align="center">
 A modern IRC client with a native GUI, written in Rust.
</p>

![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/halloy-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/halloy-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/halloy-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/halloy-debian)

# Halloy for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [Halloy](https://github.com/squidowl/halloy),
hosted at [deb.griffo.io](https://deb.griffo.io)

Halloy is an open-source IRC client built with the Iced GUI toolkit: multiple
servers, split panes and pop-out windows, a rich IRCv3 feature set (SASL,
chathistory, message tags, typing notifications), DCC file transfers,
highlights, desktop notifications and themes. The command is `halloy`; it
runs on X11 and Wayland.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions

Upstream publishes Linux builds for x86_64 only; arm64, i386, armhf and
riscv64 are not available.

## Why it is compiled here

Upstream's Linux tarball is built against glibc 2.43, so it only starts on
Debian Forky/Sid and Ubuntu 26.04 or newer. This repository compiles each
upstream release tag itself, in Ubuntu 22.04 (glibc 2.35), with the current
stable Rust, upstream's `Cargo.lock` and upstream's `packaging` profile
(release with fat LTO). The one binary runs on every suite above.

One package per architecture is built and shared by every suite
(`halloy_<version>-<build>~griffo_amd64.deb`), plus one source package.
It installs the desktop entry, the AppStream metadata and the icons, so
Halloy shows up in your application menu and handles `irc://` and
`ircs://` links.

Halloy can tell you when a new release is out (`check_for_update_on_launch`);
it never updates itself, updates come through apt. Server passwords can be
kept in a Secret Service keyring (`password_keyring`), which a desktop session
provides; `gnome-keyring` is suggested for sessions without one.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the Halloy source code, see
[halloy](https://github.com/squidowl/halloy).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-halloy-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-halloy-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/halloy-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y halloy
```

### Manual Installation

1. Download the .deb package from
   the [Releases](https://github.com/dariogriffo/halloy-debian/releases) page.
2. Install it with apt, so the dependencies are pulled in:

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

The build is native and needs Docker: on an amd64 host it builds amd64.

```sh
./build.sh <halloy_version> <build_version> <architecture>
# Example: ./build.sh 2026.10 1 amd64
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Compiled for every supported suite (glibc 2.35 floor)

## Disclaimer

- This repo is not open for issues related to Halloy. This repo is only for _unofficial_ Debian packaging.
