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

# Verify built PDF/HTML/SVG artifacts and check build logs for high-signal issues.

set -eu

if test $# -lt 6; then
  echo "Usage: $0 SRCDIR BUILDDIR DISTDIR ENABLE_HTML ENABLE_SVG PROJECT..." >&2
  exit 2
fi

srcdir=$1
builddir=$2
distdir=$3
enable_html=$4
enable_svg=$5
shift 5

failures=0
checked=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

test -d "$distdir" || fail "dist directory missing: $distdir"

for p in "$@"; do
  checked=$((checked + 1))

  # 1. PDF outputs
  pdf_count=0
  if test -d "$distdir/$p/pdf"; then
    for f in "$distdir/$p/pdf"/*.pdf; do
      test -e "$f" || continue
      pdf_count=$((pdf_count + 1))
      test -s "$f" || fail "$p: empty PDF $(basename "$f")"
    done
  fi
  test "$pdf_count" -gt 0 || fail "$p: no PDF outputs found in $distdir/$p/pdf"

  # 2. Final-pass LaTeX logs (exclude cumulative latexmk build.log)
  if test -d "$builddir/$p/latex"; then
    for log in "$builddir/$p/latex"/*/*.log; do
      test -f "$log" || continue
      case "$(basename "$log")" in
        build.log) continue ;;
      esac
      if grep -qE 'LaTeX Warning: (Reference|Citation|There were undefined|There were multiply-defined)' "$log"; then
        fail "$p: unresolved references/citations in $log"
        grep -E 'LaTeX Warning: (Reference|Citation|There were undefined|There were multiply-defined)' "$log" | head -n 5 >&2
      fi
      if grep -q 'Missing character:' "$log"; then
        fail "$p: missing font glyph in $log"
        grep 'Missing character:' "$log" | head -n 5 >&2
      fi
    done
  fi

  # 3. SVG outputs (when enabled and project has TikZ figures)
  if test "$enable_svg" = yes && test -d "$srcdir/$p/figures/tikz"; then
    for tikz in "$srcdir/$p/figures/tikz"/*.tex; do
      test -f "$tikz" || continue
      name=$(basename "$tikz" .tex)
      svg="$distdir/$p/svg/$name.svg"
      test -s "$svg" || fail "$p: missing or empty SVG $svg"
    done
  fi

  # 4. HTML outputs and make4ht logs (when enabled)
  if test "$enable_html" = yes; then
    html_count=0
    if test -d "$distdir/$p/html"; then
      for idx in "$distdir/$p/html"/*/index.html; do
        test -e "$idx" || continue
        html_count=$((html_count + 1))
        test -s "$idx" || fail "$p: empty HTML $idx"
      done
    fi
    test "$html_count" -gt 0 || fail "$p: no HTML outputs found in $distdir/$p/html"

    if test -d "$builddir/$p/html"; then
      for hlog in "$builddir/$p/html"/*/build.log; do
        test -f "$hlog" || continue
        if grep -qE '\[(WARNING|ERROR)\]' "$hlog"; then
          fail "$p: make4ht warning/error in $hlog"
          grep -E '\[(WARNING|ERROR)\]' "$hlog" | head -n 5 >&2
        fi
      done
    fi
  fi
done

# 5. Top-level catalog index (when built)
if test "$enable_html" = yes; then
  test -s "$distdir/index.html" || fail "missing or empty catalog page: $distdir/index.html"
fi

if test "$failures" -gt 0; then
  printf 'Document build checks FAILED (%d issue(s) across %d project(s)).\n' "$failures" "$checked" >&2
  exit 1
fi

printf 'Document build checks passed (%d project(s) verified).\n' "$checked"
