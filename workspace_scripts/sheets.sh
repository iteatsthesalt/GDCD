#!/bin/bash
# contact sheets of Meshy asset thumbnails for layout decisions
P=/home/claude/dl/previews
M="python3 /home/claude/scripts/thumbs_montage.py"
$M $P/sheet_kit.jpg 256 6 kit_mine_wall kit_mine_wall_door kit_mine_floor kit_mine_pillar kit_cata_wall kit_cata_floor kit_cata_pillar prop_hazard_basin sys_ember_well sys_orrery sys_memorial sys_memorial_wall sys_cocoon sys_rootway sys_chest item_flask item_sword item_ember_token
$M $P/sheet_props.jpg 256 6 prop_gothic_arch prop_mandala prop_knight_statue trap_spikes root_heart root_tendrils root_censer cata_brazier cata_sarcophagus cata_bones cave_crystals prop_mine_cart cave_mushrooms_teal cave_mushrooms_crimson cave_stalagmites cave_rubble prop_throne_teal prop_throne_crimson
$M $P/sheet_town.jpg 256 6 town_house_a town_house_b town_lantern_tower town_stall town_lamp town_banner town_barrels town_well town_tree town_board enemy_slime enemy_bat enemy_sporepod enemy_ghost enemy_skull beast_crab beast_crab_iri warden
$M $P/sheet_chars.jpg 256 7 knight nightfox unwritten goblin skeleton gloomtaken crimsontaken beastfolk cultist priest golem_emerald golem_amethyst golem_sapphire golem_obsidian golem_topaz golem_frost paladin gloom_champion crimson_ascendant ascended warden
