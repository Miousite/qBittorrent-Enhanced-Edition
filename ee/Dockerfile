ARG EE_TAG=release-5.3.1.10
ARG LT_VERSION=2.1.3
FROM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf AS base
RUN apk add --no-cache ca-certificates tzdata python3 libstdc++ libgcc \
    qt6-qtbase qt6-qtbase-sqlite openssl zlib

FROM base AS build
RUN apk add --no-cache build-base cmake boost-dev openssl-dev zlib-dev git \
    samurai qt6-qttranslations qt6-qttools-dev qt6-qtbase-private-dev qt6-qtbase-dev curl jq pkgconf
WORKDIR /src
ARG JOBS
RUN case "$JOBS" in ''|*[!0-9]*|0*) echo 'Pass a positive JOBS build argument' >&2; exit 2 ;; esac
ARG LT_VERSION
RUN set -eu; \
    printf '%s\n' "$LT_VERSION" | grep -Eq '^2[.]1[.][0-9]+$'; \
    file="libtorrent-rasterbar-${LT_VERSION}.tar.gz"; \
    if [ "$LT_VERSION" = 2.1.3 ]; then \
      hash=de05681acc564651211b4351af7d633a7a225587f0604611d657729dec299ae6; \
    else \
      curl -fsSL --retry 3 "https://api.github.com/repos/arvidn/libtorrent/releases/tags/v$LT_VERSION" -o lt.json; \
      hash=$(jq -er --arg file "$file" '.assets[] | select(.name==$file) | .digest | select(test("^sha256:[0-9a-f]{64}$")) | ltrimstr("sha256:")' lt.json); \
    fi; \
    curl -fsSL --retry 3 "https://github.com/arvidn/libtorrent/releases/download/v$LT_VERSION/$file" -o lt.tar.gz; \
    echo "$hash  lt.tar.gz" | sha256sum -c -; \
    mkdir lt; tar xzf lt.tar.gz -C lt --strip-components=1; \
    printf 'libtorrent %s\n' "$LT_VERSION" > sources.txt; sha256sum lt.tar.gz >> sources.txt
RUN --network=none cmake -S lt -B lt-build -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_CXX_STANDARD=17 \
    -DBUILD_SHARED_LIBS=ON -Dwebtorrent=ON \
 && cmake --build lt-build --parallel "$JOBS" && cmake --install lt-build --strip \
 && test "$(pkg-config --modversion libtorrent-rasterbar)" = "$LT_VERSION" \
 && test -f "/usr/lib/libtorrent-rasterbar.so.$LT_VERSION"
ARG EE_TAG
RUN set -eu; \
    printf '%s\n' "$EE_TAG" | grep -Eq '^release-[0-9]+([.][0-9]+){3}$'; \
    git init -q ee; \
    git -C ee fetch --no-tags --no-recurse-submodules --depth=1 \
        https://github.com/c0re100/qBittorrent-Enhanced-Edition.git "refs/tags/$EE_TAG"; \
    git -C ee checkout -q --detach FETCH_HEAD; \
    commit=$(git -C ee rev-parse HEAD); \
    test -z "$(git -C ee status --porcelain)"; \
    printf 'EE %s %s\n' "$EE_TAG" "$commit" >> sources.txt; rm -rf ee/.git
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
ARG EE_TAG
ARG LT_VERSION
LABEL org.opencontainers.image.title="qBittorrent Enhanced Edition (nox)" \
      org.opencontainers.image.version="${EE_TAG}-lt${LT_VERSION}" \
      org.opencontainers.image.upstream="https://github.com/c0re100/qBittorrent-Enhanced-Edition/tree/${EE_TAG}"
COPY --from=build /usr/lib/libtorrent-rasterbar.so.${LT_VERSION} /usr/lib/
COPY --from=build /usr/bin/qbittorrent-nox /usr/bin/
COPY --from=build /usr/share/qt6/translations/qtbase_zh_CN.qm /usr/share/qt6/translations/
COPY --from=build /src/notices/ /usr/share/licenses/qbee/
COPY --from=build /src/build-packages.txt /src/sources.txt /usr/share/miousite/
COPY --chmod=0644 Dockerfile /usr/share/miousite/Dockerfile
COPY --chmod=0755 entrypoint.sh /usr/local/bin/start-ee
RUN ln -s libtorrent-rasterbar.so.${LT_VERSION} /usr/lib/libtorrent-rasterbar.so.2.1 \
 && mkdir -p /config /Downloads && chown 1000:1000 /config /Downloads \
 && apk info -v | sort > /usr/share/miousite/runtime-packages.txt
ENV HOME=/config TZ=UTC UMASK=022
USER 1000:1000
ENTRYPOINT ["/usr/local/bin/start-ee"]
