#!/bin/bash
set -euo pipefail

halloy_VERSION=${1:-}
BUILD_VERSION=${2:-}

UPSTREAM_REPO="squidowl/halloy"

if [ -z "$halloy_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <halloy_version> <build_version>"
    echo "Example: $0 2026.10 1"
    exit 1
fi

PACKAGE_NAME="halloy"
ORIG_TARBALL="${PACKAGE_NAME}_${halloy_VERSION}.orig.tar.gz"
BUILD_DIR="${PACKAGE_NAME}-${halloy_VERSION}"

echo "Creating the source package for halloy ${halloy_VERSION}-${BUILD_VERSION}..."

# A rebuild of a version already released here (a +N build bump) must ship
# the very same orig tarball: the pool holds one per upstream version and
# reprepro refuses a different one, and nothing guarantees the archive
# download is byte-identical next time. Reuse the earlier release's copy.
if [ ! -f "$ORIG_TARBALL" ]; then
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "https://github.com/dariogriffo/halloy-debian/releases/download/${halloy_VERSION}%2B${b}/${ORIG_TARBALL}" -O "$ORIG_TARBALL"; then
            echo "  Reusing $ORIG_TARBALL from release ${halloy_VERSION}+${b}"
            break
        fi
        rm -f "$ORIG_TARBALL"
    done
fi

# Otherwise the orig tarball is upstream's source at the release tag
if [ ! -f "$ORIG_TARBALL" ]; then
    echo "Downloading upstream source at tag ${halloy_VERSION}..."
    wget -q "https://github.com/${UPSTREAM_REPO}/archive/refs/tags/${halloy_VERSION}.tar.gz" -O "$ORIG_TARBALL"
    echo "  Downloaded $ORIG_TARBALL"
else
    echo "  Using existing $ORIG_TARBALL"
fi

build_source_package() {
    local FULL_VERSION="${halloy_VERSION}-${BUILD_VERSION}~griffo"
    local top

    echo "  Building source package ${FULL_VERSION}..."

    # GitHub archives extract as halloy-<tag>/; rename to BUILD_DIR
    # (the whole listing, not head -1: an early exit is SIGPIPE under pipefail)
    top=$(tar -tzf "$ORIG_TARBALL" | cut -d/ -f1 | sort -u)
    if [ -z "$top" ] || [ "$(printf '%s\n' "$top" | wc -l)" -ne 1 ]; then
        echo "❌ Unexpected orig tarball layout: top-level entries '${top}'"
        exit 1
    fi
    if [ "$top" != "$BUILD_DIR" ]; then
        rm -rf "$BUILD_DIR"
    fi
    rm -rf "$top"
    tar -xf "$ORIG_TARBALL"
    if [ "$top" != "$BUILD_DIR" ]; then
        mv "$top" "$BUILD_DIR"
    fi

    # Copy Debian packaging directory
    cp -r debian "$BUILD_DIR/"

    # Generate the changelog (overwrites placeholder)
    cat > "$BUILD_DIR/debian/changelog" << EOF2
halloy (${FULL_VERSION}) stable; urgency=medium

  * Compiled from ${UPSTREAM_REPO} tag ${halloy_VERSION}.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOF2

    # Build source package (.dsc + .debian.tar.xz); reuses existing .orig.tar.gz
    dpkg-source -b "$BUILD_DIR"

    rm -rf "$BUILD_DIR"
    echo "    ${FULL_VERSION}"
}

echo ""
# One source package for every suite, as with the binaries (see build_debian.sh).
build_source_package

echo ""
echo "Source packages created successfully!"
echo ""
echo "Generated files:"
ls -la "${PACKAGE_NAME}_"*.dsc "${PACKAGE_NAME}_"*.orig.tar.gz "${PACKAGE_NAME}_"*.debian.tar.xz 2>/dev/null || true
