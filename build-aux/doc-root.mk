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

# libre-compendium root document orchestration
-include $(abs_builddir)/build-aux/doc-projects.mk
DOC_PROJECTS ?= $(shell find $(abs_top_srcdir)/math $(abs_top_srcdir)/physics $(abs_top_srcdir)/cs -mindepth 2 -maxdepth 2 -type f -name main.tex -printf '%h\n' | sed 's#^$(abs_top_srcdir)/##' | sort)
DOC_ENABLE_HTML ?= yes
DOC_ENABLE_SVG ?= yes
DOC_ENGINE ?= xelatex
DOC_TOOL_PATH ?=
LATEXMK ?=
MAKE4HT ?=
DVISVGM ?=
PDFCAIRO ?=
PROJECT ?=
V ?= 0

LC_MAKEFLAGS = $(if $(filter 1,$(V)),,--no-print-directory)
LC_TOOL_ENV = $(if $(strip $(DOC_TOOL_PATH)),PATH="$(DOC_TOOL_PATH):$$PATH" ,)$(if $(strip $(PACKAGE_VERSION)),LC_VERSION="$(PACKAGE_VERSION)" ,)
LC_TOOL_VARS = $(if $(strip $(LATEXMK)),LATEXMK="$(LATEXMK)") $(if $(strip $(MAKE4HT)),MAKE4HT="$(MAKE4HT)") $(if $(strip $(DVISVGM)),DVISVGM="$(DVISVGM)") $(if $(strip $(PDFCAIRO)),PDFCAIRO="$(PDFCAIRO)")
SELECTED_PROJECTS = $(if $(strip $(PROJECT)),$(PROJECT),$(DOC_PROJECTS))
UNKNOWN_PROJECTS = $(filter-out $(DOC_PROJECTS),$(SELECTED_PROJECTS))
$(if $(strip $(UNKNOWN_PROJECTS)),$(error Unknown PROJECT=$(firstword $(UNKNOWN_PROJECTS))))

PDF_TARGETS = $(addprefix pdf-,$(DOC_PROJECTS))
HTML_TARGETS = $(addprefix html-,$(DOC_PROJECTS))
SVG_TARGETS = $(addprefix svg-,$(DOC_PROJECTS))

.PHONY: all pdf html svg dist-index check list-projects logs clean-dist common-manual \
        $(PDF_TARGETS) $(HTML_TARGETS) $(SVG_TARGETS)

all: pdf html svg
	@if test "$(V)" != 1; then printf '  INDEX dist/index.html\n'; fi; \
	$(LC_TOOL_ENV)sh "$(abs_top_srcdir)/build-aux/gen-index.sh" "$(abs_top_srcdir)" "$(abs_builddir)/dist" $(DOC_PROJECTS)

list-projects:
	@for p in $(DOC_PROJECTS); do echo $$p; done

pdf: $(addprefix pdf-,$(SELECTED_PROJECTS))

html: $(addprefix html-,$(SELECTED_PROJECTS))
	@if test "$(DOC_ENABLE_HTML)" != yes; then exit 0; fi; \
	if test "$(V)" != 1; then printf '  INDEX dist/index.html\n'; fi; \
	$(LC_TOOL_ENV)sh "$(abs_top_srcdir)/build-aux/gen-index.sh" "$(abs_top_srcdir)" "$(abs_builddir)/dist" $(DOC_PROJECTS)

svg: $(addprefix svg-,$(SELECTED_PROJECTS))

dist-index:
	@if test "$(V)" != 1; then printf '  INDEX dist/index.html\n'; fi; \
	$(LC_TOOL_ENV)sh "$(abs_top_srcdir)/build-aux/gen-index.sh" "$(abs_top_srcdir)" "$(abs_builddir)/dist" $(DOC_PROJECTS)

$(PDF_TARGETS): pdf-%:
	+@$(LC_TOOL_ENV)$(MAKE) $(LC_MAKEFLAGS) -C "$(abs_top_srcdir)/$*" \
	  BUILD_ROOT="$(abs_builddir)/build/$*" DIST_ROOT="$(abs_builddir)/dist/$*" \
	  LC_ROOT="$(abs_top_srcdir)" LC_ENGINE="$(DOC_ENGINE)" \
	  $(LC_TOOL_VARS) PROJECT_NAME="$*" V="$(V)" pdf

$(HTML_TARGETS): html-%: svg-%
	+@if test "$(DOC_ENABLE_HTML)" != yes; then exit 0; fi; \
	$(LC_TOOL_ENV)$(MAKE) $(LC_MAKEFLAGS) -C "$(abs_top_srcdir)/$*" \
	  BUILD_ROOT="$(abs_builddir)/build/$*" DIST_ROOT="$(abs_builddir)/dist/$*" \
	  LC_ROOT="$(abs_top_srcdir)" LC_ENGINE="$(DOC_ENGINE)" \
	  $(LC_TOOL_VARS) PROJECT_NAME="$*" V="$(V)" html

$(SVG_TARGETS): svg-%:
	+@if test "$(DOC_ENABLE_SVG)" != yes; then exit 0; fi; \
	$(LC_TOOL_ENV)$(MAKE) $(LC_MAKEFLAGS) -C "$(abs_top_srcdir)/$*" \
	  BUILD_ROOT="$(abs_builddir)/build/$*" DIST_ROOT="$(abs_builddir)/dist/$*" \
	  LC_ROOT="$(abs_top_srcdir)" LC_ENGINE="$(DOC_ENGINE)" \
	  $(LC_TOOL_VARS) PROJECT_NAME="$*" V="$(V)" svg

check: all
	@sh "$(abs_top_srcdir)/build-aux/check-dist.sh" \
	  "$(abs_top_srcdir)" "$(abs_builddir)/build" "$(abs_builddir)/dist" \
	  "$(DOC_ENABLE_HTML)" "$(DOC_ENABLE_SVG)" $(SELECTED_PROJECTS)

logs:
	@projects='$(PROJECT)'; test -n "$$projects" || projects='$(DOC_PROJECTS)'; for p in $$projects; do echo "--- $$p"; $(MAKE) -C "$(abs_top_srcdir)/$$p" BUILD_ROOT="$(abs_builddir)/build/$$p" logs; done

clean-dist:
	rm -rf "$(abs_builddir)/dist"

install-data-local: all
	@set -eu; if test -d "$(abs_builddir)/dist"; then $(MKDIR_P) "$(DESTDIR)$(docdir)"; cp -a "$(abs_builddir)/dist/." "$(DESTDIR)$(docdir)/"; fi

uninstall-local:
	rm -rf "$(DESTDIR)$(docdir)"

clean-local: clean-dist
	rm -rf "$(abs_builddir)/build"

common-manual:
	+@$(LC_TOOL_ENV)$(MAKE) $(LC_MAKEFLAGS) -C "$(abs_top_srcdir)/common/doc" \
	  BUILD_ROOT="$(abs_builddir)/build/common-manual" DIST_ROOT="$(abs_builddir)/dist/common-manual" \
	  LC_ROOT="$(abs_top_srcdir)" LC_ENGINE="$(DOC_ENGINE)" $(LC_TOOL_VARS) \
	  PROJECT_NAME="common/doc" V="$(V)" pdf
