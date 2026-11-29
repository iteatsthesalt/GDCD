#!/usr/bin/env bash
# See which routes to a Godot 4 binary are reachable from this workspace.
set -u
urls=(
  "https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip"
  "https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip"
  "https://objects.githubusercontent.com/"
  "https://api.github.com/repos/godotengine/godot/releases/latest"
  "https://godotengine.org/download/linux/"
  "https://downloads.godotengine.org/?version=4.4.1&flavor=stable&slug=linux.x86_64.zip&platform=linux.64"
  "https://registry.npmjs.org/godot"
  "https://pypi.org/pypi/godot/json"
  "https://pypi.org/pypi/gdtoolkit/json"
  "https://archive.ubuntu.com/ubuntu/dists/noble/InRelease"
  "https://deb.debian.org/debian/dists/trixie/InRelease"
  "https://conda.anaconda.org/conda-forge/linux-64/repodata_shards.msgpack.zst"
  "https://hub.docker.com/"
)
for u in "${urls[@]}"; do
  code=$(curl -s -o /dev/null -I -L --max-time 25 -w "%{http_code}" "$u")
  echo "$code $u"
done
which godot godot4 godot3 2>/dev/null
cat /etc/os-release | head -3
