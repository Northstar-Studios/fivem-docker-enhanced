FROM alpine:3

LABEL org.opencontainers.image.title="fivem-enhanced-docker" \
      org.opencontainers.image.description="FiveM for GTAV Enhanced (Cfx Server) + txAdmin, self-updating, persistent"

# The Cfx Server bundle ships its own musl + libs, but needs these on the host side
RUN apk add --no-cache curl xz tar ca-certificates tzdata libgcc libstdc++ su-exec bash

RUN addgroup -g 1001 -S fivem && \
    adduser  -u 1001 -S -G fivem -H -s /sbin/nologin fivem

ENV DATA_DIR=/data \
    TXADMIN_PORT=40120 \
    AUTO_UPDATE=true \
    CFX_SERVER_URL="" \
    DOCS_URL="https://docs.fivem.net/docs/server-download/" \
    FALLBACK_URL="https://downloads.cfx-services.net/prod/01a169c3-8f7c-7a53-8bf2-2f094c05e77a/cfx-server_linux_x64.tar.xz"

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

VOLUME ["/data"]
EXPOSE 30120/tcp 30120/udp 40120/tcp

ENTRYPOINT ["/entrypoint.sh"]
