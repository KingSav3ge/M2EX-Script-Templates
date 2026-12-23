# Traits the scripts give

39 traits, ready to paste, with their text. Take only the sections of the scripts you use.

| Section | Script | Traits |
| --- | --- | --- |
| Faith and holy war | `faith_leaders_and_holy_wars.nut` | DLVA_FaithHead, DLVA_FaithFavour, DLVA_HolyWarrior, DLVA_HolyVictor |
| Prestige victories | `prestige_victories.nut` | DLVA_Hegemon, DLVA_HolyCitiesKeeper, DLVA_FaithSteward, DLVA_MerchantPrince, DLVA_ImperialCrown, DLVA_Enduring |
| Climate | `generals_and_climate.nut` | Five hidden labels, five kinds of experience, Hard Country and Familiar Ground |
| Abdication | `court_heir_and_council.nut` | Retired |
| Noble houses | `noble_houses.nut` | One trait per house in the script's `HOUSES` table |

Without its traits a script still runs, but nothing shows on the character, and the engine may log each unknown name.

## Install

1. Paste the sections of `export_descr_character_traits.script_traits.txt` into `data/export_descr_character_traits.txt`, with the other traits and before the first Trigger.
2. For the climate and house traits, paste their blocks from `export_descr_character_traits.script_triggers.txt` after the last trait.
3. Add the matching lines of `export_VnVs.script_traits.txt` to `data/text/export_VnVs.txt` (UTF-16 LE with BOM, CRLF). A missing key is a load error.
4. Delete `data/text/export_VnVs.txt.strings.bin` if it exists, so the game reads the new text.

## Holy war troops

While a holy war runs, the script sets the event counter `dlva_holy_war_<faith>` to 1, and back to 0 at the end. A building level can read it:

    recruit_pool "Your Unit"  1   0.2   2  0  requires factions { your_faction, }  and event_counter dlva_holy_war_orthodox 1

The counter is per faith, so every realm of that faith can recruit.

## Hidden resources

Some scripts also read or set hidden resources. Add the names you need to the `hidden_resources` line at the top of `data/export_descr_buildings.txt`:

| Name | Script | Meaning |
| --- | --- | --- |
| virgin_soil | `technology_spread.nut` | Set while an epidemic runs in a region of the Americas |
| dlva_pass, dlva_pilgrim, dlva_march | `waymarks_and_refitting.nut` | Set on mountain passes, pilgrim roads and border marches |

Not yet checked in the game.
