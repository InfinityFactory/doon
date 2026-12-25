#!/bin/sh
# Stops if git has files that could hold parts of DOOM: only known kinds of text files are allowed.
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
bad=$(git ls-files | grep -vE '\.(s|inc|cfg|py|mjs|js|sh|md|yml|json|html)$|^(LICENSE|Makefile|\.gitignore|web/vendor/jsnes-LICENSE)$')
[ -z "$bad" ] && exit 0
echo "Files that do not belong here:"; echo "$bad"; exit 1
