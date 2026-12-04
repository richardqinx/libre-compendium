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
if command -v git >/dev/null 2>&1 && git rev-parse --verify HEAD >/dev/null 2>&1; then
  printf '\\lcsetversion{%s}{%s}{%s}\n' \
    "$(git describe --tags --always --dirty)" \
    "$(git rev-parse --short HEAD)" \
    "$(git log -1 --format=%cs)"
  exit 0
fi

ver=${LC_VERSION:-}
if test -z "$ver"; then
  cfg="${LC_ROOT:-.}/configure.ac"
  if test -f "$cfg"; then
    ver=$(sed -n 's/^AC_INIT(\[[^]]*\],[[:space:]]*\[\([^]]*\)\].*/\1/p' "$cfg" | head -n 1)
  fi
fi

date_str=${LC_DATE:-}
if test -z "$date_str" && test -n "${SOURCE_DATE_EPOCH:-}"; then
  date_str=$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y-%m-%d 2>/dev/null || true)
fi

if test -n "$ver"; then
  printf '\\lcsetversion{%s}{%s}{%s}\n' "$ver" "${LC_COMMIT:-release}" "$date_str"
else
  printf '\\lcsetversion{unversioned}{none}{%s}\n' "$date_str"
fi
