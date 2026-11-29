#!/bin/bash
# GDScript error messages that exist in the newer Godot source but not in the older one
# (parser, analyzer, tokenizer, compiler). Each is a rule that could reject code the older
# version accepted. Read-only.
R=/home/claude/godotengine/godot
OLD=${1:-4.4.1-stable}
NEW=${2:-4.7.2-stable}
msgs() {
  for f in gdscript_analyzer.cpp gdscript_parser.cpp gdscript_tokenizer.cpp gdscript_compiler.cpp; do
    git -C "$R" show "$1:modules/gdscript/$f" 2>/dev/null
  done | grep -o 'push_error([^;]*' | grep -o '"[^"]\{12,\}"\|R"([^)]*)"' | sed 's/^R"(//;s/)"$//;s/^"//;s/"$//' | sort -u
}
msgs "$OLD" > /tmp/gd_err_old.txt
msgs "$NEW" > /tmp/gd_err_new.txt
echo "error messages: $OLD $(wc -l < /tmp/gd_err_old.txt), $NEW $(wc -l < /tmp/gd_err_new.txt)"
echo "--- only in $NEW:"
comm -13 /tmp/gd_err_old.txt /tmp/gd_err_new.txt | cut -c1-170
