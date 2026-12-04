# Changelog

## 1.7.3
- **Fixed WoW Forever smelting & trainer required skills:** corrected 10 recipes whose required skill came from Retail/Cataclysm instead of WoW Forever (Smelt Tin `65`, Smelt Bronze `65`, Smelt Iron `125`, Smelt Gold `155`, Smelt Steel `165`, Smelt Mithril `175`, Smelt Truesilver `230`, Smelt Thorium `250`, Inlaid Mithril Cylinder Plans `205`, Gnomish Rocket Boots `225`) and added **Smelt Azerothium** (`275`).

## 1.7.2
- **Built-in trainer recipe required skills:** trainer recipes now show their required skill level out of the box without needing **All The Things** installed.
- **Fixed starter & yellow-on-learn skill colors:** auto-learned starter recipes (like Linen Bandage, Rough Dynamite, Bolt of Linen Cloth, and Rough Sharpening Stone) now show skill **1** in orange before their yellow threshold, and recipes that are already yellow or green when learned (like SAF-T Dynamite at 25) show their starting number in yellow or green instead of orange.

## 1.7.1
- **Trainer recipe required skills (with All The Things):** recipes taught by trainers now show their orange required skill level in both the Shift tooltip and the recipe browser (and sort by it in the browser) when **All The Things** is installed.

## 1.7.0
- **Recipe browser window:** click the new minimap button (or type `/matsforever`, `/mf`, or `/mats`) to browse all crafting materials and every recipe that uses them, without the tooltip's 10-recipe limit.
- **Material & recipe filters:** search materials (or Shift-click an item into the search box, or type `/mf <material>`), filter to materials **In bags**, filter recipes by name, profession, **Mine**, or **Hide grey**, and sort by name, profession, material quantity, or skill level.
- **Materials on recipe tooltips:** hovering any recipe in the browser lists every material it needs, with icons, rarity colors, quantities, and how many you have in your bags.
- **Minimap button:** left-click to open the browser, right-click for options, or toggle it in Options or with `/mf minimap`. `/mf options` opens settings directly.

## 1.6.0
- **Recipe name color option:** choose in `/matsforever` whether recipe names in the Shift list are colored by **Skill-up difficulty** (default) or **Item rarity** (common, uncommon, rare, epic, and legendary).

## 1.5.1
- Fixed: leveling a profession updates your skill on tooltips right away, and racial or bonus skill modifiers (like Gnome Engineering) now count toward your displayed skill and recipe difficulty colors.
- Fixed: recipes unavailable on your game client are filtered out before counting "and N more" in the Shift recipe list.
- Fixed: characters with no learned professions no longer re-scan their skill list repeatedly on every tooltip hover.

## 1.5.0
- **Known recipes marked:** in the Shift recipe list, recipes your character already knows show a green checkmark.
- **Live recipe colors:** for your own professions, each recipe's name is colored orange, yellow, green or grey based on your current skill level.
- **Shorter slash commands:** `/mf` and `/mats` now open the options alongside `/matsforever`.
- Fixed: recipes whose yellow, green and grey skill thresholds overlap no longer repeat the same number twice.

## 1.4.0
- New: in the Shift recipe list, each recipe shows the icon of the item it makes, so you can spot a recipe without reading every name. Recipes that make no item, like enchants, show the recipe's own icon.

## 1.3.2
- Fixed: after you opened Mats Forever's options, the game's own options could show the error "AddOn 'MatsForever' tried to call the protected function 'IsUserOAuthed()'".

## 1.3.1
- Fixed an error when opening the options during combat ("tried to call the protected function 'OpenSettingsPanel()'"). The options now open as soon as the fight ends.

## 1.3.0
- New: in your own professions, a long Shift recipe list leaves out the recipes that are already grey for you, so it starts at the ones that still give skill-ups. A line says how many were left out.
- A profession with up to 15 recipes for the material now lists them all, instead of 10 and "and 2 more".

## 1.2.0
- New: in the Shift recipe list, your own professions show your current skill at the end of their row, so you can compare it with the recipes' levels.
- Fixed: a few trainer recipes showed a required skill that didn't fit their colors, like Coarse Sharpening Stone needing 75 but turning grey at 55. Those old numbers are gone.
- Recipes that need more skill than where they turn yellow no longer list the colors you're already past when you learn them.

## 1.1.0
- The tooltip line now starts with **Mat For:** instead of "Used by:".
- New: an **Only my professions** option leaves out professions your character doesn't have. Materials none of your professions use get no line.

## 1.0.0
- First release: a crafting material's tooltip shows which professions use it and in how many recipes, like `Used by: Engineering (6), Blacksmithing (3), First Aid (2), Tailoring (1)` on Linen Cloth. Each profession shows its icon, and your own come first, in green.
- Hold **Shift** to see the recipes themselves, how many of the material each one takes, and their skill levels in the recipe colors: the skill a recipe needs (orange, for recipes learned from a recipe item), then where it turns yellow, green and grey.
- Covers every profession, including the recipes new to WoW Forever, whether or not your character has learned them.
- `/matsforever` opens the options.
