#!/usr/bin/env bash
# Install a virtual display + software GL/Vulkan so Godot can render screenshots here.
set -u
export DEBIAN_FRONTEND=noninteractive
which Xvfb xvfb-run 2>/dev/null
apt-get update -qq > /tmp/apt_update.log 2>&1
echo "apt update exit=$?"
apt-get install -y -qq xvfb libgl1-mesa-dri libglx-mesa0 libegl-mesa0 mesa-vulkan-drivers libvulkan1 \
  libxcursor1 libxinerama1 libxrandr2 libxi6 libasound2t64 libpulse0 libfontconfig1 libxkbcommon0 \
  > /tmp/apt_install.log 2>&1
echo "apt install exit=$?"
tail -3 /tmp/apt_install.log
which Xvfb xvfb-run
ls /usr/lib/x86_64-linux-gnu/dri 2>/dev/null | head -5
ls /usr/share/vulkan/icd.d 2>/dev/null
