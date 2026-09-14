#!/usr/bin/env bash
# Render a lab document (pre-analysis plan, guidelines, ...) to PDF.
#
#   bash pap/build_doc_pdf.sh pap/PAP_respondent_integrity.md
#   bash pap/build_doc_pdf.sh pap/PAP_respondent_integrity.md --anon
#
# Implements the house standards in pap/FORMATTING_GUIDELINES.md:
#
#   * STIXGeneral, because xelatex drops glyphs a font lacks SILENTLY and these
#     documents are full of Greek and math relations — a missing ">=" inverts
#     the meaning of a decision rule with nothing in the build log (§2.1).
#   * 11pt / 1.08 leading / 1.15in margins -> ~80 characters per line (§2.2).
#   * Table of contents only when the document has >= 8 top-level sections,
#     with depth 2 (§4.2).
#   * --anon writes no PDF author metadata and scrubs the document info dict,
#     for blinded review (§6).
#
# The source markdown keeps its title as an H1 and carries no YAML front matter
# so it stays readable on GitHub; this lifts the H1 into pandoc metadata and
# drops it from the body, otherwise the title prints twice.
set -euo pipefail

SRC=${1:-}
if [[ -z "$SRC" || ! -f "$SRC" ]]; then
  echo "usage: bash pap/build_doc_pdf.sh <document.md> [--anon]" >&2
  exit 1
fi
ANON=0
[[ "${2:-}" == "--anon" ]] && ANON=1

OUT="${SRC%.md}.pdf"
BUILD=$(mktemp -t docbuild).md
trap 'rm -f "$BUILD"' EXIT

TITLE=$(sed -n 's/^# //p' "$SRC" | head -1)
SECTIONS=$(grep -c '^## ' "$SRC" || true)

{
  printf -- '---\n'
  printf 'title: |\n  %s\n' "$TITLE"
  printf 'date: %s\n' "$(date +'%d %B %Y')"
  printf -- '---\n\n'
  sed '/^# /d' "$SRC"
} > "$BUILD"

ARGS=(
  --pdf-engine=xelatex
  -V geometry:margin=1.15in
  -V fontsize=11pt
  -V linestretch=1.08
  -V colorlinks=true -V linkcolor=RoyalBlue -V urlcolor=RoyalBlue
  -V mainfont="STIXGeneral"
  -V monofont="Menlo"
  -V monofontoptions="Scale=0.85"
)
# §4.2: a TOC below this length costs a page and earns nothing.
if (( SECTIONS >= 8 )); then
  ARGS+=(--toc --toc-depth=2)
fi
if (( ANON )); then
  # No author metadata to strip out later — never write it in the first place.
  ARGS+=(-M author="" -V author="")
fi

pandoc "$BUILD" -o "$OUT" "${ARGS[@]}"

if (( ANON )) && command -v exiftool >/dev/null 2>&1; then
  exiftool -overwrite_original -Author= -Creator= -Producer= -Subject= \
           "$OUT" >/dev/null
fi

# §2.1: verify no glyph was silently dropped. This is the check that catches a
# decision rule rendering as "score 0.9" instead of "score >= 0.9".
if command -v pdftotext >/dev/null 2>&1; then
  python3 - "$SRC" "$OUT" <<'PY'
import subprocess, sys
src = open(sys.argv[1], encoding='utf-8').read()
pdf = subprocess.run(['pdftotext', sys.argv[2], '-'],
                     capture_output=True, text=True).stdout
missing = sorted({c for c in src if ord(c) > 127} - set(pdf))
if missing:
    print('  GLYPH CHECK FAILED — dropped from the PDF: %s' % ' '.join(missing))
    print('  The PDF misstates the document. Change the font before using it.')
    sys.exit(1)
print('  glyph check: ok (%d non-ASCII characters all present)'
      % len({c for c in src if ord(c) > 127}))
PY
fi

echo "wrote $OUT$( ((ANON)) && echo '  [anonymous build]')"
