# Needs cc65, Python 3 with NumPy and Pillow, and your own DOOM.WAD in data/. Node only for the tests.
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
PY ?= python3
NODE ?= node
WAD = $(firstword $(wildcard data/DOOM.WAD data/DOOM1.WAD))

all: dist/doon.html

ifeq ($(WAD),)
build/data.stamp:
	@echo "No copy of DOOM found: put your own DOOM.WAD (or DOOM1.WAD) in the folder data/, then run make again."; exit 1
else
# pixels.py first: the others read what it makes
build/data.stamp: $(WAD) $(wildcard tools/*.py)
	rm -rf build && mkdir -p build
	$(PY) tools/pixels.py build
	$(PY) tools/things.py build
	$(PY) tools/guns.py build
	$(PY) tools/sound.py build
	touch $@
endif

build/doon.nes: build/data.stamp $(wildcard engine/*.s engine/*.inc) engine/doon.cfg
	ca65 -g engine/main.s -I build -I engine --bin-include-dir build -o build/doon.o
	ld65 -C engine/doon.cfg build/doon.o -o $@ -Ln build/doon.lbl -m build/doon.map

dist/doon.html: build/doon.nes engine/emulator.mjs web/template.html web/page.json web/vendor/jsnes.min.js tools/page.py tools/build_page.py
	mkdir -p dist
	cp build/doon.nes dist/doon.nes
	$(PY) tools/page.py $@

# a bot walks from the start to the exit, in four stretches (make -j4 test runs them together);
# nothing may be written to video memory while the screen is on
LEGS = 0-4 4-8 8-12 12-16
test: $(LEGS:%=walk-%)

$(LEGS:%=walk-%): walk-%: dist/doon.html build/route.json
	$(NODE) test/walk.mjs build/doon.nes build/route.json $(subst -, ,$*) build

build/route.json: test/route.py build/data.stamp
	$(PY) test/route.py $@

clean:
	rm -rf build dist

.PHONY: all test clean $(LEGS:%=walk-%)
