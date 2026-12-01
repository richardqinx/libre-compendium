#!/bin/sh
# libre-compendium
#
# Copyright (C) 2026 Richard Qin
#
# This file is part of libre-compendium.
#
# libre-compendium is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# libre-compendium is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with libre-compendium.  If not, see <https://www.gnu.org/licenses/>.

# Generate a static, zero-JS dist/index.html catalog page for built documents.

set -eu

if test $# -lt 2; then
  echo "Usage: $0 SRCDIR DISTDIR [PROJECT ...]" >&2
  exit 2
fi

srcdir=$1
distdir=$2
shift 2
projects=$*

mkdir -p "$distdir"
out="$distdir/index.html"

html_escape() {
  printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'
}

extract_field() {
  file=$1
  key=$2
  test -f "$file" || return 0
  # Match title = {...} or title={...}, ignoring short-title / subtitle when key=title
  sed -n "s/.*[^a-zA-Z-]${key}[[:space:]]*=[[:space:]]*{\([^}]*\)}.*/\1/p; s/^${key}[[:space:]]*=[[:space:]]*{\([^}]*\)}.*/\1/p" "$file" \
    | head -n 1
}

doc_label() {
  case "$1" in
    lecture) printf '讲义' ;;
    problemset) printf '习题集' ;;
    article) printf '正文' ;;
    manual) printf '手册' ;;
    *) printf '%s' "$1" ;;
  esac
}

category_label() {
  case "$1" in
    math) printf '数学 · Mathematics' ;;
    physics) printf '物理学 · Physics' ;;
    cs) printf '计算机科学 · Computer Science' ;;
    *) printf '%s' "$1" ;;
  esac
}

version_str=
if command -v git >/dev/null 2>&1 && git -C "$srcdir" rev-parse --verify HEAD >/dev/null 2>&1; then
  version_str=$(git -C "$srcdir" describe --tags --always --dirty 2>/dev/null || true)
fi

{
  cat <<'EOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Libre Compendium · 自由讲义丛书</title>
  <style>
    :root {
      color-scheme: light dark;
      --bg: #fafaf8;
      --card: #ffffff;
      --fg: #1f2328;
      --muted: #59636e;
      --border: #d8dee4;
      --accent: #1d4ed8;
      --accent-soft: #eff6ff;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: #0f1216;
        --card: #161b22;
        --fg: #e6edf3;
        --muted: #8b949e;
        --border: #30363d;
        --accent: #60a5fa;
        --accent-soft: #172554;
      }
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      padding: 2.5rem 1.25rem 4rem;
      background: var(--bg);
      color: var(--fg);
      font-family: "Noto Serif CJK SC", "Source Han Serif SC", "Songti SC", Georgia, serif;
      line-height: 1.65;
    }
    main { max-width: 58rem; margin: 0 auto; }
    header {
      border-bottom: 1px solid var(--border);
      padding-bottom: 1.25rem;
      margin-bottom: 2rem;
    }
    h1 { margin: 0 0 0.35rem; font-size: 2rem; letter-spacing: 0.02em; }
    .subtitle { margin: 0; color: var(--muted); font-size: 0.98rem; }
    section { margin-bottom: 2.25rem; }
    h2 {
      font-size: 1.15rem;
      margin: 0 0 0.9rem;
      color: var(--muted);
      font-weight: 600;
      letter-spacing: 0.03em;
    }
    .grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(17rem, 1fr));
      gap: 1rem;
    }
    .card {
      background: var(--card);
      border: 1px solid var(--border);
      border-radius: 0.5rem;
      padding: 1rem 1.15rem;
      display: flex;
      flex-direction: column;
      gap: 0.45rem;
    }
    .card h3 { margin: 0; font-size: 1.12rem; line-height: 1.35; }
    .card-sub { margin: 0; color: var(--muted); font-size: 0.88rem; }
    .card-path {
      margin: 0;
      font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
      font-size: 0.78rem;
      color: var(--muted);
    }
    .links {
      margin-top: auto;
      padding-top: 0.55rem;
      display: flex;
      flex-wrap: wrap;
      gap: 0.45rem;
    }
    .links a {
      display: inline-block;
      padding: 0.2rem 0.6rem;
      border: 1px solid var(--border);
      border-radius: 0.35rem;
      text-decoration: none;
      color: var(--accent);
      background: var(--accent-soft);
      font-family: system-ui, -apple-system, sans-serif;
      font-size: 0.82rem;
    }
    .links a:hover { border-color: var(--accent); }
    footer {
      margin-top: 3rem;
      padding-top: 1rem;
      border-top: 1px solid var(--border);
      color: var(--muted);
      font-size: 0.85rem;
    }
  </style>
</head>
<body>
  <main>
    <header>
      <h1>Libre Compendium</h1>
      <p class="subtitle">自由讲义丛书 · 纯静态 HTML5 / 原生 MathML 与 PDF 离线阅读目录</p>
    </header>
EOF

  categories=$(for p in $projects; do printf '%s\n' "${p%%/*}"; done | sort -u)
  for cat in $categories; do
    cat_title=$(category_label "$cat")
    printf '    <section>\n      <h2>%s</h2>\n      <div class="grid">\n' "$(html_escape "$cat_title")"
    for p in $projects; do
      case "$p" in
        "$cat"/*) ;;
        *) continue ;;
      esac
      main_tex="$srcdir/$p/main.tex"
      title=$(extract_field "$main_tex" "title")
      test -n "$title" || title="${p#*/}"
      subtitle=$(extract_field "$main_tex" "subtitle")

      links_html=
      if test -d "$distdir/$p/html"; then
        for hidx in "$distdir/$p/html"/*/index.html; do
          test -f "$hidx" || continue
          doc=$(basename "$(dirname "$hidx")")
          lbl=$(doc_label "$doc")
          links_html="$links_html          <a href=\"$(html_escape "$p/html/$doc/index.html")\">$(html_escape "$lbl") (HTML)</a>
"
        done
      fi
      if test -d "$distdir/$p/pdf"; then
        for pdf in "$distdir/$p/pdf"/*.pdf; do
          test -f "$pdf" || continue
          doc=$(basename "$pdf" .pdf)
          lbl=$(doc_label "$doc")
          links_html="$links_html          <a href=\"$(html_escape "$p/pdf/$doc.pdf")\">$(html_escape "$lbl") (PDF)</a>
"
        done
      fi
      test -n "$links_html" || continue

      printf '        <article class="card">\n'
      printf '          <h3>%s</h3>\n' "$(html_escape "$title")"
      if test -n "$subtitle"; then
        printf '          <p class="card-sub">%s</p>\n' "$(html_escape "$subtitle")"
      fi
      printf '          <p class="card-path">%s</p>\n' "$(html_escape "$p")"
      printf '          <div class="links">\n%s          </div>\n' "$links_html"
      printf '        </article>\n'
    done
    printf '      </div>\n    </section>\n'
  done

  printf '    <footer>\n'
  if test -n "$version_str"; then
    printf '      <p>Libre Compendium · Version %s · Zero-JS Static Edition</p>\n' "$(html_escape "$version_str")"
  else
    printf '      <p>Libre Compendium · Zero-JS Static Edition</p>\n'
  fi
  printf '    </footer>\n  </main>\n</body>\n</html>\n'
} > "$out"
