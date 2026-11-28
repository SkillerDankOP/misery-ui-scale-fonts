
local TAG = "[MiseryInterface] "
local function log(message) print(TAG .. message .. "\n") end

local FONTS = {
    roboto = { path = "/Engine/EngineFonts/Roboto.Roboto", face = "Regular", bold = "Bold" },
    oldtimer = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Oldtimer-GOPpg_Font.Oldtimer-GOPpg_Font", face = "Default" },
    ithaca = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Legacy/Ithaca_Font.Ithaca_Font", face = "Default" },
    capture = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Capture_it_Font.Capture_it_Font", face = "Default" },
    retro = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Legacy/RetroFont_Font.RetroFont_Font", face = "Default" },
}

local LAYOUT_WIDGETS = {
    "BP_CharacterInvList", "BP_CharacterEquipment", "BP_ExtCharacterEquipment", "BP_VendorList",
    "BP_ExtCraftingMenu", "BP_ExtCookingMenu", "BP_VenderMenu",
}

local settings = Hub.settings({
    title = "Interface",
    translate = Hub.translate({
        ru = {
            ["Interface"] = "Интерфейс",
            ["UI size"] = "Размер интерфейса",
            ["Scale inventory"] = "Масштабировать инвентарь",
            ["Text size"] = "Размер текста",
            ["Font"] = "Шрифт",
            ["Game default"] = "Как в игре",
            ["Keep title font"] = "Шрифт заголовков как в игре",
        },
    }),
    { key = "ui_size", label = "UI size", type = "number", min = 0.5, max = 1.5, step = 0.05, default = 1.0, display = "percent" },
    { key = "shrink_layout", label = "Scale inventory", type = "toggle", default = true },
    { key = "text_size", label = "Text size", type = "number", min = 0.6, max = 1.6, step = 0.05, default = 1.0, display = "percent" },
    {
        key = "font", label = "Font", type = "choice", default = "game",
        choices = {
            { value = "game", label = "Game default" }, { value = "roboto", label = "Roboto" },
            { value = "oldtimer", label = "Oldtimer" }, { value = "ithaca", label = "Ithaca" },
            { value = "capture", label = "Capture It" }, { value = "retro", label = "Retro" },
        },
    },
    { key = "keep_title_font", label = "Keep title font", type = "toggle", default = true },
})

local TITLE_FONT = "Capture_it_Font"

local function valid(object)
    if object == nil then return false end
    local ok, result = pcall(function() return object:IsValid() end)
    return ok and result == true
end

local function try(fn)
    local ok, result = pcall(fn)
    if ok then return result end
end

local function applyScale()
    local ui = StaticFindObject("/Script/Engine.Default__UserInterfaceSettings")
    if valid(ui) then ui.ApplicationScale = settings.ui_size end
end

local layout = { hud = nil, original = {}, applied = nil }

local function playerHud()
    for _, inventory in ipairs(FindAllOf("BP_PlayerInventory_C") or {}) do
        if valid(inventory) then
            local name = try(function() return inventory:GetFullName() end) or ""
            if not name:find("Default__", 1, true) then
                local hud = try(function() return inventory.PlayerHUD end)
                if valid(hud) then return hud end
            end
        end
    end
end

local function applyLayout(force)
    local hud = playerHud()
    if not hud then return end
    local address = hud:GetAddress()
    if layout.hud ~= address then layout.hud, layout.original, layout.applied = address, {}, nil end
    local factor = settings.shrink_layout and math.min(settings.ui_size, 1.0) or 1.0
    if layout.applied == factor and not force then return end
    local function scaled(value) return 0.5 + (value - 0.5) * factor end
    for _, name in ipairs(LAYOUT_WIDGETS) do
        local widget = try(function() return hud[name] end)
        local slot = valid(widget) and try(function() return widget.Slot end)
        if valid(slot) then
            local base = layout.original[name]
            if not base then
                local anchors, offsets = slot:GetAnchors(), slot:GetOffsets()
                base = {
                    min = { X = anchors.Minimum.X, Y = anchors.Minimum.Y }, max = { X = anchors.Maximum.X, Y = anchors.Maximum.Y },
                    offsets = { Left = offsets.Left, Top = offsets.Top, Right = offsets.Right, Bottom = offsets.Bottom },
                }
                layout.original[name] = base
            end
            slot:SetAnchors({
                Minimum = { X = scaled(base.min.X), Y = scaled(base.min.Y) },
                Maximum = { X = scaled(base.max.X), Y = scaled(base.max.Y) },
            })
            slot:SetOffsets({
                Left = base.offsets.Left * factor, Top = base.offsets.Top * factor,
                Right = base.offsets.Right * factor, Bottom = base.offsets.Bottom * factor,
            })
        end
    end
    layout.applied = factor
end

local text = { originals = {}, fonts = {} }

local function fontAsset(choice)
    local spec = FONTS[choice]
    if not spec then return nil end
    local cached = text.fonts[choice]
    if valid(cached) then return cached, spec end
    local asset = StaticFindObject(spec.path)
    if not valid(asset) and type(LoadAsset) == "function" then asset = try(function() return LoadAsset(spec.path) end) end
    if valid(asset) then
        text.fonts[choice] = asset
        return asset, spec
    end
    log("font not loadable: " .. spec.path)
end

local function textIsDefault()
    return settings.text_size == 1.0 and settings.font == "game"
end

local function isRuntimeText(block)
    local name = try(function() return block:GetFullName() end) or ""
    return name:find("/Engine/Transient.", 1, true) ~= nil and not name:find("Default__", 1, true)
end

local function applyText(block, fresh)
    if not valid(block) or not isRuntimeText(block) then return end
    local address = block:GetAddress()
    local font = block.Font
    if fresh then text.originals[address] = nil end
    local base = text.originals[address]
    if not base then
        if textIsDefault() then return end
        base = { block = block, object = font.FontObject, face = font.TypefaceFontName:ToString(), size = font.Size }
        text.originals[address] = base
    end
    font.Size = math.max(1, math.floor(base.size * settings.text_size + 0.5))
    local asset, spec = fontAsset(settings.font)
    local baseName = valid(base.object) and (try(function() return base.object:GetFName():ToString() end) or "") or ""
    if settings.keep_title_font and baseName == TITLE_FONT then asset = nil end
    if asset then
        font.FontObject = asset
        local face = spec.face
        if spec.bold and base.face:lower():find("bold", 1, true) then face = spec.bold end
        font.TypefaceFontName = FName(face)
    else
        font.FontObject = base.object
        font.TypefaceFontName = FName(base.face)
    end
    block:SetFont(font)
end

local function sweepText()
    local count = 0
    for _, block in ipairs(FindAllOf("TextBlock") or {}) do
        local ok = pcall(applyText, block, false)
        if ok then count = count + 1 end
    end
    log("text sweep " .. count .. " blocks size=" .. settings.text_size .. " font=" .. settings.font)
end

NotifyOnNewObject("/Script/UMG.TextBlock", function(block)
    if textIsDefault() and next(text.originals) == nil then return end
    pcall(applyText, block, true)
end)

settings.onChange(function(changed)
    local textChanged, layoutChanged = false, false
    for _, key in ipairs(changed) do
        if key == "ui_size" then applyScale(); layoutChanged = true end
        if key == "shrink_layout" then layoutChanged = true end
        if key == "text_size" or key == "font" or key == "keep_title_font" then textChanged = true end
    end
    if layoutChanged then applyLayout(true) end
    if textChanged then sweepText() end
end)

Hub.onUnload(function()
    local hud = playerHud()
    if hud and layout.hud == hud:GetAddress() then
        for name, base in pairs(layout.original) do
            local widget = try(function() return hud[name] end)
            local slot = valid(widget) and try(function() return widget.Slot end)
            if valid(slot) then
                pcall(function()
                    slot:SetAnchors({ Minimum = base.min, Maximum = base.max })
                    slot:SetOffsets(base.offsets)
                end)
            end
        end
    end
    for _, base in pairs(text.originals) do
        if valid(base.block) then
            pcall(function()
                local font = base.block.Font
                font.Size, font.FontObject, font.TypefaceFontName = base.size, base.object, FName(base.face)
                base.block:SetFont(font)
            end)
        end
    end
end)

applyScale()
LoopInGameThreadWithDelay(500, function()
    local ok, problem = pcall(applyLayout, false)
    if not ok then log("layout failed: " .. tostring(problem)) end
end)
log("START ui_size=" .. settings.ui_size .. " text_size=" .. settings.text_size .. " font=" .. settings.font)
