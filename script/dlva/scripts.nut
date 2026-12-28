// ============================================================================
// dlva/scripts.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Which scripts run. This is the one place to switch a script on or off, for both games.
//
// SETTINGS
//   MOD: your mod's folder name, so the scripts load only under your mod. null loads them under any mod.
//   RUN: one line for each script.
//     "on"    it runs.
//     "off"   it is not loaded at all.
//     "log"   it runs but changes nothing: system.log.txt says what it would have done. Only for the scripts
//             marked (log); any other script treats it as "on".
//   A script with no line here runs. (M2) marks a script that is only in the Medieval II set.
//   Restart the game after a change. The switches players see in a campaign are on the Options page
//   (dlva/panels/options.nut); they are saved with the campaign and only cover scripts that are "on" here.
//
// CONSOLE
//   sq ::dlva_compat_probe()   what loaded, what is off, what only logs, and what failed
// ============================================================================
return {
    MOD = null,

    RUN = {
        // ---- Pages for the player
        opening_book = "on",                        // a short illustrated book on the first turn
        realm_ledger = "on",                        // every town in a sortable table, and the treasury
        realm_systems = "on",                       // economy, estates, plague and other realm-wide systems
        realm_ambitions = "on",                     // goals drawn from the realm's victory conditions
        prestige_victories = "on",                  // other ways to win: hegemony, holy cities, trade
        court_favour = "on",                        // great lords stand high or low with the crown
        court_heir_and_council = "on",              // choose the heir, win over the lords
        technology_spread = "on",                   // inventions pass from realm to realm
        regional_cultures = "on",                   // each region keeps a culture of its own
        culture_mechanics = "on",                   // yearly customs for each culture
        faith_leaders_and_holy_wars = "on",         // (M2) faith leaders, favour and scripted holy wars
        faith_yearly_practices = "on",              // (M2) yearly customs for each faith
        goods_of_the_land = "on",                   // fish, wine, cloth and mines help their town
        ruler_campaigns = "on",                     // the great ruler of the start must see his work done
        take_up_another_crown = "on",               // leave your realm and rule another
        unit_upgrades = "on",                       // (M2) veterans re-equip as a better unit
        vassal_annexation = "on",                   // take a loyal vassal into your realm

        // ---- Realms and their rulers
        civil_wars_and_pretenders = "on",           // a disloyal lord claims the crown
        colonies_and_revolts = "on",                // far lands break away as new realms
        faction_revival = "on",                     // a fallen realm returns once
        formable_nations = "on",                    // hold the right lands and take a greater name
        scripted_risings = "on",                    // landless realms rise on a date
        union_offers = "on",                        // dated offers between two realms
        unions_by_agreement = "on",                 // old allies join their crowns
        succession_guard = "on",                    // no realm dies while it has a grown lord
        small_realm_income = "on",                  // tiny realms get a small stipend
        starting_access = "on",                     // open borders at the start
        homeland_goals = "on",                      // a reason to look after the home town
        random_start = "log",                       // (M2) (log) every realm starts somewhere new
        realm_tidings_and_last_stands = "on",       // news of other realms, and one last stand

        // ---- Characters and titles
        court_and_crown = "on",                     // regents, allegiance and estates
        great_people = "on",                        // scholars and builders look for a patron
        noble_houses = "on",                        // ruling families as houses
        historical_surnames = "on",                 // children take the right family name
        military_offices = "on",                    // commander, marshal and admiral
        provincial_great_offices = "on",            // dukes and governors of great provinces
        settlement_lordships = "on",                // a title for each town
        titles_menu = "on",                         // (M2) give a title with one click
        generals_and_climate = "on",                // generals get used to a climate

        // ---- Towns and trade
        settlement_rule_types = "on",               // native, settler or royal rule
        siege_aftermath_and_revolts = "on",         // damage, reopened markets and stages of revolt
        siege_reserves = "log",                     // (log) a besieged town calls out its reserves
        grain_and_famine = "on",                    // grain stores, shortage and relief
        convoys_mercenaries_border_quarrels = "on", // convoys, unpaid mercenaries, border incidents
        inventions_charters_envoys = "on",          // inventions town by town, charters and envoys
        resource_placement = "on",                  // places, moves and removes map resources from a list
        resource_estates = "log",                   // (M2) (log) a fort on a resource becomes an estate
        stores = "off",                             // (M2) iron, timber and wool that other scripts spend

        // ---- Faith
        faith_waves = "on",                         // (M2) a faith spreads for some years
        holy_cities = "on",                         // (M2) what happens when a holy city falls
        military_orders_events = "on",              // (M2) orders are founded, merge and end

        // ---- History and news
        story_events = "on",                        // dated stories with choices
        historical_turning_points = "on",           // crusades that follow history or leave it
        dated_disasters = "on",                     // (log) an earthquake in its own years
        natural_wonders = "on",                     // the first visit to a wonder
        world_annals = "on",                        // a dated year-book
        realm_plague = "on",                        // (M2) plague on one realm, from the console only

        // ---- Armies and the map
        armies_at_home_and_veteran_names = "on",    // armies refill at home, veterans earn a name
        field_replenishment = "log",                // (M2) (log) worn units take in new men
        foraging = "log",                           // (M2) (log) armies live off enemy land
        battle_loot = "log",                        // (M2) (log) winners take better gear
        nomad_horde = "log",                        // (log) steppe realms become hordes
        waymarks_and_refitting = "on",              // passes, pilgrim roads and frontier posts
        watchtower_placement = "on",                // (M2) build a watchtower on any tile
        ocean_sailing = "on",                       // (M2) open ocean is quicker to cross
        world_edge_crossing = "on",                 // (M2) sail off one edge and arrive at the other
        local_unit_names = "on",                    // units under your realm's own names
        unit_sort = "on",                           // (M2) a button that sorts the unit cards
        unit_type_names = "on",                     // (M2) for modders: a unit's internal name
        minimap_zoom_on_load = "on",                // open a large map zoomed in once

        // ---- New: not yet tested in a full campaign. Try them on a save you can lose.
        resource_generation = "off",                // new resources are found during a campaign
        event_chains = "off",                       // events whose answer opens a follow-up seasons later
        estates_of_the_realm = "off",               // clergy, nobles and towns stand with the crown, and make demands
        ranks_of_nobility = "off",                  // lords rise from knight to duke
        vassal_duties = "off",                      // lords call their vassals to war

        // ---- The computer's realms
        ai_army_templates = "on",                   // armies built to a plan
        ai_personalities = "on",                    // living personalities
        ai_navy = "log",                            // (log) orders for idle fleets
        ai_rebel_push = "log",                      // (log) take weak rebel towns
        ai_solvency = "on",                         // stand down troops a realm cannot pay
        ai_activity_log = "on",                     // writes what the AI does, changes nothing
        ai_siege_and_invasion_watch = "on"          // writes about sieges and invasions, changes nothing
    }
}
