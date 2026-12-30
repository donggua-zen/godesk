#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

# Ubuntu x86_64. Build the same worker and CLI as the headless distribution.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
[[ $(uname -sm) == 'Linux x86_64' ]] || { echo 'Requires amd64 Linux' >&2; exit 1; }
export GODESK_FFMPEG_DIR="${FFMPEG_DIR:-$root/.build/linux-ffmpeg/out}"
sdk=$GODESK_FFMPEG_DIR
out=${OUT_DIR:-$root/.build/linux-app-dist}
version=${VERSION:-$(awk '/^version:/{split($2,v,"+"); print v[1]}' apps/godesk/pubspec.yaml)}
[[ $version =~ ^[0-9]+(\.[0-9]+)+$ ]]
name="godesk-$version-linux-amd64"
work="$out/work"
mkdir -p "$work"
command -v dpkg-deb >/dev/null
command -v ldd >/dev/null
# A previous encoder-only SDK cannot receive the viewer stream.
python3 - "$sdk/lib" <<'PY'
import ctypes as c,sys
lib=c.CDLL(sys.argv[1]+'/libavcodec.so')
for name in ('avcodec_license','avcodec_configuration'):
    fn=getattr(lib,name)
    fn.restype=c.c_char_p
    info=fn().decode()
    print(info)
    if 'license' in name and not info.startswith('LGPL'): sys.exit('Non-LGPL FFmpeg')
    if '--enable-gpl' in info or '--enable-nonfree' in info: sys.exit('Invalid configuration')
if not lib.avcodec_find_decoder_by_name(b'h264'): sys.exit('Rebuild SDK for H.264 decode')
PY
FFMPEG_DIR="$sdk" OUT_DIR="$work/host" BUILD_ONLY=1 SKIP_BUILD=0 bash scripts/package-linux-host.sh
(
  cd apps/godesk
  flutter pub get
  flutter build linux --release --no-pub
)
deb="$work/deb"
rm -rf "$deb"
stage="$deb/opt/godesk"
mkdir -p "$stage/ffmpeg/lib" "$stage/licenses" "$deb/DEBIAN" "$deb/usr/share/applications" \
  "$deb/usr/share/icons/hicolor/512x512/apps" "$deb/usr/lib/systemd/user"
cp -a apps/godesk/build/linux/x64/release/bundle/. "$stage/"
install -m755 "$work/host/work/"{godesk,godesk-linux-worker} "$stage/"
mv "$stage/godesk" "$stage/godesk-agent"
cp -a "$sdk/lib/." "$stage/ffmpeg/lib/"
cp -a "$sdk/licenses/." "$stage/licenses/"
cp deploy/linux/THIRD_PARTY_LICENSES.txt "$stage/licenses/"
cp deploy/linux/godesk-desktop.service "$stage/"
cp deploy/linux/godesk-desktop.service "$deb/usr/lib/systemd/user/"
cp deploy/linux/org.godesk.desktop.desktop "$deb/usr/share/applications/"
cp "$stage/data/godesk.png" "$deb/usr/share/icons/hicolor/512x512/apps/org.godesk.desktop.png"
audit="$out/ldd.txt"
: > "$audit"
for file in "$stage/GoDesk" "$stage/godesk-linux-worker" "$stage"/{lib,ffmpeg/lib}/*.so*; do
  [[ ! -L $file ]] || continue
  echo "$file" >> "$audit"
  env -u LD_LIBRARY_PATH ldd "$file" >> "$audit"
done
if grep -Ei 'not found|lib(x264|x265|xvidcore|postproc|vidstab|rubberband|davs2|uavs3d|zimg)\.' "$audit"; then
  echo 'Dependency audit failed' >&2; exit 1
fi
for lib in avcodec avutil swscale; do
  grep -F "lib$lib.so" "$audit" | grep -vF "$stage/ffmpeg/lib/" && { echo 'Unexpected FFmpeg library' >&2; exit 1; }
  grep -F "lib$lib.so" "$audit" >/dev/null
done
cat > "$deb/DEBIAN/control" <<META
Package: godesk-desktop
Version: $version
Architecture: amd64
Maintainer: GoDesk <maintainers@godesk.local>
Section: net
Priority: optional
Depends: libgtk-3-0, libstdc++6, libepoxy0, libva2, libva-drm2, libdrm2, libopus0, libpulse0, pipewire-bin, libx11-6, libxext6, libxdamage1, libxrandr2, libxtst6, libxfixes3, zlib1g
Recommends: fonts-noto-cjk
Description: GoDesk desktop viewer and host for Ubuntu X11
META
dpkg-deb --root-owner-group --build "$deb" "$out/$name.deb"
tar -C "$deb/opt" -czf "$out/$name.tar.gz" godesk
(cd "$out" && sha256sum "$name.deb" "$name.tar.gz" > SHA256SUMS && sha256sum -c SHA256SUMS)
