#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

# Builds the godesk helper (Go: WebRTC transport for remote sessions) into
# the app as Contents/MacOS/godesk. Without Go, copies .build/godesk-darwin
# from the repository if present.
set -e
REPO="$SRCROOT/../../.."
OUT="$TARGET_BUILD_DIR/$EXECUTABLE_FOLDER_PATH/godesk-agent"
# Build the separate socket-activated AWDL daemon alongside the transport.
AWDL="$TARGET_BUILD_DIR/$EXECUTABLE_FOLDER_PATH/cn.dingd.godesk.awdl"
mkdir -p "$(dirname "$AWDL")"
set --
for arch in ${ARCHS:-$(uname -m)}; do
  set -- "$@" -arch "$arch"
done
xcrun --sdk macosx clang "$@" -mmacosx-version-min="${MACOSX_DEPLOYMENT_TARGET:-12.0}" \
  -Os -Wall -Wextra -Werror "$SRCROOT/Runner/awdl_helper.c" -o "$AWDL"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$AWDL"

GO="$(command -v go || true)"
for candidate in /opt/homebrew/bin/go /usr/local/go/bin/go /usr/local/bin/go; do
  if [ -z "$GO" ] && [ -x "$candidate" ]; then GO="$candidate"; fi
done
mkdir -p "$(dirname "$OUT")"
if [ -n "$GO" ]; then
  parts=""
  services=""
  for arch in ${ARCHS:-arm64}; do
    goarch="$arch"
    [ "$arch" = "x86_64" ] && goarch="amd64"
    (cd "$REPO" && env -u http_proxy -u https_proxy -u all_proxy -u HTTP_PROXY -u HTTPS_PROXY -u ALL_PROXY \
      CGO_ENABLED=1 CC="$(xcrun --sdk macosx -f clang)" GOOS=darwin GOARCH="$goarch" "$GO" build -trimpath -ldflags="-s -w" \
      -o "$DERIVED_FILE_DIR/godesk-$arch" ./cmd/godesk)
    parts="$parts $DERIVED_FILE_DIR/godesk-$arch"
    (cd "$REPO" && env -u http_proxy -u https_proxy -u all_proxy -u HTTP_PROXY -u HTTPS_PROXY -u ALL_PROXY \
      CGO_ENABLED=1 CC="$(xcrun --sdk macosx -f clang)" GOOS=darwin GOARCH="$goarch" "$GO" build -trimpath -ldflags="-s -w" \
      -o "$DERIVED_FILE_DIR/godesk-pairing-$arch" ./cmd/godesk-pairing)
    services="$services $DERIVED_FILE_DIR/godesk-pairing-$arch"
  done
  lipo -create $parts -output "$OUT"
  # Xcode seals nested code before the final, pinned signing pass. Carry a
  # non-executable build resource until sign-macos can sign the helper itself.
  lipo -create $services -output "$DERIVED_FILE_DIR/godesk-pairing"
  resource="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/godesk-pairing.gz"
  mkdir -p "$(dirname "$resource")"
  /usr/bin/gzip -cn "$DERIVED_FILE_DIR/godesk-pairing" > "$resource"
  /bin/chmod 644 "$resource"
elif [ -f "$REPO/.build/godesk-darwin" ]; then
  cp "$REPO/.build/godesk-darwin" "$OUT"
else
  echo "warning: Go not found and no .build/godesk-darwin: remote sessions are unavailable"
  exit 0
fi
chmod 755 "$OUT"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$OUT"
