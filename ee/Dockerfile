FROM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf AS base
RUN apk add --no-cache ca-certificates tzdata python3 libstdc++ libgcc \
    qt6-qtbase qt6-qtbase-sqlite openssl zlib

FROM base AS build
RUN apk add --no-cache build-base cmake boost-dev openssl-dev zlib-dev git \
    samurai qt6-qttools-dev qt6-qtbase-private-dev qt6-qtbase-dev curl pkgconf
WORKDIR /src
ARG JOBS
RUN case "$JOBS" in ''|*[!0-9]*|0*) echo 'Pass a positive JOBS build argument' >&2; exit 2 ;; esac
# Use the fixed upstream release asset, including its bundled dependencies.
RUN curl -fsSL --retry 3 'https://github.com/arvidn/libtorrent/releases/download/v2.1.3/libtorrent-rasterbar-2.1.3.tar.gz' -o lt.tar.gz \
 && echo 'de05681acc564651211b4351af7d633a7a225587f0604611d657729dec299ae6  lt.tar.gz' | sha256sum -c - \
 && mkdir lt && tar xzf lt.tar.gz -C lt --strip-components=1 \
 && printf 'libtorrent 2.1.3\n' > sources.txt && sha256sum lt.tar.gz >> sources.txt
RUN --network=none cmake -S lt -B lt-build -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_CXX_STANDARD=17 \
    -DBUILD_SHARED_LIBS=ON -Dwebtorrent=ON \
 && cmake --build lt-build --parallel "$JOBS" && cmake --install lt-build --strip \
 && test "$(pkg-config --modversion libtorrent-rasterbar)" = 2.1.3 \
 && test -f /usr/lib/libtorrent-rasterbar.so.2.1.3
# The packaging branch supplies no C++ sources or patches.
RUN set -eu; \
    commit=07dd446f6a654187c5e24f6156bc934b4c6b8110; \
    git init -q ee; \
    git -C ee fetch --no-tags --no-recurse-submodules --depth=1 \
        https://github.com/c0re100/qBittorrent-Enhanced-Edition.git "$commit"; \
    git -C ee checkout -q --detach FETCH_HEAD; \
    test "$(git -C ee rev-parse HEAD)" = "$commit"; \
    test "$(git -C ee rev-parse HEAD^{tree})" = 290bf9b7a592d7efea44cf12c9ddccdde6ed0d61; \
    test -z "$(git -C ee status --porcelain)"; \
    printf 'EE %s\n' "$commit" >> sources.txt; rm -rf ee/.git
RUN --network=none cmake -S ee -B ee-build -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr -DGUI=OFF -DWEBUI=ON -DSTACKTRACE=OFF -DSYSTEMD=OFF \
 && cmake --build ee-build --parallel "$JOBS" && cmake --install ee-build --strip \
 && apk info -v | sort > build-packages.txt
RUN set -eu; mkdir -p notices/ee notices/lt; \
    cp ee/COPYING* ee/AUTHORS ee/src/base/3rdparty/lua/include/lua/lua.h \
      ee/src/base/3rdparty/luabridge/LuaBridge/LuaBridge.h notices/ee/; \
    cd lt; cp LICENSE COPYING ../notices/lt/; \
    for dep in try_signal libdatachannel libdatachannel/deps/libjuice libdatachannel/deps/plog libdatachannel/deps/usrsctp; do \
      mkdir -p "../notices/lt/$dep"; cp "deps/$dep"/LICENSE* "../notices/lt/$dep/"; \
    done

FROM base
LABEL org.opencontainers.image.title="qBittorrent Enhanced Edition (nox)" \
      org.opencontainers.image.version="5.3.1.10-lt2.1.3" \
      org.opencontainers.image.upstream="https://github.com/c0re100/qBittorrent-Enhanced-Edition/tree/07dd446f6a654187c5e24f6156bc934b4c6b8110"
COPY --from=build /usr/lib/libtorrent-rasterbar.so.2.1.3 /usr/lib/
COPY --from=build /usr/bin/qbittorrent-nox /usr/bin/
COPY --from=build /src/notices/ /usr/share/licenses/qbee/
COPY --from=build /src/build-packages.txt /src/sources.txt /usr/share/miousite/
COPY --chmod=0644 Dockerfile /usr/share/miousite/Dockerfile
COPY --chmod=0755 entrypoint.sh /usr/local/bin/start-ee
RUN ln -s libtorrent-rasterbar.so.2.1.3 /usr/lib/libtorrent-rasterbar.so.2.1 \
 && mkdir -p /config /Downloads && chown 1000:1000 /config /Downloads \
 && apk info -v | sort > /usr/share/miousite/runtime-packages.txt
ENV HOME=/config TZ=UTC UMASK=022
USER 1000:1000
ENTRYPOINT ["/usr/local/bin/start-ee"]
