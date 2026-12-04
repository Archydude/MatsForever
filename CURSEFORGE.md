# Mats Forever: CurseForge upload sheet

What to type into each CurseForge field, ready to copy and paste. The steps for a first upload and for releasing an update are in [UPLOADING.md](../UPLOADING.md).

Update this sheet with every release: the zip, the display name and the changelog, and rewrite the description so it covers everything in the new version.

## A. Project form

**Project name**
```
Mats Forever
```

**Summary**
```
See which professions use any crafting material, and in how many recipes, right on its tooltip. Hold Shift for the recipes.
```

**Main category:** `Professions`
**Additional categories:** `Tooltip`

**License:** `MIT License`

**Logo / avatar:** `MatsForever\images\logo-v1.png` (an open golden recipe book over linen, leather, copper ore, a vial and herbs)

**Description** (paste everything between the lines)

---
```markdown
## Keep it or sell it?

Mats Forever shows on every crafting material's tooltip which professions use it, **how many recipes** each has for it, and with Shift held, **the recipes themselves** with their skill levels. You know what a material is worth the moment you loot it.

Example, on Linen Cloth: `Mat For: Engineering (6), Blacksmithing (3), First Aid (2), Tailoring (1)`

### Hold Shift for the recipes
Hold **Shift** on a material to see each profession's recipes, easiest first, with **item icons**, material counts and **skill levels** (orange required skill, then yellow, green and grey). Your own professions show **your skill**, mark **known recipes** with a green checkmark, skip already-grey recipes on long lists, and color recipe names live by difficulty or **item rarity**.

### Recipe browser & minimap button
Click the minimap button (or type `/matsforever`, `/mf`, `/mats`) to browse all crafting materials and recipes in one window without the tooltip's 10-recipe cap. Search materials (or Shift-click items in, or type `/mf linen cloth`), filter to **In bags**, **Mine**, or **Hide grey**, sort by name, profession, quantity, or skill, and hover any recipe to see every material it needs (with your bag counts) or Shift-click to link.

### Your professions first
Each profession shows its icon, and yours come first in green. Turn on **Only my professions** to hide the rest.

### Every profession, every recipe
- **All professions count**, including Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Leatherworking, Tailoring, Mining smelting, Poisons, and the new Herbalism, Skinning and Fishing crafts.
- **Unlearned recipes and WoW Forever recipes count too** (like Peacebloom for First Aid potions, Cooking teas and Herbalism incense).

### Everywhere you see items
Bags, bank, the auction house, mail, loot windows, chat links and recipe windows, in your game's language.

### Good to know
- Made for **WoW Forever**. A big game update that adds recipes may need an update here to show them.
- Right-click the minimap button (or `/mf options`) for settings; `/mf minimap` toggles the button.

This addon was made with AI.

**Feedback, suggestions, and bug reports are welcome** in the comments or by sending me a message on Discord.
```
---

**Source / Issues links:** `https://github.com/Archydude/MatsForever` and `https://github.com/Archydude/MatsForever/issues`

## B. Upload File form

**File:** `dist\MatsForever-1.7.3.zip`

**Display name**
```
Mats Forever 1.7.3
```

**Release type:** `Release`

**Game versions:** Forever `1.60.1`.

**Changelog** (paste only the newest part; paste older parts too if they never went up)
```markdown
1.7.3
- **Fixed WoW Forever smelting & trainer required skills:** corrected 10 recipes whose required skill came from Retail/Cataclysm instead of WoW Forever (Smelt Tin `65`, Smelt Bronze `65`, Smelt Iron `125`, Smelt Gold `155`, Smelt Steel `165`, Smelt Mithril `175`, Smelt Truesilver `230`, Smelt Thorium `250`, Inlaid Mithril Cylinder Plans `205`, Gnomish Rocket Boots `225`) and added **Smelt Azerothium** (`275`).

1.7.2
- **Built-in trainer recipe required skills:** trainer recipes now show their required skill level out of the box without needing **All The Things** installed.
- **Fixed starter & yellow-on-learn skill colors:** auto-learned starter recipes (like Linen Bandage, Rough Dynamite, Bolt of Linen Cloth, and Rough Sharpening Stone) now show skill **1** in orange before their yellow threshold, and recipes that are already yellow or green when learned (like SAF-T Dynamite at 25) show their starting number in yellow or green instead of orange.

1.7.1
- **Trainer recipe required skills (with All The Things):** recipes taught by trainers now show their orange required skill level in both the Shift tooltip and the recipe browser (and sort by it in the browser) when **All The Things** is installed.

1.7.0
- **Recipe browser window:** click the new minimap button (or type `/matsforever`, `/mf`, or `/mats`) to browse all crafting materials and every recipe that uses them, without the tooltip's 10-recipe limit.
- **Material & recipe filters:** search materials (or Shift-click an item into the search box, or type `/mf <material>`), filter to materials **In bags**, filter recipes by name, profession, **Mine**, or **Hide grey**, and sort by name, profession, material quantity, or skill level.
- **Materials on recipe tooltips:** hovering any recipe in the browser lists every material it needs, with icons, rarity colors, quantities, and how many you have in your bags.
- **Minimap button:** left-click to open the browser, right-click for options, or toggle it in Options or with `/mf minimap`. `/mf options` opens settings directly.

1.6.0
- **Recipe name color option:** choose in `/matsforever` whether recipe names in the Shift list are colored by **Skill-up difficulty** (default) or **Item rarity** (common, uncommon, rare, epic, and legendary).

1.5.1
- Fixed: leveling a profession updates your skill on tooltips right away, and racial or bonus skill modifiers (like Gnome Engineering) now count toward your displayed skill and recipe difficulty colors.
- Fixed: recipes unavailable on your game client are filtered out before counting "and N more" in the Shift recipe list.
- Fixed: characters with no learned professions no longer re-scan their skill list repeatedly on every tooltip hover.

1.5.0
- **Known recipes marked:** in the Shift recipe list, recipes your character already knows show a green checkmark.
- **Live recipe colors:** for your own professions, each recipe's name is colored orange, yellow, green or grey based on your current skill level.
- **Shorter slash commands:** `/mf` and `/mats` now open the options alongside `/matsforever`.
- Fixed: recipes whose yellow, green and grey skill thresholds overlap no longer repeat the same number twice.

1.4.0
- New: in the Shift recipe list, each recipe shows the icon of the item it makes, so you can spot a recipe without reading every name. Recipes that make no item, like enchants, show the recipe's own icon.
```
