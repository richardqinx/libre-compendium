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

# libre-compendium shared per-project document rules

PROJECT_SRC ?= $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
LC_ROOT ?= $(abspath $(PROJECT_SRC)/../..)
BUILD_ROOT ?= $(PROJECT_SRC)/build
DIST_ROOT ?= $(PROJECT_SRC)/dist
LC_ENGINE ?= xelatex
LATEXMK ?= latexmk
MAKE4HT ?= make4ht
DVISVGM ?= dvisvgm
PDFCAIRO ?= pdftocairo
XELATEX ?= xelatex
HTML_TEX4HT_DIR ?= $(LC_ROOT)/common/tex/tex4ht
PROJECT_NAME ?= $(notdir $(PROJECT_SRC))
V ?= 0

# Discover top-level document entrypoints containing \documentclass; projects
# may override DOC_TARGETS or MAIN_OUTPUT_NAME in their own Makefile.
DOC_TARGETS ?= $(sort $(basename $(notdir $(shell grep -l '^[^%]*\\documentclass' "$(PROJECT_SRC)"/*.tex 2>/dev/null))))
MAIN_OUTPUT_NAME ?= $(strip $(shell \
  if test -f "$(PROJECT_SRC)/main.tex"; then \
    if grep -q 'lc-article' "$(PROJECT_SRC)/main.tex"; then echo article; \
    elif grep -q 'lc-lecture' "$(PROJECT_SRC)/main.tex"; then echo lecture; \
    elif grep -q 'lc-problemset' "$(PROJECT_SRC)/main.tex"; then echo problemset; \
    else echo main; fi; \
  else echo main; fi))

doc_out_name = $(if $(filter main,$(1)),$(MAIN_OUTPUT_NAME),$(1))

LATEX_RC := $(PROJECT_SRC)/latexmkrc
LATEX_BUILD := $(BUILD_ROOT)/latex
SVG_BUILD := $(BUILD_ROOT)/tikz
SVG_DIST := $(DIST_ROOT)/svg
HTML_BUILD := $(BUILD_ROOT)/html
HTML_DIST := $(DIST_ROOT)/html
PDF_DIST := $(DIST_ROOT)/pdf
TIKZ_FILES := $(wildcard $(PROJECT_SRC)/figures/tikz/*.tex)
SVG_FILES := $(patsubst $(PROJECT_SRC)/figures/tikz/%.tex,$(SVG_DIST)/%.svg,$(TIKZ_FILES))

PROJECT_DEPS := $(shell find "$(PROJECT_SRC)" -type f \
  ! -path '$(PROJECT_SRC)/build/*' ! -path '$(PROJECT_SRC)/dist/*' ! -path '$(PROJECT_SRC)/.agents/*' \
  -print 2>/dev/null)
TARGET_TEX_FILES := $(foreach u,$(DOC_TARGETS),$(PROJECT_SRC)/$(u).tex)
PROJECT_SHARED_DEPS := $(filter-out $(TARGET_TEX_FILES),$(PROJECT_DEPS))
PROJECT_NONCHAPTER_DEPS := $(filter-out $(PROJECT_SRC)/chapters/%,$(PROJECT_SHARED_DEPS))
doc_target_deps = $(if $(and $(filter problemset,$(1)),$(if $(shell grep -q 'chapters/' "$(PROJECT_SRC)/$(1).tex" 2>/dev/null && echo y),,y)),$(PROJECT_NONCHAPTER_DEPS),$(PROJECT_SHARED_DEPS))
COMMON_PDF_DEPS := $(shell find "$(LC_ROOT)/common/tex" "$(LC_ROOT)/common/license" "$(LC_ROOT)/common/build-aux" \
  -type f ! -path '$(LC_ROOT)/common/tex/tex4ht/*' -print 2>/dev/null) \
  $(LC_ROOT)/build-aux/doc-project.mk
COMMON_HTML_DEPS := $(COMMON_PDF_DEPS) \
  $(shell find "$(HTML_TEX4HT_DIR)" -type f -print 2>/dev/null)

PDF_TARGETS := $(foreach t,$(DOC_TARGETS),$(PDF_DIST)/$(call doc_out_name,$(t)).pdf)
HTML_TARGETS := $(foreach t,$(DOC_TARGETS),$(HTML_DIST)/$(call doc_out_name,$(t))/index.html)

.PHONY: all pdf html svg check logs clean help

all: pdf html svg

pdf: $(PDF_TARGETS)
	@:

html: $(HTML_TARGETS)
	@:

svg: $(SVG_FILES)
	@:

define DOC_TARGET_RULES
$(PDF_DIST)/$(2).pdf: $(PROJECT_SRC)/$(1).tex $(call doc_target_deps,$(1)) $$(COMMON_PDF_DEPS)
	@set -eu; outdir="$$(LATEX_BUILD)/$(2)"; mkdir -p "$$$$outdir" "$$(PDF_DIST)"; \
	  if test "$$(V)" = 1; then \
	    LC_ROOT="$$(LC_ROOT)" LC_ENGINE="$$(LC_ENGINE)" LC_BUILD_DIR="$$$$outdir" LC_OUT_DIR="$$$$outdir" LC_AUX_DIR="$$$$outdir" \
	      "$$(LATEXMK)" -cd -r "$$(LATEX_RC)" -outdir="$$$$outdir" -auxdir="$$$$outdir" "$$<"; \
	  else \
	    printf '  PDF   %s/%s.pdf\n' "$$(PROJECT_NAME)" "$(2)"; \
	    if ! LC_ROOT="$$(LC_ROOT)" LC_ENGINE="$$(LC_ENGINE)" LC_BUILD_DIR="$$$$outdir" LC_OUT_DIR="$$$$outdir" LC_AUX_DIR="$$$$outdir" \
	      "$$(LATEXMK)" -cd -r "$$(LATEX_RC)" -outdir="$$$$outdir" -auxdir="$$$$outdir" "$$<" >"$$$$outdir/build.log" 2>&1; then \
	      echo "ERROR: PDF build failed for $$(PROJECT_NAME)/$(2).pdf (see $$$$outdir/build.log)" >&2; \
	      tail -n 40 "$$$$outdir/build.log" >&2; \
	      exit 1; \
	    fi; \
	  fi; \
	  cp "$$$$outdir/$(1).pdf" "$$@"

$(HTML_DIST)/$(2)/index.html: $(PROJECT_SRC)/$(1).tex $(call doc_target_deps,$(1)) $$(COMMON_HTML_DEPS) $$(SVG_FILES)
	@set -eu; hdir="$$(HTML_BUILD)/$(2)"; mkdir -p "$$$$hdir" "$$(HTML_DIST)/$(2)" "$$$$hdir/texmf-var"; \
	  LC_ROOT="$$(LC_ROOT)" sh "$$(LC_ROOT)/common/build-aux/lc-version.sh" > "$$$$hdir/lc-version.tex"; \
	  if test "$$(V)" = 1; then \
	    (cd "$$$$hdir" && \
	      TEXMFVAR="$$$$hdir/texmf-var" \
	      TEXINPUTS="$$(HTML_TEX4HT_DIR):$$(LC_ROOT)/common/tex//:$$(LC_ROOT)/common/license/:$$(PROJECT_SRC):$$$$hdir:" \
	      BIBINPUTS="$$(PROJECT_SRC):" \
	      "$$(MAKE4HT)" -l -c lc-html.cfg -d "$$(HTML_DIST)/$(2)" "$$<" "" "" "" "-interaction=nonstopmode"); \
	  else \
	    printf '  HTML  %s/%s\n' "$$(PROJECT_NAME)" "$(2)"; \
	    if ! (cd "$$$$hdir" && \
	      TEXMFVAR="$$$$hdir/texmf-var" \
	      TEXINPUTS="$$(HTML_TEX4HT_DIR):$$(LC_ROOT)/common/tex//:$$(LC_ROOT)/common/license/:$$(PROJECT_SRC):$$$$hdir:" \
	      BIBINPUTS="$$(PROJECT_SRC):" \
	      "$$(MAKE4HT)" -l -c lc-html.cfg -d "$$(HTML_DIST)/$(2)" "$$<" "" "" "" "-interaction=nonstopmode") >"$$$$hdir/build.log" 2>&1; then \
	      echo "ERROR: HTML build failed for $$(PROJECT_NAME)/$(2) (see $$$$hdir/build.log)" >&2; \
	      tail -n 40 "$$$$hdir/build.log" >&2; \
	      exit 1; \
	    fi; \
	  fi; \
	  cp "$$(HTML_TEX4HT_DIR)/lc.css" "$$(HTML_DIST)/$(2)/lc.css"; \
	  if test -d "$$(PROJECT_SRC)/figures/images"; then mkdir -p "$$(DIST_ROOT)/images" && cp -a "$$(PROJECT_SRC)/figures/images/." "$$(DIST_ROOT)/images/"; fi; \
	  if test "$(1).html" != "index.html"; then mv -f "$$(HTML_DIST)/$(2)/$(1).html" "$$@"; fi
endef

$(foreach t,$(DOC_TARGETS),$(eval $(call DOC_TARGET_RULES,$(t),$(call doc_out_name,$(t)))))

$(SVG_DIST)/%.svg: $(PROJECT_SRC)/figures/tikz/%.tex $(wildcard $(PROJECT_SRC)/settings.tex)
	@set -eu; mkdir -p "$(SVG_BUILD)/wrappers" "$(SVG_DIST)"; \
	  wrapper="$(SVG_BUILD)/wrappers/$*.tex"; \
	  log="$(SVG_BUILD)/wrappers/$*.build.log"; \
	  { \
	    printf '%s\n' '\documentclass{lc-figure}'; \
	    if test -f "$(PROJECT_SRC)/settings.tex"; then printf '%s\n' '\input{settings}'; fi; \
	    printf '%s\n' '\colorlet{CADef}{lc-def}'; \
	    printf '%s\n' '\colorlet{CAThm}{lc-thm}'; \
	    printf '%s\n' '\colorlet{CAMethod}{lc-method}'; \
	    printf '%s\n' '\colorlet{CAPitfall}{lc-pitfall}'; \
	    printf '%s\n' '\colorlet{CAExample}{lc-example}'; \
	    printf '%s\n' '\begin{document}'; \
	    printf '\\input{%s}\n' "$<"; \
	    printf '%s\n' '\end{document}'; \
	  } > "$$wrapper"; \
	  if test "$(V)" = 1; then \
	    TEXINPUTS="$(LC_ROOT)/common/tex//:$(LC_ROOT)/common/license/:$(PROJECT_SRC):" "$(XELATEX)" -interaction=nonstopmode -halt-on-error -output-directory="$(SVG_BUILD)/wrappers" "$$wrapper"; \
	    if command -v "$(DVISVGM)" >/dev/null 2>&1 && "$(DVISVGM)" --pdf "$(SVG_BUILD)/wrappers/$*.pdf" -o "$@"; then \
	      :; \
	    else \
	      "$(PDFCAIRO)" -svg "$(SVG_BUILD)/wrappers/$*.pdf" "$@"; \
	    fi; \
	  else \
	    printf '  SVG   %s/%s.svg\n' "$(PROJECT_NAME)" "$*"; \
	    if ! ( \
	      TEXINPUTS="$(LC_ROOT)/common/tex//:$(LC_ROOT)/common/license/:$(PROJECT_SRC):" "$(XELATEX)" -interaction=nonstopmode -halt-on-error -output-directory="$(SVG_BUILD)/wrappers" "$$wrapper" && \
	      { (command -v "$(DVISVGM)" >/dev/null 2>&1 && "$(DVISVGM)" --pdf "$(SVG_BUILD)/wrappers/$*.pdf" -o "$@") || "$(PDFCAIRO)" -svg "$(SVG_BUILD)/wrappers/$*.pdf" "$@"; } \
	    ) >"$$log" 2>&1; then \
	      echo "ERROR: SVG build failed for $(PROJECT_NAME)/$*.svg (see $$log)" >&2; \
	      tail -n 30 "$$log" >&2; \
	      exit 1; \
	    fi; \
	  fi

check: pdf
	@set -eu; for f in $(PDF_TARGETS); do test -s "$$f"; done

logs:
	@find "$(BUILD_ROOT)" -type f -name '*.log' -print 2>/dev/null || true

clean:
	rm -rf "$(BUILD_ROOT)" "$(DIST_ROOT)"

help:
	@echo 'Targets: all pdf html svg check logs clean'
