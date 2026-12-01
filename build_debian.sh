#!/bin/bash
# Builds the halloy .deb for one architecture from an upstream release tag.
#
# Upstream (squidowl/halloy) publishes an x86_64 Linux tarball, but it is
# built against glibc 2.43 and only runs on forky, sid, resolute and stonking.
# So the client is compiled here from the release tag, in Ubuntu 22.04
# (glibc 2.35), and the one binary runs on every Debian and Ubuntu suite.

halloy_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}

UPSTREAM_REPO="squidowl/halloy"

if [ -z "$halloy_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <halloy_version> <build_version> [architecture]"
    echo "Example: $0 2026.10 1 amd64"
    echo "Supported architectures: amd64 (the host's own: the build is native)"
    exit 1
fi

# Runtime dependencies, measured on the built binary. Linked (readelf -d):
# glibc, libgcc_s, ALSA, libxcb. Loaded at run time with dlopen() by winit and
# wgpu, so not in NEEDED: xkbcommon, X11, Xcursor, Xi, Wayland, EGL and Vulkan.
# libasound2t64 is the t64 rename (noble, trixie and later). xdg-utils opens
# links and files.
HALLOY_DEPENDS="libc6 (>= LIBC_FLOOR), libgcc-s1, libasound2t64 | libasound2, libxcb1, libxkbcommon0, libxkbcommon-x11-0, libx11-6, libx11-xcb1, libxcursor1, libxi6, libwayland-client0, libwayland-egl1, libegl1, libvulkan1, xdg-utils"

case "$ARCH" in
    amd64) ;;
    *)
        echo "❌ Unsupported architecture: $ARCH"
        echo "Supported architectures: amd64"
        exit 1
        ;;
esac

HOST_ARCH=$(dpkg --print-architecture 2>/dev/null || true)
if [ -z "$HOST_ARCH" ]; then
    case "$(uname -m)" in
        x86_64) HOST_ARCH=amd64 ;;
        aarch64) HOST_ARCH=arm64 ;;
        *) HOST_ARCH=$(uname -m) ;;
    esac
fi
if [ "$ARCH" != "$HOST_ARCH" ]; then
    echo "❌ $ARCH is compiled natively and this host is $HOST_ARCH"
    exit 1
fi

SRC_DIR="halloy-src"
rm -rf "$SRC_DIR"
mkdir -p "$SRC_DIR"
if ! wget -q "https://github.com/${UPSTREAM_REPO}/archive/refs/tags/${halloy_VERSION}.tar.gz" -O "$SRC_DIR.tar.gz"; then
    echo "❌ Failed to download upstream source at tag ${halloy_VERSION}"
    exit 1
fi
tar -xzf "$SRC_DIR.tar.gz" -C "$SRC_DIR" --strip-components=1
rm -f "$SRC_DIR.tar.gz"
for f in Cargo.toml Cargo.lock VERSION LICENSE \
         assets/linux/org.squidowl.halloy.desktop \
         assets/linux/org.squidowl.halloy.appdata.xml \
         assets/linux/icons/hicolor; do
    if [ ! -e "$SRC_DIR/$f" ]; then
        echo "❌ Unexpected source layout: $SRC_DIR/$f not found"
        exit 1
    fi
done

# halloy --version prints the VERSION file: make sure it is the tag we build
if [ "$(tr -d '[:space:]' < "$SRC_DIR/VERSION")" != "$halloy_VERSION" ]; then
    echo "❌ VERSION at tag ${halloy_VERSION} says '$(cat "$SRC_DIR/VERSION")'"
    exit 1
fi

# One package for every suite, versioned <ver>-<build>~griffo: the ~ keeps it
# below a distro's own build of the same version.
FULL_VERSION="$halloy_VERSION-${BUILD_VERSION}~griffo_${ARCH}"
echo "🚀 Building halloy $FULL_VERSION from ${UPSTREAM_REPO}@${halloy_VERSION}"

if ! docker build . -t "halloy-$ARCH" \
    --build-arg halloy_VERSION="$halloy_VERSION" \
    --build-arg BUILD_VERSION="$BUILD_VERSION" \
    --build-arg FULL_VERSION="$FULL_VERSION" \
    --build-arg ARCH="$ARCH" \
    --build-arg HALLOY_SRC="$SRC_DIR" \
    --build-arg HALLOY_DEPENDS="$HALLOY_DEPENDS"; then
    echo "❌ Failed to build Docker image for $ARCH"
    exit 1
fi

id="$(docker create "halloy-$ARCH")"
if ! docker cp "$id:/halloy_$FULL_VERSION.deb" - > "./halloy_$FULL_VERSION.deb"; then
    echo "❌ Failed to extract .deb package for $ARCH"
    exit 1
fi
docker rm "$id" >/dev/null || true

if ! tar -xf "./halloy_$FULL_VERSION.deb"; then
    echo "❌ Failed to extract .deb contents for $ARCH"
    exit 1
fi

rm -rf "$SRC_DIR"
echo "✅ Successfully built halloy_$FULL_VERSION.deb"
