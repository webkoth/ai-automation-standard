#!/bin/bash
# Сборка PDF из print-HTML в два прохода: первый — узнать номера страниц разделов,
# второй — вставить их в содержание. Рендер — headless Chrome, страницы читает pdftotext.
# Chrome запускается в фоне: ждём, пока PDF появится и перестанет расти, затем закрываем
# процесс сами — новый headless иногда не завершается после записи файла.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="${SRC:-$DIR/gid-vladelca-v1.2.print.html}"
TMP_HTML="$DIR/_pass2.html"
PASS1="$DIR/_pass1.pdf"
OUT="${1:-$DIR/out.pdf}"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

render() { # $1 = html, $2 = pdf
  rm -f "$2"
  "$CHROME" --headless=new --disable-gpu --disable-extensions --no-first-run --no-default-browser-check \
    --user-data-dir="$DIR/_chrome-profile" \
    --no-pdf-header-footer --generate-pdf-document-outline \
    --print-to-pdf="$2" "file://$1" >/dev/null 2>&1 &
  local pid=$!
  local last=-1 stable=0 waited=0
  while [ $waited -lt 90 ]; do
    sleep 1; waited=$((waited+1))
    if [ -s "$2" ]; then
      local size; size=$(stat -f %z "$2")
      if [ "$size" = "$last" ]; then stable=$((stable+1)); else stable=0; fi
      last=$size
      [ $stable -ge 2 ] && break
    fi
    kill -0 $pid 2>/dev/null || break
  done
  kill $pid 2>/dev/null || true
  wait $pid 2>/dev/null || true
  [ -s "$2" ] || { echo "render failed: $2" >&2; exit 1; }
}

render "$SRC" "$PASS1"

python3 - "$PASS1" "$SRC" "$TMP_HTML" <<'PY'
import re, subprocess, sys
pdf, src, out = sys.argv[1:4]
text = subprocess.run(["pdftotext", "-layout", pdf, "-"], capture_output=True, text=True).stdout
pages = text.split("\f")
def norm(s): return re.sub(r"\s+", " ", s).strip()
pages_n = [norm(p) for p in pages]
targets = {
  "P1": "Что такое внедрение ИИ на самом деле",
  "P2": "Нужно ли это вашему бизнесу",
  "P3": "Кому отдать задачу: программе, агенту или человеку",
  "P4": "Какие процессы улучшать первыми",
  "P5": "Как внедрять: шесть шагов",
  "P6": "Чем «внедрено» отличается от «навайбкодили»: чеклист приёмки",
  "P7": "Программисты и «вайбкодеры»: как получить и скорость, и надёжность",
  "P8": "Двенадцать заблуждений",
  "P9": "С чего начать: две недели владельца",
  "P10": "Откуда цифры",
}
html = open(src, encoding="utf-8").read()
found = {}
for key, title in targets.items():
    t = norm(title)
    page = next((i + 1 for i, p in enumerate(pages_n) if i >= 2 and t in p), None)
    if page is None:
        head = " ".join(t.split()[:3])
        page = next((i + 1 for i, p in enumerate(pages_n) if i >= 2 and head in p), None)
    found[key] = page
    html = html.replace("{{" + key + "}}", str(page) if page else "")
open(out, "w", encoding="utf-8").write(html)
print("pages:", len([p for p in pages_n if p]))
print("toc:", found)
PY

render "$TMP_HTML" "$OUT"
echo "written: $OUT"
