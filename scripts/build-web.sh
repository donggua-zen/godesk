#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

# Builds the Flutter web client for the signal server to serve at "/":
#   godesk signal -flutter-web-dir "$PWD/.build/web" …
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:-$PWD/.build/web}"
base="${BASE_HREF:-/}"
flutter="${FLUTTER:-flutter}"
[ -x .build/toolchains/flutter/bin/flutter ] && [ -z "${FLUTTER:-}" ] && flutter="$PWD/.build/toolchains/flutter/bin/flutter"
cd apps/godesk
# Flutter is a Windows binary on Git Bash, so an MSYS path like /d/x is read
# as relative. Hand it a native path when cygpath is available.
output_win="$(cygpath -w "$output" 2>/dev/null || echo "$output")"
"$flutter" build web --release --csp --no-web-resources-cdn \
  --dart-define=GODESK_SAME_ORIGIN=true --base-href "$base" --output "$output_win"

# The icon tree shaker keeps fonts whole when no icon uses them. The app draws
# rounded symbols only. The CanvasKit symbol files are for debugging.
# The apps use system fonts, which a browser cannot read, so the web client gets
# two small Noto Sans SC weights. Flutter fetches the slices for rarer Chinese
# characters only when a page shows one.
root="$(cd ../.. && pwd)"
slices="$root/.build/web-font-slices"
mkdir -p "$slices"
py="${PYTHON:-python3}"
sdk="$("$flutter" --version --machine | $py -c 'import json,sys; print(json.load(sys.stdin)["flutterRoot"])')"
slices_win="$(cygpath -w "$slices" 2>/dev/null || echo "$slices")"
$py - "$output_win" "$slices_win" "$sdk" <<'PY'
import json, pathlib, re, shutil, subprocess, sys
slices, sdk = pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3])
root = pathlib.Path(sys.argv[1]); assets = root / 'assets'
unused = {'MaterialSymbolsOutlined.ttf', 'MaterialSymbolsSharp.ttf'}
manifest = assets / 'FontManifest.json'
fonts = json.loads(manifest.read_text(encoding='utf-8'))
kept = [f for f in fonts if not all(pathlib.PurePosixPath(x['asset']).name in unused for x in f['fonts'])]
assert any('MaterialSymbolsRounded' in f['family'] for f in kept)
folder = pathlib.PurePosixPath('packages/godesk_ui/assets/fonts')
(assets / folder).mkdir(parents=True, exist_ok=True)
text = {'family': 'GoDesk Web Sans', 'fonts': []}  # ORTextStyles.fontFamily
kept.append(text)
for name, weight in (('Regular', 400), ('SemiBold', 600)):
    asset = folder / f'NotoSansSC-{name}.ttf'
    shutil.copyfile(f'web_fonts/NotoSansSC-{name}.ttf', assets / asset)
    text['fonts'].append({'asset': str(asset), 'weight': weight})
manifest.write_text(json.dumps(kept), encoding='utf-8')

data = sdk / 'engine/src/flutter/lib/web_ui/lib/src/engine/font_fallback_data.dart'
paths = sorted(set(re.findall(r"'(notosanssc/[^']+)'", data.read_text(encoding='utf-8'))))
assert paths, 'no Noto Sans SC slices in this Flutter version'
missing = [p for p in paths if not (slices / p).is_file()]
try:
    if missing:
        lines = ''.join(f'url=https://fonts.gstatic.com/s/{p}\noutput={slices / p}.part\n' for p in missing)
        subprocess.run(['curl', '-fsS', '--retry', '3', '--create-dirs', '-Z', '--parallel-max', '12', '-K', '-'],
                       input=lines, text=True, check=True)
        for p in missing:
            (slices / f'{p}.part').rename(slices / p)
except Exception as exc:  # noqa: BLE001 - a missing slice only costs rare glyphs
    print(f'warning: font slices unavailable ({exc}); rare characters fall back to the bundled font',
          file=sys.stderr)
for p in paths:
    if not (slices / p).is_file():
        continue
    target = root / 'font-slices' / p
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(slices / p, target)
shutil.copyfile('assets/legal/Noto-Sans-SC.txt', root / 'font-slices/OFL.txt')
for path in assets.rglob('MaterialSymbols*.ttf'):
    if path.name in unused:
        path.unlink()
for path in root.rglob('*.js.symbols'):
    path.unlink()
PY
