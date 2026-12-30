# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

FROM golang:1.26-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
ARG GODESK_VERSION=""
COPY cmd ./cmd
COPY internal ./internal
COPY apps/godesk/pubspec.yaml ./apps/godesk/pubspec.yaml
RUN ver="${GODESK_VERSION:-$(awk '/^version:/{split($2,v,"+"); print v[1]}' apps/godesk/pubspec.yaml)}" && \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -X main.buildVersion=${ver}" -o /godesk ./cmd/godesk
FROM alpine:3.23
RUN apk add --no-cache ca-certificates
RUN install -d -m 0700 -o 65532 -g 65532 /var/lib/godesk/accounts
COPY --from=build /godesk /usr/local/bin/godesk
USER 65532:65532
ENTRYPOINT ["/usr/local/bin/godesk"]
