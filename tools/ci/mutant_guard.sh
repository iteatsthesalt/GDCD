# The guard of the mutant runners: sourced, not run. A mutant is a file of src/ broken on purpose for one run;
# the runner keeps a copy of the file in KEEP (set by the runner before it sources this) and puts it back after.
# A trap puts it back when the runner is stopped, but nothing runs after kill -9: the mutant stays in src/, and
# the next run would take its copy of that broken file over the only good one.
# So the guard leaves a mark beside the copy for as long as a file is broken: KEEP.of, one line, the absolute
# path of that file. A runner calls guard_recover at its start, in every mode, before anything else is done.
#
#   guard_recover                    a mark from an earlier run: the copy is put back over the file it names,
#                                    the mark is removed, and one line says which file. A mark without a copy,
#                                    or with an empty one: a line that names the file and ends "-> FAILED", and
#                                    status 1 (the runner stops; the file is left as it is). No mark: nothing is
#                                    done and nothing is said
#   guard_break <file> <sed expr>    copy, mark, break; status 1 (no mark, nothing broken) when the expression
#                                    changed nothing
#   guard_put_back                   the copy back over the broken file, then the mark removed; nothing to do
#                                    when no file is broken (the trap at exit after the mutant's own put back)
#
# What the order of the steps below protects against is a kill (kill -9 included) at any line: every step leaves
# either no mark and a whole file, or a mark and a whole copy of the good file, so the next start always finds the
# file good or puts it back. It does not protect against a machine that goes down: nothing here is synced to the
# disk, so the copy (or the file) may not have reached it. A copy left empty is then refused, not used: the next
# start stops with a line ending "-> FAILED", and the file is put back by hand.

guard_recover() {
  local f
  [ -e "$KEEP.of" ] || return 0
  f=$(head -n 1 "$KEEP.of")
  if [ -z "$f" ] || [ ! -f "$KEEP" ]; then
    echo "MUTANT GUARD: an earlier run left ${f:-a file} broken, but the copy $KEEP is gone: put it back by hand (git diff), then remove $KEEP.of -> FAILED"
    return 1
  fi
  # an empty copy is what a machine that went down before the copy reached the disk can leave: never put over the file
  if [ ! -s "$KEEP" ]; then
    echo "MUTANT GUARD: an earlier run left $f broken, but the copy $KEEP is empty: put it back by hand (git diff), then remove $KEEP.of -> FAILED"
    return 1
  fi
  guard_put_back || return 1
  echo "put back a file that an earlier run left broken: $f"
}

guard_break() {
  local f="$1" expr="$2"
  case "$f" in /*) ;; *) f="$PWD/$f" ;; esac
  # 1. a mark already there is an earlier run's broken file: put it back first, or the copy below would take
  #    the place of the only good copy of that file
  guard_recover || return 1
  # 2. the copy. Killed here: no mark, the file not yet touched; the half-written copy is never read
  cp "$f" "$KEEP" || return 1
  # 3. the mark, written whole under another name and then renamed: it is there in full or not at all. Killed
  #    after it: the copy is whole and the file still good, so putting it back changes nothing
  printf '%s\n' "$f" > "$KEEP.of.new" && mv "$KEEP.of.new" "$KEEP.of" || return 1
  # 4. the break. sed -i writes a new file and renames it over the old one: killed here, the file is either the
  #    good one or the broken one, and the mark says to put it back either way
  sed -i -e "$expr" "$f"
  # 5. an expression that changed nothing: no file is broken, so no mark (killed before the rm: the next start
  #    puts back a copy that is the same as the file)
  if cmp -s "$f" "$KEEP"; then
    rm -f "$KEEP.of"
    return 1
  fi
}

guard_put_back() {
  local f
  [ -e "$KEEP.of" ] || return 0
  f=$(head -n 1 "$KEEP.of")
  # 1. the copy back over the file. Killed while it writes: the mark is still there, the next start copies again
  cp "$KEEP" "$f" || return 1
  # 2. only then the mark goes. Killed before: the next start copies a file that is already good, harmless
  rm -f "$KEEP.of"
}
