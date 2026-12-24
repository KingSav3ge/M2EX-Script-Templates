// world/units.nut: the base game's unit types. n name, o owners, c category, k class, g bodyguard, castle/rec: where recruited.
// For your own units, write the same list from your export_descr_unit.txt and export_descr_buildings.txt.
return [
 {n="baghlah",o=["egypt", "moors", "turks"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="caravel",o=["portugal", "spain"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="carrack",o=["eastern_european", "greek", "milan", "northern_european", "papal_states", "sicily", "venice"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="cog",o=["england", "france", "hre", "hungary", "poland", "portugal", "scotland", "spain"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="dhow",o=["middle_eastern"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="dragon boat",o=["denmark"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="dromon",o=["greek"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="fire ship",o=["greek"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="galleass",o=["venice"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="galley",o=["milan", "papal_states", "sicily", "venice"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="grande carrack",o=["portugal", "spain"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="gun holk",o=["northern_european", "poland", "russia"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="holk",o=["england", "france", "hre", "poland", "russia", "scotland"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="ladya",o=["russia"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="lanternas",o=["egypt", "greek", "hungary", "milan", "moors", "papal_states", "portugal", "sicily", "spain", "turks"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="longboat",o=["denmark"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="war galley",o=["egypt", "hungary", "moors", "southern_european", "turks"],c="ship",k="light",g=false,castle=true,rec=true}
 {n="pirate ship",o=["slave"],c="ship",k="light",g=false,castle=false,rec=false}
 {n="merc galley",o=["slave"],c="ship",k="light",g=false,castle=false,rec=false}
 {n="merc cog",o=["slave"],c="ship",k="light",g=false,castle=false,rec=false}
 {n="Mailed Knights",o=["england", "france", "hre", "milan", "normans", "papal_states", "portugal", "scotland", "sicily", "slave", "spain", "venice"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Feudal Knights",o=["denmark", "england", "france", "hre", "hungary", "milan", "papal_states", "portugal", "scotland", "slave", "spain", "venice"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Norman Knights",o=["sicily", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="English Knights",o=["england", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Chivalric Knights",o=["denmark", "france", "sicily", "slave", "spain"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Portuguese Knights",o=["portugal"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Imperial Knights",o=["hre", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Noble Knights",o=["france"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Lancers",o=["france"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Gothic Knights",o=["hre"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Demi Lancers",o=["england"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Gendarmes",o=["france", "spain"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Italian MAA",o=["milan", "papal_states", "slave", "venice"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Broken Lances",o=["milan", "papal_states", "venice"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Famiglia Ducale",o=["milan"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Italian Cavalry Militia",o=["milan", "papal_states", "sicily", "venice"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Druzhina",o=["russia"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Tsars Guard",o=["russia"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="EE Cavalry Militia",o=["russia"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Kataphractoi",o=["byzantium"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Byzantine Lancers",o=["byzantium", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Latinkon",o=["byzantium"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="E Chivalric Knights",o=["hungary", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Royal Banderium",o=["hungary"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Polish Nobles",o=["poland", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Polish Knights",o=["poland", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Polish Guard",o=["poland"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Polish Retainers",o=["poland"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Conquistadores",o=["portugal", "spain"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Huscarls",o=["denmark", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Armored Clergy",o=["denmark"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="NE Bodyguard",o=["denmark", "england", "france", "hre", "hungary", "normans", "poland", "scotland", "slave"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="NE Late Bodyguard",o=["denmark", "england", "france", "hre", "hungary", "poland", "scotland"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="SE Bodyguard",o=["milan", "papal_states", "portugal", "sicily", "spain", "venice"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="SE Late Bodyguard",o=["milan", "papal_states", "portugal", "sicily", "spain", "venice"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="EE Bodyguard",o=["russia"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="EE Late Bodyguard",o=["russia"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Greek Bodyguard",o=["byzantium"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Knights Templar",o=["denmark", "england", "france", "hungary", "milan", "papal_states", "poland", "scotland", "sicily", "venice"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Knights Hospitaller",o=["denmark", "england", "france", "hungary", "milan", "papal_states", "poland", "scotland", "sicily", "venice"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Merchant Cavalry Militia",o=["denmark", "england", "france", "hre", "hungary", "poland", "portugal", "scotland", "spain"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Teutonic Knights",o=["hre"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Knights of Santiago",o=["portugal", "spain"],c="cavalry",k="heavy",g=false,castle=false,rec=true}
 {n="Greek Militia Cavalry",o=["byzantium"],c="cavalry",k="light",g=false,castle=false,rec=true}
 {n="Mercenary Frankish Knights",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Mercenary German Knights",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Mercenary Knights",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Condottieri",o=["sicily", "slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Serbian Knights",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Crusader Knights",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Mounted Sergeants",o=["france", "hre", "milan", "normans", "papal_states", "sicily", "venice"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Border Horse",o=["scotland", "slave"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Hobilars",o=["england", "slave"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Reiters",o=["hre"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Stradiots",o=["venice"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Hussars",o=["hungary", "poland"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Scouts",o=["denmark"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Albanian Cavalry",o=["slave"],c="cavalry",k="light",g=false,castle=false,rec=false}
 {n="Serbian Hussars",o=["slave"],c="cavalry",k="light",g=false,castle=false,rec=false}
 {n="Alan Light Cavalry",o=["byzantium", "slave", "turks"],c="cavalry",k="light",g=false,castle=false,rec=false}
 {n="Jinetes",o=["portugal", "slave", "spain"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Mounted Crossbowmen",o=["denmark", "hre", "milan", "papal_states", "portugal", "sicily", "spain", "venice"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Kazaks",o=["russia", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Boyar Sons",o=["russia", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Dvor Cavalry",o=["russia"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Cossack Cavalry",o=["russia"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Byzantine Cavalry",o=["byzantium", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Skythikon",o=["byzantium", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Magyar Cavalry",o=["hungary", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Hungarian Nobles",o=["hungary"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Vardariotai",o=["byzantium"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Lithuanian Cavalry",o=["poland", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Polish Shooters",o=["poland", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Cuman Horse Archers",o=["byzantium", "slave"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="Mounted Longbowmen",o=["england"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="French Mounted Archers",o=["france"],c="cavalry",k="missile",g=false,castle=false,rec=true}
 {n="Peasant Archers",o=["denmark", "england", "france", "hre", "milan", "normans", "papal_states", "portugal", "saxons", "scotland", "slave", "spain", "venice"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="S Peasant Archers",o=["byzantium", "hungary", "sicily", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="S Archer Militia",o=["byzantium", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Longbowmen",o=["england", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Yeoman Archers",o=["england"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Sherwood Archers",o=["england"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Highland Archers",o=["scotland", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Noble Highland Archers",o=["scotland"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Peasant Crossbowmen",o=["france", "hre", "milan", "papal_states", "portugal", "slave", "spain", "venice"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Crossbowmen",o=["denmark", "france", "hungary", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Aventurier",o=["france"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Pavise Crossbowmen",o=["hre", "papal_states", "portugal", "sicily", "slave", "spain"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Pavise Crossbow Militia",o=["hungary", "papal_states", "sicily", "slave", "venice"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Genoese Crossbowmen",o=["milan"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Genoese Crossbow Militia",o=["milan"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Scots Guard",o=["france"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Archer Militia",o=["england", "normans", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Crossbow Militia",o=["denmark", "france", "hre", "portugal", "slave", "spain"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Sicilian Muslim Archers",o=["sicily", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Venetian Archers",o=["venice"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="EE Peasant Archers",o=["poland", "russia", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Cossack Musketeers",o=["russia"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="EE Archer Militia",o=["russia", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="EE Crossbow Militia",o=["poland", "russia", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Arquebusiers",o=["denmark", "england", "france", "hre", "hungary", "milan", "papal_states", "poland", "russia", "sicily", "spain", "venice"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Musketeers",o=["milan", "portugal", "spain", "venice"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Trebizond Archers",o=["byzantium", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Byzantine Guard Archers",o=["byzantium"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Bosnian Archers",o=["hungary"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Lithuanian Archers",o=["poland", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Hand Gunners",o=["denmark", "hre", "milan", "papal_states", "poland", "portugal", "sicily", "spain", "venice"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Portuguese Arquebusiers",o=["portugal"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Norse Archers",o=["denmark"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Dismounted Longbowmen",o=["england"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Dismounted French Archers",o=["france"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Dismounted Lithuanian Cavalry",o=["poland"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Welsh Longbowmen",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Pavise Crossbowmen",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Arquebusiers",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Free Company Longbowmen",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Bulgarian Brigands",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Crossbowmen",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Balkan Archers",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Peasants",o=["denmark", "england", "france", "hre", "milan", "normans", "papal_states", "portugal", "saxons", "slave", "spain", "venice"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Southern Peasants",o=["byzantium", "sicily", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Highland Rabble",o=["scotland", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Highlanders",o=["scotland", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Javelinmen",o=["slave", "spain"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Lusitanian Javelinmen",o=["portugal"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Almughavars",o=["portugal", "spain"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Sword and Buckler Men",o=["sicily", "spain"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Swordsmen Militia",o=["portugal", "spain"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="EE Peasants",o=["hungary", "poland", "russia", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Woodsmen",o=["poland", "russia", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="SE Town Militia",o=["byzantium", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Slav Levies",o=["hungary", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Croat Axemen",o=["hungary", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Transilvanian Peasants",o=["hungary", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="EE Town Militia",o=["hungary", "poland"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Viking Raiders",o=["denmark", "slave"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Irish Kerns",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Catalans",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Slav Mercenaries",o=["poland", "slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Pilgrims",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Religious Fanatics",o=["france", "hre", "milan", "papal_states", "slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Flagellants",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Levy Spearmen",o=["england", "slave"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Highland Pikemen",o=["scotland"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Sergeant Spearmen",o=["france", "hre", "milan", "normans", "papal_states", "sicily", "slave", "venice"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Armored Sergeants",o=["england", "france", "hre", "milan", "normans", "papal_states", "sicily", "slave", "venice"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Town Militia",o=["denmark", "england", "france", "hre", "normans", "portugal", "scotland", "slave", "spain"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Spear Militia",o=["denmark", "england", "france", "hre", "normans", "portugal", "scotland", "slave", "spain"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Scots Pike Militia",o=["scotland", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Heavy Pike Militia",o=["scotland"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Tercio Pikemen",o=["spain"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Pikemen",o=["france"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Pike Militia",o=["france", "hre", "milan", "papal_states", "portugal", "sicily", "spain", "venice"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Aventuros",o=["portugal"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="EE Spear Militia",o=["hungary", "poland", "russia", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Byzantine Spearmen",o=["byzantium", "slave"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="SE Spear Militia",o=["byzantium", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Pavise Spearmen",o=["hungary"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="EE Spearmen",o=["poland", "russia"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Peasant Spearmen",o=["saxons"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Italian Militia",o=["milan", "papal_states", "sicily", "slave", "venice"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Italian Spear Militia",o=["milan", "papal_states", "sicily", "slave", "venice"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Papal Guard",o=["papal_states"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Welsh Spearmen",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Flemish Pikemen",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Swiss Pikemen",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Landschneckt Pikemen",o=["hre", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Mercenary Spearmen",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Crusader Sergeants",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Noble Pikemen",o=["scotland"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Armored Swordsmen",o=["england", "slave"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Billmen",o=["england"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Heavy Billmen",o=["england"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Highland Nobles",o=["scotland"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Voulgier",o=["france"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Zweihander",o=["hre"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Noble Swordsmen",o=["scotland"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Forlorn Hope",o=["hre"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Bill Militia",o=["england"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Heavy Bill Militia",o=["england"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Swordstaff Militia",o=["denmark"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Partisan Militia",o=["france"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Halberd Militia",o=["hre", "hungary", "papal_states", "poland", "sicily", "slave"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Venetian Heavy Infantry",o=["venice"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Berdiche Axemen",o=["russia"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Byzantine Infantry",o=["byzantium"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Varangian Guard",o=["byzantium"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Battlefield Assassins",o=["hungary"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Norse Swordsmen",o=["denmark", "slave"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Norse Axemen",o=["denmark"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Obudshaer",o=["denmark"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Feudal Knights",o=["denmark", "england", "france", "hre", "hungary", "milan", "papal_states", "portugal", "scotland", "spain", "venice"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted English Knights",o=["england"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Chivalric Knights",o=["denmark", "france", "spain"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Noble Knights",o=["france"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Imperial Knights",o=["hre"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Gothic Knights",o=["hre"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="English Huscarls",o=["saxons"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Theigns",o=["saxons"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Dismounted Huscarls",o=["denmark"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Conquistadores",o=["portugal", "spain"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Dismounted Portuguese Knights",o=["portugal"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Italian MAA",o=["milan", "papal_states", "sicily", "venice"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Broken Lances",o=["milan", "papal_states", "sicily", "venice"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Swiss Guard",o=["papal_states"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Dismounted Norman Knights",o=["sicily"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Polish Knights",o=["poland"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Polish Nobles",o=["poland"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Dismounted Druchima",o=["russia"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Boyar Sons",o=["russia"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Dvor",o=["russia"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Dismounted E Chivalric Knights",o=["hungary"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Byzantine Lancers",o=["byzantium"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Latinkon",o=["byzantium"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Galloglaich",o=["slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Free Company Men at Arms",o=["slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Dismounted Frankish Knights",o=["slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Dismounted Mercenary Knights",o=["slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Dismounted Mercenary German Knights",o=["slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Turkish Horse Archers",o=["timurids", "turks"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Turkomans",o=["slave", "timurids", "turks"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Sipahis",o=["turks"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Sipahi Lancers",o=["turks"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Quapukulu",o=["turks"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Desert Cavalry",o=["egypt", "moors", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Bedouin Cavalry",o=["slave"],c="cavalry",k="light",g=false,castle=false,rec=false}
 {n="Bedouin Camel Riders",o=["egypt", "slave"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="Arab Cavalry",o=["egypt", "moors", "slave"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Mamluk Archers",o=["egypt", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Mamluks",o=["egypt", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Royal Mamluks",o=["egypt"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Granadine Jinetes",o=["moors", "slave"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Granadine Lancers",o=["moors"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Christian Guard",o=["moors"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Granadine CB Cav",o=["moors"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Camel Gunners",o=["moors"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Tuareg Camel Spearmens",o=["moors", "slave"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Elephants",o=["timurids"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Elephant Artillery",o=["timurids"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Kwarizmian Cavalry",o=["egypt", "mongols", "slave", "timurids", "turks"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="ME Bodyguard",o=["egypt", "moors", "turks"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="ME Late Bodyguard",o=["egypt", "moors", "turks"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Armenian Cavalry",o=["slave", "turks"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Turkopoles",o=["slave"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="Akinjis",o=["slave"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="ME Peasant Archers",o=["egypt", "mongols", "slave", "timurids", "turks"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Turkish Archers",o=["slave", "timurids", "turks"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Ottoman Infantry",o=["turks"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Janissary Archers",o=["turks"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Janissary Musketeers",o=["turks"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Turkish Javelinmen",o=["slave", "turks"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Naffatun",o=["egypt", "mongols", "timurids", "turks"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Desert Archers",o=["egypt", "moors", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Nubian Archers",o=["egypt", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="ME Hand Gunners",o=["moors", "timurids", "turks"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="ME Archer Militia",o=["egypt"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Sudanese Gunners",o=["egypt", "moors"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Sudanese Javelinmen",o=["moors", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="ME Peasant Crossbowmen",o=["moors", "slave"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="ME Crossbow Militia",o=["moors"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Armenian Archers",o=["slave", "turks"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="ME Peasants",o=["egypt", "mongols", "moors", "slave", "timurids", "turks"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Azabs",o=["turks"],c="infantry",k="light",g=false,castle=true,rec=true}
 {n="Kurdish Javelinmen",o=["egypt"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Nubian Spearmen",o=["egypt", "moors", "slave"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="ME Town Militia",o=["mongols", "moors", "slave", "timurids", "turks"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="ME Spear Militia",o=["egypt", "mongols", "moors", "slave", "timurids", "turks"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Berber Spearmen",o=["moors"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Lamtuna Spearmen",o=["moors"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="ME Levy Spearmen",o=["mongols", "slave"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Afghan Javelinmen",o=["timurids"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Sudanese Tribesmen",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Dismounted Arab Cavalry",o=["egypt", "moors"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Dismounted Tuareg",o=["moors"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Ghazis",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Mutatawwi'a",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Janissary Heavy Inf",o=["turks"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Saracen Militia",o=["egypt", "slave", "turks"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="ME Halberd Militia",o=["egypt", "timurids", "turks"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Hashishim",o=["egypt", "moors", "turks"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Tabardariyya",o=["egypt"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Urban Militia",o=["moors"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Dismounted Christian Guard",o=["moors"],c="infantry",k="heavy",g=false,castle=true,rec=true}
 {n="Dismounted Sipahi Lancers",o=["turks"],c="infantry",k="spearmen",g=false,castle=true,rec=true}
 {n="Mongol Horse Archers",o=["mongols"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Mongol Light Lancers",o=["mongols"],c="cavalry",k="light",g=false,castle=true,rec=true}
 {n="Mongol Heavy Archers",o=["mongols", "timurids"],c="cavalry",k="missile",g=false,castle=true,rec=true}
 {n="Mongol Heavy Lancers",o=["mongols", "timurids"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Khan's Guard",o=["mongols", "timurids"],c="cavalry",k="heavy",g=false,castle=true,rec=true}
 {n="Mongol Foot Archers",o=["mongols"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Mongol Infantry",o=["mongols"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Sabadar Militia",o=["timurids"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Mongol Bodyguard",o=["mongols", "timurids"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Dismounted Archers",o=["mongols"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Dismounted Light Lancers",o=["mongols"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Dismounted Heavy Archers",o=["mongols", "timurids"],c="infantry",k="missile",g=false,castle=true,rec=true}
 {n="Dismounted Heavy Lancers",o=["mongols", "timurids"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Aztec Peasants",o=["aztecs", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Aztec Spearmen",o=["aztecs", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=true}
 {n="Aztec Archers",o=["aztecs", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Aztec Spear Throwers",o=["aztecs", "slave"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Aztec Warriors",o=["aztecs", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Jaguar Warriors",o=["aztecs", "slave"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Eagle Warriors",o=["aztecs"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Cuahchiqueh",o=["aztecs"],c="infantry",k="heavy",g=false,castle=false,rec=true}
 {n="Coyote Priests",o=["aztecs"],c="infantry",k="light",g=false,castle=false,rec=true}
 {n="Arrow Warriors",o=["aztecs"],c="infantry",k="missile",g=false,castle=false,rec=true}
 {n="Tlaxcalan Mercenaries",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Tlaxcalan Archers",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Native Mercenaries",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Native Archers",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Native Warriors",o=["slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Aztec Bodyguard",o=["aztecs"],c="infantry",k="heavy",g=true,castle=false,rec=false}
 {n="NE Ballista",o=["denmark", "england", "france", "hre", "milan", "normans", "papal_states", "portugal", "scotland", "sicily", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Ballista",o=["eastern_european"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="GR Ballista",o=["greek"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Ballista",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Ballista",o=["mongols", "timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Catapult",o=["denmark", "england", "france", "hre", "milan", "normans", "papal_states", "portugal", "scotland", "sicily", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Catapult",o=["eastern_european"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="GR Catapult",o=["greek"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Catapult",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Catapult",o=["mongols", "timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Trebuchet",o=["denmark", "england", "france", "hre", "milan", "papal_states", "portugal", "scotland", "sicily", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Trebuchet",o=["eastern_european"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="GR Trebuchet",o=["greek"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Trebuchet",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Trebuchet",o=["mongols", "timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Bombard",o=["denmark", "england", "france", "hre", "milan", "papal_states", "portugal", "scotland", "sicily", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Bombard",o=["eastern_european"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="GR Bombard",o=["greek"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Bombard",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Bombard",o=["mongols", "timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Rocket Launcher",o=["mongols", "timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Grand Bombard",o=["france", "hre", "milan", "portugal", "spain"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Grand Bombard",o=["russia"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Grand Bombard",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Grand Bombard",o=["timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Mortar",o=["england", "papal_states", "scotland", "sicily", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Ribault",o=["denmark", "england", "milan", "papal_states", "portugal", "scotland", "sicily", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Ribault",o=["hungary", "poland"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Culverin",o=["england", "france", "milan", "papal_states", "portugal", "scotland", "spain", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Cannon",o=["denmark", "hre", "sicily"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Cannon",o=["poland", "russia"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Cannon",o=["egypt", "moors", "turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Cannon",o=["timurids"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Serpentine",o=["denmark", "france", "hre"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Serpentine",o=["hungary", "poland"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Basilisk",o=["france", "hre", "portugal", "spain"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="EE Basilisk",o=["hungary", "russia"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="NE Monster Ribault",o=["milan", "venice"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="ME Monster Bombard",o=["turks"],c="siege",k="missile",g=false,castle=true,rec=true}
 {n="AS Monster Bombard",o=["timurids"],c="siege",k="missile",g=false,castle=false,rec=false}
 {n="Carroccio Standard M",o=["milan"],c="siege",k="light",g=false,castle=false,rec=true}
 {n="Carroccio Standard V",o=["venice"],c="siege",k="light",g=false,castle=false,rec=true}
 {n="CE Wagon Fort",o=["hungary", "poland", "slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Gulay Gorod",o=["russia"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Hussites",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Great Cross",o=["papal_states", "slave"],c="siege",k="light",g=false,castle=false,rec=false}
 {n="Welsh Longbowmen Mercs",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Bulgarian Brigands Mercs",o=["slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Irish Kerns Mercs",o=["england", "slave"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Welsh Spearmen Mercs",o=["england", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Flemish Pikemen Mercs",o=["france", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Swiss Pikemen Mercs",o=["france", "slave"],c="infantry",k="spearmen",g=false,castle=false,rec=false}
 {n="Galloglaich Mercs",o=["scotland", "slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Turkomans Mercs",o=["slave"],c="cavalry",k="missile",g=false,castle=false,rec=false}
 {n="Elephants Mercs",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Elephant Artillery Mercs",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Afghan Javelinmen Mercs",o=["slave", "turks"],c="infantry",k="missile",g=false,castle=false,rec=false}
 {n="Sudanese Tribesmen Mercs",o=["egypt", "moors", "slave"],c="infantry",k="light",g=false,castle=false,rec=false}
 {n="Saxon Bodyguard",o=["saxons"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Elephant Rocketeer",o=["slave"],c="cavalry",k="heavy",g=false,castle=false,rec=false}
 {n="Mercenary Ribault",o=["slave"],c="siege",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Monster Ribault",o=["slave"],c="siege",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Monster Bombard",o=["slave"],c="siege",k="missile",g=false,castle=false,rec=false}
 {n="Mercenary Rocket Launcher",o=["slave"],c="siege",k="missile",g=false,castle=false,rec=false}
 {n="Dismounted Crusader Knights",o=["slave"],c="infantry",k="heavy",g=false,castle=false,rec=false}
 {n="Dismounted NE Bodyguard",o=["denmark", "england", "france", "hre", "hungary", "poland", "scotland"],c="infantry",k="heavy",g=true,castle=false,rec=false}
 {n="Duke William",o=["normans"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Rufus",o=["normans"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="King Harold",o=["saxons"],c="infantry",k="heavy",g=true,castle=false,rec=false}
 {n="King Henry",o=["england"],c="infantry",k="heavy",g=true,castle=false,rec=false}
 {n="King Francis",o=["france"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="King Richard",o=["england"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="King Guy",o=["france"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Saladin",o=["egypt"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Hernan Cortes",o=["spain"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Bohemond of Taranto",o=["france"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Qilich Arslan",o=["turks"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="King Wladyslaw",o=["poland"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Grand Master Ulrich",o=["hre"],c="cavalry",k="heavy",g=true,castle=false,rec=false}
 {n="Norman Catapult",o=["normans"],c="siege",k="missile",g=false,castle=false,rec=false}
]
