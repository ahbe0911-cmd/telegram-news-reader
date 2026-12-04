#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
FONT_DIR="$ROOT_DIR/assets/fonts"
mkdir -p "$FONT_DIR"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl --fail --location --retry 3 'https://github.com/aminabedi68/Estedad/releases/download/8.5/Estedad-v8.5.zip' -o "$TMP/estedad.zip"
curl --fail --location --retry 3 'https://github.com/rastikerdar/vazirmatn/releases/download/v33.003/vazirmatn-v33.003.zip' -o "$TMP/vazirmatn.zip"
# Exact archives supplied by the user; no unverified fallback fonts.
printf '%s  %s\n' 'e780f2c9527e9d9f673b61f1e093c17d6e217c1e4be15a957bb287e13344728e' "$TMP/estedad.zip" '0a9afd41967e6f57096a56a181a23f81a2b999b62f1f2a4e4b26736580854fdb' "$TMP/vazirmatn.zip" | sha256sum --check
python3 - "$TMP" "$FONT_DIR" <<'PY'
from pathlib import Path
from zipfile import ZipFile
import sys
tmp, out = map(Path, sys.argv[1:])
def install(archive, paths):
    with ZipFile(tmp / archive) as z:
        for member, target in paths:
            data = z.read(member)
            if target.endswith('.ttf') and (len(data) < 20000 or data[:4] != b'\x00\x01\x00\x00'):
                raise SystemExit('Invalid TTF: ' + target)
            (out / target).write_bytes(data)
install('estedad.zip', [(f'Estedad-v8.5/Statics/ttf/Estedad-{w}.ttf', f'Estedad-{w}.ttf') for w in ('Medium','SemiBold','Bold')])
install('vazirmatn.zip', [(f'fonts/ttf/Vazirmatn-{w}.ttf', f'Vazirmatn-{w}.ttf') for w in ('Regular','Medium','SemiBold','Bold')] + [('OFL.txt','OFL-Vazirmatn.txt')])
if not (out / 'OFL-Estedad.txt').is_file():
    raise SystemExit('Missing Estedad OFL license')
PY
echo 'Verified Estedad 8.5 and Vazirmatn 33.003 fonts.'
