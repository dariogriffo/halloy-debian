# Compiled on Ubuntu 22.04, the oldest suite served (glibc 2.35), so the one
# binary runs on every Debian and Ubuntu suite. Upstream's own Linux tarball
# needs glibc 2.43.
FROM ubuntu:22.04 AS build

ARG DEBIAN_FRONTEND=noninteractive
# Upstream's .github/linux-deps.txt
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential pkg-config \
       libdbus-1-dev libudev-dev libxkbcommon-dev libfontconfig1-dev \
       libasound2-dev libx11-xcb-dev curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Edition 2024 needs Rust 1.85 or newer, which jammy's and bookworm's rustc are not
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal --default-toolchain stable
ENV PATH=/root/.cargo/bin:$PATH

ARG HALLOY_SRC
COPY ${HALLOY_SRC} /src
WORKDIR /src
# The packaging profile is what upstream ships (release + fat LTO)
RUN cargo build --locked --profile packaging \
    && strip target/packaging/halloy \
    && ./target/packaging/halloy --version

# LIBC_FLOOR: the newest GLIBC_ symbol version the binary references
RUN objdump -T target/packaging/halloy | grep -o 'GLIBC_[0-9.]*' | sed 's/GLIBC_//' \
    | sort -uV | tail -1 > /libc_floor && cat /libc_floor

FROM ubuntu:22.04

ARG halloy_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG HALLOY_SRC
ARG HALLOY_DEPENDS

RUN mkdir -p /output/DEBIAN /output/usr/bin /output/usr/share/doc/halloy \
    /output/usr/share/applications /output/usr/share/metainfo /output/usr/share/icons

COPY --from=build /src/target/packaging/halloy /output/usr/bin/halloy
COPY --from=build /libc_floor /libc_floor
COPY ${HALLOY_SRC}/assets/linux/org.squidowl.halloy.desktop /output/usr/share/applications/
COPY ${HALLOY_SRC}/assets/linux/org.squidowl.halloy.appdata.xml /output/usr/share/metainfo/
COPY ${HALLOY_SRC}/assets/linux/icons/hicolor /output/usr/share/icons/hicolor

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/halloy/
COPY output/changelog.Debian /output/usr/share/doc/halloy/
COPY output/README.md /output/usr/share/doc/halloy/

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/halloy/changelog.Debian
RUN sed -i "s/halloy_VERSION/$halloy_VERSION/" /output/usr/share/doc/halloy/changelog.Debian
RUN sed -i "s/halloy_VERSION/$halloy_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control
RUN sed -i "s/HALLOY_DEPENDS/$HALLOY_DEPENDS/" /output/DEBIAN/control
RUN sed -i "s/LIBC_FLOOR/$(cat /libc_floor)/" /output/DEBIAN/control

# Normalise modes: COPY keeps the build host's (a 002 umask makes files group-writable)
RUN chmod -R u=rwX,go=rX /output && chmod 755 /output/usr/bin/halloy /output/DEBIAN/postinst

RUN dpkg-deb -Zxz --build /output /halloy_${FULL_VERSION}.deb
