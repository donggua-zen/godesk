#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

set -euo pipefail

# GoDesk Linux Host (X11) installer for the .tar.gz bundle.
# Usage:
#   ./install.sh [--user | --system] [--no-service]
#   ./install.sh --uninstall [--user | --system]

MODE="user"
UNINSTALL=0
ENABLE_SERVICE=1

while [ "$#" -gt 0 ]; do
  case "$1" in
    --user) MODE="user" ;;
    --system) MODE="system" ;;
    --uninstall) UNINSTALL=1 ;;
    --no-service) ENABLE_SERVICE=0 ;;
    -h|--help)
      echo "Usage: $0 [--user | --system] [--no-service] [--uninstall]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
  shift
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ "$MODE" = "system" ]; then
  BIN_DIR="/usr/local/bin"
  LIB_DIR="/usr/local/lib/godesk"
  DOC_DIR="/usr/local/share/doc/godesk-linux-host"
  UNIT_DIR="/usr/lib/systemd/user"
else
  BIN_DIR="${HOME}/.local/bin"
  LIB_DIR="${HOME}/.local/lib/godesk"
  DOC_DIR="${HOME}/.local/share/doc/godesk-linux-host"
  UNIT_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/systemd/user"
fi

UNIT_FILE="${UNIT_DIR}/godesk-host.service"

if [ "$UNINSTALL" -eq 1 ]; then
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now godesk-host.service >/dev/null 2>&1 || true
  fi
  rm -f "${BIN_DIR}/godesk" "${UNIT_FILE}"
  rm -rf "${LIB_DIR}" "${DOC_DIR}"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload >/dev/null 2>&1 || true
  fi
  echo "Uninstalled GoDesk Linux Host (${MODE} mode)."
  exit 0
fi

for req in "${SCRIPT_DIR}/bin/godesk" "${SCRIPT_DIR}/lib/godesk-linux-worker"; do
  if [ ! -f "$req" ]; then
    echo "Missing bundle file: $req" >&2
    exit 1
  fi
done

install -d "${BIN_DIR}" "${LIB_DIR}/ffmpeg/lib" "${DOC_DIR}" "${UNIT_DIR}"
install -m 0755 "${SCRIPT_DIR}/bin/godesk" "${BIN_DIR}/godesk"
install -m 0755 "${SCRIPT_DIR}/lib/godesk-linux-worker" "${LIB_DIR}/godesk-linux-worker"

if [ -d "${SCRIPT_DIR}/lib/ffmpeg/lib" ]; then
  cp -a "${SCRIPT_DIR}/lib/ffmpeg/lib/." "${LIB_DIR}/ffmpeg/lib/"
fi
if [ -d "${SCRIPT_DIR}/licenses" ]; then
  cp -a "${SCRIPT_DIR}/licenses" "${DOC_DIR}/"
fi
if [ -f "${SCRIPT_DIR}/THIRD_PARTY_LICENSES.txt" ]; then
  install -m 0644 "${SCRIPT_DIR}/THIRD_PARTY_LICENSES.txt" "${DOC_DIR}/THIRD_PARTY_LICENSES.txt"
fi

cat > "${UNIT_FILE}" <<EOF
[Unit]
Description=GoDesk Linux Host (X11)
After=graphical-session.target network-online.target
Wants=network-online.target

[Service]
Type=simple
Environment=GODESK_LINUX_WORKER=${LIB_DIR}/godesk-linux-worker
Environment=GODESK_FFMPEG_DIR=${LIB_DIR}/ffmpeg
ExecStart=${BIN_DIR}/godesk host run
Restart=on-failure
RestartSec=3

[Install]
WantedBy=graphical-session.target default.target
EOF
chmod 0644 "${UNIT_FILE}"

echo "Installed godesk to ${BIN_DIR}/godesk"
echo "Installed worker and FFmpeg libs to ${LIB_DIR}"
echo "Installed systemd user service to ${UNIT_FILE}"

if [ "$ENABLE_SERVICE" -eq 1 ] && [ "$MODE" = "user" ] && command -v systemctl >/dev/null 2>&1; then
  if systemctl --user daemon-reload >/dev/null 2>&1; then
    systemctl --user enable godesk-host.service >/dev/null 2>&1 || true
    echo "Enabled systemd user service: godesk-host.service"
  fi
fi

echo ""
echo "Next steps:"
echo "  1. Sign in:  ${BIN_DIR}/godesk host login -server <URL> -user <EMAIL>"
echo "  2. Probe:    ${BIN_DIR}/godesk host probe"
echo "  3. Start:    systemctl --user enable --now godesk-host.service"
