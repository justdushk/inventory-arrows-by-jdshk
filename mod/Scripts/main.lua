-- InventoryArrows: стрелочки порядка в инвентаре работают и тогда, когда включено Toggle Stacking.
-- Либо их можно совсем убрать.
--
-- Как это устроено в игре (0.9.0n): стрелка вызывает propInventory_C:moveIndex(номер, -1 или 1), это
-- меняет местами два соседних предмета. При включённых стопках (а они включены по умолчанию) игра
-- просто выключает кнопки в uicomp_playerInvSlot_C:sel. Мод включает их обратно, а после moveIndex
-- доделывает обмен, чтобы сдвинулась вся стопка: порядок стопок в списке - это порядок их первых предметов.

---------------- настройки ----------------
-- Главный переключатель в игре: Настройки -> Mod Configs -> InventoryArrows -> HideArrows.
-- Это значение берётся при первом запуске и когда ModUtils не установлен.
local HIDE_ARROWS = false -- false: стрелки работают, true: стрелок нет
-------------------------------------------

local VERSION = "1.0.2"
local TAG = "[InventoryArrows] "
local HOOK_SELECT = "/Game/umg/interfaces/ui_playerInventory.ui_playerInventory_C:updSelect"
local HOOK_MOVE = "/Game/objects/propInventory.propInventory_C:moveIndex"
local STATE_FILE = "InventoryArrows.state.txt" -- рядом с exe игры, помнит выбор
local COLLAPSED, SHOWN, SHOWN_TEXT = 1, 0, 4 -- ESlateVisibility
local WIDE, NARROW = 150.0, 50.0 -- ширина колонки с иконкой: со стрелками и без

local hideArrows = HIDE_ARROWS
local lastError, busy = nil, false
local inventory = nil -- окно инвентаря, запоминаем из хука

local function log(s) print(TAG .. s .. "\n") end
local function valid(o) return o ~= nil and o:IsValid() end

local function guarded(f)
    return function(...)
        local ok, err = pcall(f, ...)
        if not ok and tostring(err) ~= lastError then
            lastError = tostring(err)
            log("ОШИБКА: " .. lastError)
        end
    end
end

---------------- вид таблицы ----------------

-- Без стрелок иконка растянулась бы на их место, поэтому сужаем её колонку и сдвигаем название
local function layout(slot, hidden)
    local vis = hidden and COLLAPSED or SHOWN
    if slot.Button_u:GetVisibility() == vis then return end
    slot.Button_u:SetVisibility(vis)
    slot.Button_d:SetVisibility(vis)
    local width = hidden and NARROW or WIDE
    slot.Button_u:GetParent().Slot:SetSize({ X = width, Y = 0.0 })
    slot.txt_nm:GetParent().Slot:SetPosition({ X = width, Y = 0.0 })
    slot.Button_action.Slot:SetPosition({ X = width, Y = 0.0 })
end

-- Шапка и вертикальные линии лежат в окне отдельно от строк, двигаем их так же
local drawnFor, drawnHidden = nil, false

local function layoutTable(ui, hidden)
    local address = ui:GetAddress()
    if address ~= drawnFor then drawnFor, drawnHidden = address, false end -- новое окно, вид обычный
    if drawnHidden == hidden then return end
    drawnHidden = hidden

    local width = hidden and NARROW or WIDE
    local function children(panel)
        local out = {}
        for i = 0, panel:GetChildrenCount() - 1 do
            local w = panel:GetChildAt(i)
            out[w:GetFName():ToString()] = w
        end
        return out
    end
    local function move(w) if w then w.Slot:SetPosition({ X = width, Y = 0.0 }) end end

    local body = children(ui.ScrollBox_75:GetParent())
    move(body.Image) -- рамка колонки "Предмет"
    move(body.Button_a_disch_1) -- кнопка стопок под ней
    if body.Image_4 then body.Image_4.Slot:SetSize({ X = width, Y = 0.0 }) end -- рамка "Сортировка"
    if not body.CanvasPanel_191 then return log("шапка таблицы не найдена") end

    local head = children(body.CanvasPanel_191)
    move(head.CanvasPanel) -- заголовок "Предмет"
    local sort = head.CanvasPanel_14
    if not sort then return log("заголовок сортировки не найден") end
    sort.Slot:SetSize({ X = width, Y = 64.0 })
    local text = children(sort).TextBlock_12
    if text then text:SetVisibility(hidden and COLLAPSED or SHOWN_TEXT) end -- в узкую колонку не влезет
end

local function refresh(ui)
    inventory = ui
    guarded(layoutTable)(ui, hideArrows)
    local stacked = ui.stackItems
    ui.slots_player:ForEach(function(_, e)
        local slot = e:get()
        if not valid(slot) then return end
        layout(slot, hideArrows)
        if stacked and not hideArrows then
            slot.Button_u:SetIsEnabled(true)
            slot.Button_d:SetIsEnabled(true)
        end
    end)
end

---------------- перемещение стопок ----------------

-- Номера первых предметов стопок в том порядке, в каком они на экране.
-- Лишние строки игра не удаляет, а прячет, поэтому берём столько, сколько стопок
local function firstItems(ui)
    local out, slots = {}, ui.slots_player
    for i = 1, #ui.amounts_player do out[i] = slots[i].id end
    return out
end

-- Срабатывает после обмена соседних предметов, но до перерисовки списка
local function onMove(self, idParam, addParam)
    if busy then return end
    local ui, inv = inventory, self:get()
    if not valid(ui) or not ui.stackItems then return end
    if ui.as_player.propInventory:GetAddress() ~= inv:GetAddress() then return end
    local id, add = idParam:get(), addParam:get()
    if add ~= 1 and add ~= -1 then return end

    local first = firstItems(ui)
    local at
    for i, n in ipairs(first) do if n == id then at = i end end
    local other = at and first[at + add]
    if not other or other == id + add then return end -- край списка, либо игра уже всё сделала

    -- вверх: наш предмет сейчас на id-1, меняем его с первым из верхней стопки
    -- вниз: первый из нижней стопки меняем с тем, что сейчас стоит на нашем старом месте
    local from, to = id - 1, other
    if add == 1 then from, to = other, id end
    busy = true
    local ok, err = pcall(function() inv:moveIndex(from, to - from, {}) end)
    busy = false
    if not ok then error(err) end
end

---------------- Mod Configs (мод ModUtils) ----------------

local MU = "/Game/Mods/ModUtils/"
local HOOK_CHECKBOX = MU .. "Widgets/ModUtils_Config.ModUtils_Config_C:SyncConfigValue"
local HANDLER_CLASS = MU .. "Handlers/ModUtils_ConfigHandler.ModUtils_ConfigHandler_C"
local LIBRARY = MU .. "ModUtils_FunctionLibrary.Default__ModUtils_FunctionLibrary_C"
local SECTION, NAME, TYPE_BOOL = "InventoryArrows", "HideArrows", 0

local handler, menuLogged = nil, false
local saved = false -- был ли файл с выбором

-- Обработчик настроек свой на каждой карте (и в главном меню), поэтому пункт добавляем каждому новому
local function connectMenu()
    if not valid(StaticFindObject(HANDLER_CLASS)) then return end
    local found = FindFirstOf("ModUtils_ConfigHandler_C")
    if not valid(found) then return end
    handler = found
    found:AddConfigs({ {
        Section_30_E8DABFC24471169B38B1219B8873021A = SECTION,
        Subsection_34_19573E324E5C774589CAD8BC1EA79690 = "",
        Name_36_4122B5224C093BF5803D6B81E4BDD329 = NAME,
        Type_18_A7A46C38447F821926234B9D6E5A03BF = TYPE_BOOL,
        Value_19_82A7E3614420DEA1B816B398E4CA7B48 = tostring(HIDE_ARROWS),
    } })
    found:TrySetDefaultConfigs() -- запишет значение, только если его ещё нет
    if not menuLogged then
        menuLogged = true
        log("пункт добавлен в Mod Configs")
    end
end

local function setHidden(hide)
    if hide == hideArrows then return end
    hideArrows = hide
    log("стрелки " .. (hide and "спрятаны" or "показаны"))
    if valid(inventory) then refresh(inventory) end
end

local function loadState()
    local f = io.open(STATE_FILE, "r")
    if not f then return end
    local text = f:read("a")
    f:close()
    saved = true
    hideArrows = text:find("hide") ~= nil
end

local function saveState()
    local f = io.open(STATE_FILE, "w")
    if not f then return end
    f:write(hideArrows and "hide" or "show")
    f:close()
end

-- ModUtils вызывает SyncConfigValue, когда рисует строку настройки, и после каждого клика по ней.
-- Галочка в этот момент уже стоит правильно, поэтому читаем прямо её
local function onCheckbox(self)
    local row = self:get()
    if row.Section:ToString() ~= SECTION or row.Name:ToString() ~= NAME then return end
    setHidden(row.BoolWidget:IsChecked())
    pcall(saveState)
end

-- Запасной путь для первого запуска: спросить у ModUtils.
-- Ответ Found через UE4SS не доходит (в логе nil), а Value приходит верный, поэтому смотрим только на него
local asked = false
local function askOnce()
    if asked then return end
    asked = true
    local lib = StaticFindObject(LIBRARY)
    if not valid(lib) then return log("библиотека ModUtils не найдена") end
    local out = {} -- одна таблица на оба ответа: UE4SS всё равно пишет их в первую
    lib:GetConfig(SECTION, "", NAME, TYPE_BOOL, handler, out, out)
    local value = out.Value and out.Value:ToString() or ""
    if not saved then setHidden(value:lower() == "true") end
end

---------------- подключение ----------------

local hooked = false
local function connectInventory()
    if hooked then return end
    if not valid(StaticFindObject(HOOK_SELECT)) or not valid(StaticFindObject(HOOK_MOVE)) then return end
    hooked = true -- заранее, чтобы при ошибке не пробовать по кругу
    RegisterHook(HOOK_SELECT, guarded(function(self) refresh(self:get()) end))
    RegisterHook(HOOK_MOVE, guarded(onMove))
    log("инвентарь подключён")
end

local checkboxHooked = false
local function connectCheckbox()
    if checkboxHooked or not valid(StaticFindObject(HOOK_CHECKBOX)) then return end
    checkboxHooked = true
    RegisterHook(HOOK_CHECKBOX, guarded(onCheckbox))
    log("галочка подключена")
end

pcall(loadState)

LoopInGameThreadWithDelay(1000, function()
    guarded(connectInventory)()
    guarded(connectCheckbox)()
    guarded(function()
        if not valid(handler) then connectMenu() end
        if valid(handler) then askOnce() end
    end)()
end)

log(VERSION .. " загружен")
