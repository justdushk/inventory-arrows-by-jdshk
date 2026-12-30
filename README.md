# InventoryArrows

Makes the up and down arrows next to items in the inventory work while stacking is on. Or hides them.

Made for **Voices of the Void Alpha 0.9.0n**.

The game turns these arrows off while **Toggle Stacking** is ON, and it is ON by default. With this mod an arrow moves the whole stack one place up or down.

**Arrows work with stacking on** (default)

![Inventory with working arrows and stacking on](https://raw.githubusercontent.com/justdushk/inventory-arrows-by-jdshk/99683223d1389c48c91436c5d6d27efdea2f1c60/arrows-on-stacking.png)

**Arrows hidden** (HideArrows is on)

![Inventory without arrows](https://raw.githubusercontent.com/justdushk/inventory-arrows-by-jdshk/99683223d1389c48c91436c5d6d27efdea2f1c60/arrows-off.png)

## Settings

**Settings -> Mod configs -> InventoryArrows -> HideArrows**

- off (default): the arrows work.
- on: the arrows are gone and the column shrinks to the icons.

The menu page comes from [ModUtils](https://thunderstore.io/c/voices-of-the-void/p/acitulen/ModUtils/), which starts only together with a mod that uses it (DigitalMapV2, OmniVision, DebugMod). Without it the mod still works, and the setting is at the top of `Scripts/main.lua`.

The order of items is kept in your save, same as with the game's own arrows.

Something is wrong? Look for lines with `[InventoryArrows]` in `UE4SS.log` and include them in your report.

---

# На русском

Стрелочки вверх и вниз возле предметов в инвентаре начинают работать при включённых стопках. Либо их можно убрать.

Игра сама выключает стрелки, пока стоит **Toggle Stacking: ON**, а он включён по умолчанию. С модом стрелка двигает всю стопку на одно место.

Переключатель: **Настройки -> Mod Configs -> InventoryArrows -> HideArrows**. Выключен - стрелки работают, включён - стрелок нет.

Эту страницу настроек добавляет ModUtils, и запускается он только вместе с модом, которому нужен (DigitalMapV2, OmniVision, DebugMod). Без него мод тоже работает, а настройка лежит в начале `Scripts/main.lua`.

Порядок предметов хранится в сейве, как и у обычных стрелок игры.
