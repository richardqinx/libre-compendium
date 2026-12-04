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
    math) printf '数学' ;;
    physics) printf '物理学' ;;
    cs) printf '计算机科学' ;;
    *) printf '%s' "$1" ;;
  esac
}

version_str=
if command -v git >/dev/null 2>&1 && git -C "$srcdir" rev-parse --verify HEAD >/dev/null 2>&1; then
  version_str=$(git -C "$srcdir" describe --tags --always --dirty 2>/dev/null || true)
elif test -n "${LC_VERSION:-}"; then
  version_str=$LC_VERSION
elif test -f "$srcdir/configure.ac"; then
  version_str=$(sed -n 's/^AC_INIT(\[[^]]*\],[[:space:]]*\[\([^]]*\)\].*/\1/p' "$srcdir/configure.ac" | head -n 1)
fi

{
  cat <<'EOF'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Libre Compendium</title>
  <style>
    :root {
      color-scheme: light dark;
      --background: #f4f2ea;
      --text: #20211f;
      --muted: #686a64;
      --link: #0047a5;
      --visited: #6b356f;
      --border: #8a8c84;
      --heading-rule: #b1b2aa;
      --focus: #b23a24;
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --background: #181916;
        --text: #e6e7e2;
        --muted: #a8aaa3;
        --link: #7eb4ef;
        --visited: #c5a0cb;
        --border: #777a72;
        --heading-rule: #555850;
        --focus: #ff9b76;
      }
    }
    * { box-sizing: border-box; }
    html {
      background: var(--background);
      color: var(--text);
      font-family: system-ui, -apple-system, "Segoe UI", "PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", sans-serif;
      font-size: 100%;
    }
    body {
      margin: 0;
      min-width: 0;
      line-height: 1.65;
      overflow-wrap: break-word;
    }
    header, main, footer {
      width: min(100% - 2rem, 760px);
      margin-inline: auto;
    }
    header {
      padding-block: 1.75rem 1.1rem;
      border-bottom: 2px solid var(--border);
    }
    header h1 {
      margin: 0 0 0.35rem;
      font-size: 1.65rem;
      line-height: 1.3;
    }
    .lead {
      margin: 0;
      color: var(--muted);
      font-size: 0.95rem;
    }
    main {
      min-height: 55vh;
      padding-block: 1.5rem 3.5rem;
    }
    section {
      margin-bottom: 2.25rem;
    }
    h2 {
      margin: 2rem 0 0.9rem;
      padding-bottom: 0.3rem;
      border-bottom: 1px solid var(--heading-rule);
      font-size: 1.075rem;
      font-weight: 600;
      line-height: 1.3;
    }
    .course-list {
      list-style: none;
      margin: 0;
      padding: 0;
    }
    .course-list li {
      padding: 0.75rem 0;
      border-bottom: 1px solid var(--heading-rule);
    }
    .course-head {
      display: flex;
      flex-wrap: wrap;
      align-items: baseline;
      justify-content: space-between;
      gap: 0.35rem 1rem;
    }
    .course-title {
      font-weight: 600;
      font-size: 1.04rem;
    }
    .course-path {
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace;
      font-size: 0.82rem;
      color: var(--muted);
    }
    .course-sub {
      margin: 0.2rem 0 0;
      color: var(--muted);
      font-size: 0.9rem;
    }
    .course-links {
      margin: 0.4rem 0 0;
      display: flex;
      flex-wrap: wrap;
      gap: 0.35rem 1rem;
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace;
      font-size: 0.88rem;
    }
    a {
      color: var(--link);
      text-decoration: underline;
      text-decoration-thickness: 0.08em;
      text-underline-offset: 0.16em;
    }
    a:visited { color: var(--visited); }
    a:hover { text-decoration-thickness: 0.14em; }
    a:focus-visible {
      outline: 3px solid var(--focus);
      outline-offset: 3px;
    }
    footer {
      padding-block: 1.25rem 2.5rem;
      border-top: 2px solid var(--border);
      color: var(--muted);
      font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", monospace;
      font-size: 0.84rem;
    }
    footer p {
      margin: 0 0 0.35rem;
    }
  </style>
</head>
<body>
  <header>
    <h1>Libre Compendium</h1>
    <p class="lead">自由讲义丛书</p>
  </header>
  <main>
EOF

  categories=$(for p in $projects; do printf '%s\n' "${p%%/*}"; done | sort -u)
  for cat in $categories; do
    cat_title=$(category_label "$cat")
    printf '    <section>\n      <h2>%s</h2>\n      <ul class="course-list">\n' "$(html_escape "$cat_title")"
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

      printf '        <li>\n'
      printf '          <div class="course-head">\n'
      printf '            <span class="course-title">%s</span>\n' "$(html_escape "$title")"
      printf '            <span class="course-path">%s</span>\n' "$(html_escape "$p")"
      printf '          </div>\n'
      if test -n "$subtitle"; then
        printf '          <p class="course-sub">%s</p>\n' "$(html_escape "$subtitle")"
      fi
      printf '          <div class="course-links">\n%s          </div>\n' "$links_html"
      printf '        </li>\n'
    done
    printf '      </ul>\n    </section>\n'
  done

  printf '  </main>\n  <footer>\n'
  if test -n "$version_str"; then
    printf '    <p>Libre Compendium (%s)</p>\n' "$(html_escape "$version_str")"
  else
    printf '    <p>Libre Compendium</p>\n'
  fi
  printf '    <p>GFDL-1.3-or-later / CC BY-SA 4.0</p>\n'
  printf '  </footer>\n</body>\n</html>\n'
} > "$out"
