#!/bin/bash
# The one mutant that was first judged on the wrong line: fire no longer notices spore clouds.
bash /home/claude/scripts/mutate_fx.sh src/world/Level.gd 's/if is_instance_valid(z) and z\.effect == "poison" and G\.flat_dist/if is_instance_valid(z) and z.effect == "none" and G.flat_dist/' fxrules kegs:spores
