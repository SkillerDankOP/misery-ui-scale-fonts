
local TAG = "[MiseryInterface] "
local function log(message) print(TAG .. message .. "\n") end

local FONTS = {
    roboto = { path = "/Engine/EngineFonts/Roboto.Roboto", face = "Regular", bold = "Bold" },
    oldtimer = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Oldtimer-GOPpg_Font.Oldtimer-GOPpg_Font", face = "Default" },
    ithaca = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Legacy/Ithaca_Font.Ithaca_Font", face = "Default" },
    capture = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Capture_it_Font.Capture_it_Font", face = "Default" },
    retro = { path = "/Game/Blueprints/ThirdPerson/WIDGETS/Fonts/Legacy/RetroFont_Font.RetroFont_Font", face = "Default" },
}

local SYSTEM_FONTS = {
    { label = "Arial", file = "arial.ttf", bold = "arialbd.ttf" },
    { label = "Bahnschrift", file = "bahnschrift.ttf" },
    { label = "Calibri", file = "calibri.ttf", bold = "calibrib.ttf" },
    { label = "Candara", file = "Candara.ttf", bold = "Candarab.ttf" },
    { label = "Consolas", file = "consola.ttf", bold = "consolab.ttf" },
    { label = "Constantia", file = "constan.ttf", bold = "constanb.ttf" },
    { label = "Corbel", file = "corbel.ttf", bold = "corbelb.ttf" },
    { label = "Courier New", file = "cour.ttf", bold = "courbd.ttf" },
    { label = "Franklin Gothic", file = "framd.ttf" },
    { label = "Georgia", file = "georgia.ttf", bold = "georgiab.ttf" },
    { label = "Impact", file = "impact.ttf" },
    { label = "Lucida Console", file = "lucon.ttf" },
    { label = "Segoe UI", file = "segoeui.ttf", bold = "segoeuib.ttf" },
    { label = "Tahoma", file = "tahoma.ttf", bold = "tahomabd.ttf" },
    { label = "Times New Roman", file = "times.ttf", bold = "timesbd.ttf" },
    { label = "Trebuchet MS", file = "trebuc.ttf", bold = "trebucbd.ttf" },
    { label = "Verdana", file = "verdana.ttf", bold = "verdanab.ttf" },
}
local FONT_FOLDER = "fonts"
local FALLBACK_FONT = "/Engine/EngineFonts/Roboto.Roboto"
local FONT_SIGNATURES = { ["\0\1\0\0"] = true, ["true"] = true, ["OTTO"] = true }
local REGULAR_WEIGHTS = { [""] = true, regular = true, book = true, normal = true, roman = true }

local function fontFileValid(path)
    local file = io.open(path, "rb")
    if not file then return false end
    local signature = file:read(4)
    file:close()
    return signature ~= nil and FONT_SIGNATURES[signature] == true
end

local function folderFonts()
    local families, order = {}, {}
    for _, file in ipairs(Hub.userFiles and Hub.userFiles(FONT_FOLDER, { "ttf", "otf" }) or {}) do
        local base = file.name:gsub("%.[^.]+$", "")
        local family, weight = base:match("^(.-)[%-_ ]?(%a+)$")
        if not family or family == "" then family, weight = base, "" end
        weight = weight:lower()
        if not REGULAR_WEIGHTS[weight] and weight ~= "bold" then family, weight = base, "" end
        local entry = families[family]
        if not entry then
            entry = { label = family:gsub("[%-_]+", " ") }
            families[family] = entry
            order[#order + 1] = family
        end
        if weight == "bold" then entry.bold = file.path else entry.file = file.path end
    end
    local found = {}
    for _, family in ipairs(order) do
        local entry = families[family]
        entry.file = entry.file or entry.bold
        if fontFileValid(entry.file) then found[#found + 1] = entry end
    end
    return found
end

local FONT_CHOICES = {
    { value = "game", label = "Game default" }, { value = "roboto", label = "Roboto" },
    { value = "oldtimer", label = "Oldtimer" }, { value = "ithaca", label = "Ithaca" },
    { value = "capture", label = "Capture It" }, { value = "retro", label = "Retro" },
}

local function addFileFont(key, label, file, bold)
    if FONTS[key] or not fontFileValid(file) then return end
    if bold and not fontFileValid(bold) then bold = nil end
    FONTS[key] = { file = file, boldFile = bold, face = "Regular", bold = "Bold" }
    FONT_CHOICES[#FONT_CHOICES + 1] = { value = key, label = label }
end

local windowsFonts = (os.getenv("WINDIR") or "C:\\Windows") .. "\\Fonts\\"
for _, font in ipairs(SYSTEM_FONTS) do
    addFileFont("system:" .. font.file:lower(), font.label, windowsFonts .. font.file, font.bold and windowsFonts .. font.bold)
end
for _, font in ipairs(folderFonts()) do
    local key = "file:" .. font.file:match("[^\\/]+$"):lower()
    addFileFont(key, font.label, font.file, font.bold)
end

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
        key = "font", label = "Font", type = "choice", default = "game", choices = FONT_CHOICES,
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

local function numeric(values)
    for _, value in pairs(values) do
        if type(value) ~= "number" then return false end
    end
    return true
end

local function playerHud()
    local inventory = Hub.player()
    local hud = inventory and try(function() return inventory.PlayerHUD end)
    return valid(hud) and hud or nil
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
        local base = valid(slot) and layout.original[name]
        if valid(slot) and not base then
            base = try(function()
                local anchors, offsets = slot:GetAnchors(), slot:GetOffsets()
                return {
                    min = { X = anchors.Minimum.X, Y = anchors.Minimum.Y }, max = { X = anchors.Maximum.X, Y = anchors.Maximum.Y },
                    offsets = { Left = offsets.Left, Top = offsets.Top, Right = offsets.Right, Bottom = offsets.Bottom },
                }
            end)
            if base and numeric(base.min) and numeric(base.max) and numeric(base.offsets) then
                layout.original[name] = base
            else
                base = nil
            end
        end
        if base then
            pcall(function()
                slot:SetAnchors({
                    Minimum = { X = scaled(base.min.X), Y = scaled(base.min.Y) },
                    Maximum = { X = scaled(base.max.X), Y = scaled(base.max.Y) },
                })
                slot:SetOffsets({
                    Left = base.offsets.Left * factor, Top = base.offsets.Top * factor,
                    Right = base.offsets.Right * factor, Bottom = base.offsets.Bottom * factor,
                })
            end)
        end
    end
    layout.applied = factor
end

local text = { originals = {}, fonts = {} }

local function fileFont(choice, spec)
    local name = "MiseryFont_" .. choice:gsub("[^%w]", "_")
    local existing = StaticFindObject("/Engine/Transient." .. name)
    if valid(existing) then return existing end
    local class, outer = StaticFindObject("/Script/Engine.Font"), StaticFindObject("/Engine/Transient")
    if not valid(class) or not valid(outer) then return nil end
    local font = StaticConstructObject(class, outer, FName(name), 0, 0, nil, false, false, nil)
    if not valid(font) then return nil end
    font.FontCacheType = 1
    local entries = font.CompositeFont.DefaultTypeface.Fonts
    local faces = { { spec.face, spec.file }, { spec.bold, spec.boldFile or spec.file } }
    for index, face in ipairs(faces) do
        entries[index] = { Name = FName(face[1]), Font = { FontFilename = face[2], Hinting = 0, LoadingPolicy = 0, SubFaceIndex = 0 } }
    end
    if entries:GetArrayNum() ~= #faces then return nil end
    local fallback = StaticFindObject(FALLBACK_FONT)
    if valid(fallback) then
        pcall(function() font.CompositeFont.FallbackTypeface.Typeface = fallback.CompositeFont.DefaultTypeface end)
    end
    return font
end

local function fontAsset(choice)
    local spec = FONTS[choice]
    if not spec then return nil end
    local cached = text.fonts[choice]
    if cached and valid(StaticFindObject(cached)) then return StaticFindObject(cached), spec end
    local asset
    if spec.file then
        asset = try(function() return fileFont(choice, spec) end)
    else
        asset = StaticFindObject(spec.path)
        if not valid(asset) and type(LoadAsset) == "function" then asset = try(function() return LoadAsset(spec.path) end) end
    end
    if valid(asset) then
        text.fonts[choice] = asset:GetFullName():match("^%S+%s+(.+)$")
        return asset, spec
    end
    log("font not loadable: " .. (spec.file or spec.path))
end

local function textIsDefault()
    return settings.text_size == 1.0 and settings.font == "game"
end

local function isRuntimeText(block)
    local name = try(function() return block:GetFullName() end) or ""
    return name:find("/Engine/Transient.", 1, true) ~= nil and not name:find("Default__", 1, true)
end

local function fontObjectAddress(object)
    return valid(object) and object:GetAddress() or 0
end

local function restyled(base, font)
    local applied = base.applied
    return applied ~= nil and (applied.size ~= font.Size or applied.face ~= font.TypefaceFontName:ToString()
        or applied.object ~= fontObjectAddress(font.FontObject))
end

local function applyText(block, fresh)
    if not valid(block) or not isRuntimeText(block) then return end
    local address = block:GetAddress()
    if fresh then text.originals[address] = nil end
    local font = Hub.ui.structValue(block, "Font", "font")
    if not font then return end
    local base = text.originals[address]
    -- WHY: mods style their labels after creating them, so the font seen at creation is the engine default;
    -- a font that differs from the one we set is the owner's style and becomes the original.
    if base and restyled(base, font) then base = nil end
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
    base.applied = { size = font.Size, face = font.TypefaceFontName:ToString(), object = fontObjectAddress(font.FontObject) }
end

local function pruneText()
    for address, base in pairs(text.originals) do
        if not valid(base.block) then text.originals[address] = nil end
    end
end

local function sweepText()
    pruneText()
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
        local font = valid(base.block) and Hub.ui.structValue(base.block, "Font", "font")
        if font and not try(function() return restyled(base, font) end) then
            pcall(function()
                font.Size, font.FontObject, font.TypefaceFontName = base.size, base.object, FName(base.face)
                base.block:SetFont(font)
            end)
        end
    end
end)

if Hub.events then Hub.events.on("load", function() layout.applied = nil end) end

applyScale()
if not textIsDefault() then sweepText() end
LoopInGameThreadWithDelay(500, function()
    local ok, problem = pcall(applyLayout, false)
    if not ok then log("layout failed: " .. tostring(problem)) end
end)
LoopInGameThreadWithDelay(30000, function() pcall(pruneText) end)
log("START ui_size=" .. settings.ui_size .. " text_size=" .. settings.text_size .. " font=" .. settings.font)
