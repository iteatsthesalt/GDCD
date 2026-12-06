#!/bin/bash
# The three beings' portraits (menus), cut from the stage stills of each in the first form of its armour.
# usage: gear_portraits.sh   (reads the stills named below; writes assets/ui/portraits/<model>.jpg)
P=/home/claude/ashroot/assets/ui/portraits
mkdir -p /home/claude/tmp/portraits_before
for f in user_claude_hero nightfox unwritten; do
  [ -f /home/claude/tmp/portraits_before/$f.jpg ] || cp "$P/$f.jpg" /home/claude/tmp/portraits_before/
done
cut() { convert "$1" -crop "720x720+$2+0" +repage -resize 512x512 -quality 90 "$P/$3.jpg"; }
cut "${KNIGHT:-/home/claude/shots/k1/gearlab_knight/10_knight_close_1_front.png}" 330 user_claude_hero
cut "${FOX:-/home/claude/shots/g/gearlab_nightfox/10_nightfox_close_1_front.png}" 520 nightfox
cut "${NIL:-/home/claude/shots/g/gearlab_unwritten/10_unwritten_close_1_front.png}" 280 unwritten
montage "$P/user_claude_hero.jpg" "$P/nightfox.jpg" "$P/unwritten.jpg" -tile 3x1 -geometry 400x400+4+4 -background "#101014" /home/claude/logs/portraits_new.jpg
echo "portraits written"
