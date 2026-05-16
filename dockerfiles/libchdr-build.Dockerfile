FROM debian:trixie
ARG LIBCHDR_VERSION=0.3.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    cmake \
    unzip \
    wget \
    && rm -rf /var/lib/apt/lists/*

RUN --mount=type=cache,target=/var/cache/downloads \
    wget -q -nc -P /var/cache/downloads \
        "https://codeload.github.com/rtissera/libchdr/zip/refs/tags/v${LIBCHDR_VERSION}" \
    && cp "/var/cache/downloads/v${LIBCHDR_VERSION}" /tmp/libchdr.zip

RUN cd /tmp \
    && unzip libchdr.zip \
    && cmake -S "libchdr-${LIBCHDR_VERSION}" -B libchdr-build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/opt/libchdr \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=OFF \
    && cmake --build libchdr-build -j"$(nproc)" \
    && cmake --install libchdr-build
