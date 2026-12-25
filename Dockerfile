# PocketOne on Railway — https://pocketone.dev
# Downloads the official release binary, checks it against the release's checksums.txt,
# and runs it with all app data on one volume mounted at /pb.

FROM alpine:3.22

# Bump this to upgrade (release tags are vX.Y.Z; the version here has no "v").
ARG POCKETONE_VERSION=0.0.1-alpha.17
ARG TARGETARCH=amd64

# curl and jq stay in the image: entrypoint.sh uses them to apply settings from Railway variables.
RUN apk add --no-cache ca-certificates tzdata curl jq \
 && apk add --no-cache --virtual .fetch unzip wget \
 && cd /tmp \
 && FILE="pocketone_${POCKETONE_VERSION}_linux_${TARGETARCH}.zip" \
 && BASE="https://github.com/pocketonehq/pocketone/releases/download/v${POCKETONE_VERSION}" \
 && wget -q "${BASE}/${FILE}" \
 && wget -q "${BASE}/checksums.txt" \
 && grep " ${FILE}\$" checksums.txt | sha256sum -c - \
 && unzip -q "${FILE}" pocketone -d /usr/local/bin \
 && chmod +x /usr/local/bin/pocketone \
 && rm -rf /tmp/* \
 && apk del .fetch

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# The volume: pb_data plus pb_hooks, pb_migrations, pb_pages and pb_public beside it,
# which is where `pocketone deploy` puts your code.
WORKDIR /pb
EXPOSE 8090

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
