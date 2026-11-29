#!/bin/bash
# Show WHY the four scripts matched the secret patterns, with anything key-like masked before printing.
cd /home/claude/scripts || exit 1
for f in make_tools_dir.sh mirror_tools.sh proj_survey.sh zip_compare.py; do
  echo "== $f"
  grep -nE 'msy_[A-Za-z0-9]{8,}|Signature=|X-Amz-|Bearer [A-Za-z0-9]' "$f" \
    | sed -E 's/msy_[A-Za-z0-9]{4,}/msy_MASKED/g; s/(Signature=)[A-Za-z0-9%+\/=_-]{6,}/\1MASKED/g; s/(Bearer )[A-Za-z0-9._-]{6,}/\1MASKED/g' \
    | cut -c1-170
done
