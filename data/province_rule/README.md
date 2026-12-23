# Form of rule buildings

The two building chains `settlement_rule_types.nut` places: `dlva_admin` in cities and `dlva_admin_castle` in castles.

| Level | Effect |
| --- | --- |
| admin_native / admin_native_c | Law and happiness |
| admin_settlers / admin_settlers_c | Growth and farming; the script also turns 2% of the people to the ruler's faith each quarter |
| admin_governor / admin_governor_c | More law, and trade |

## Install

1. Paste `export_descr_buildings.province_rule.txt` into `data/export_descr_buildings.txt`.
2. Add `script_placed` to the `hidden_resources` line at the top of that file, and to no region.
3. Add the lines of `export_buildings.province_rule.txt` to `data/text/export_buildings.txt` (UTF-16 LE with BOM, CRLF), and delete `export_buildings.txt.strings.bin`.
4. The levels have no pictures of their own. Add `#<culture>_admin_native.tga` and the others under `data/ui/<culture>/buildings`, or the game shows its placeholder.

Not yet checked in the game.
