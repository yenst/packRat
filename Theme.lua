local ADDON, ns = ...

-- Standalone defaults. DaylightUI takes priority when both suites are loaded.
local Theme = {
    bg = { 0.067, 0.067, 0.067, 0.97 },
    barBg = { 0, 0, 0, 0.50 },
    bgRaised = { 0.08, 0.08, 0.08, 0.92 },
    bgHover = { 0.13, 0.13, 0.13, 0.96 },
    inset = { 0.04, 0.04, 0.04, 0.85 },
    input = { 0.02, 0.02, 0.02, 1 },
    border = { 0.20, 0.20, 0.20, 1 },
    borderControl = { 0.25, 0.25, 0.25, 1 },
    hairline = { 1, 1, 1, 0.08 },
    hoverWash = { 1, 1, 1, 0.06 },
    text = { 0.95, 0.95, 0.95, 1 },
    muted = { 1, 1, 1, 0.55 },
    accent = { 0.95, 0.66, 0.23, 1 },
    warn = { 1, 0.71, 0.25, 1 },
    bad = { 1, 0.36, 0.36, 1 },
    font = STANDARD_TEXT_FONT,
    fontFlags = "",
    fontShadow = true,
    ellesmere = false,
    skin = nil,
}
ns.Theme = Theme

local listeners = {}
local skinRegistered = false

local function readColor(c)
    if type(c) ~= "table" then
        return nil
    end
    local r, g, b = c.r or c[1], c.g or c[2], c.b or c[3]
    if type(r) == "number" and type(g) == "number" and type(b) == "number" then
        return r, g, b
    end
end

local function notifyListeners()
    for i = 1, #listeners do
        pcall(listeners[i])
    end
end

-- Some widgets retain a color table between refreshes.
local function setColor(dst, src)
    local r, g, b = readColor(src)
    if r then
        dst[1], dst[2], dst[3], dst[4] = r, g, b, src[4] or 1
    end
end

local function syncDaylight()
    local api = Theme.daylight
    local font = api.Font()
    if type(font) == "string" and font ~= "" then Theme.font = font end
    Theme.fontFlags, Theme.fontShadow = "", true
    setColor(Theme.accent, { api.Accent() })
    local ink = api.Colors and api.Colors() or {}
    setColor(Theme.text, ink.TEXT)
    setColor(Theme.muted, ink.LABEL)
    setColor(Theme.warn, ink.WARN)
    setColor(Theme.bad, ink.BAD)
    local c = api.CardColors and api.CardColors() or {}
    setColor(Theme.bg, c.window)
    setColor(Theme.bgRaised, c.control)
    setColor(Theme.bgHover, c.controlHover)
    setColor(Theme.inset, c.card)
    setColor(Theme.input, c.stage)
    setColor(Theme.border, c.cardEdge)
    setColor(Theme.borderControl, c.cardLit)
    setColor(Theme.hairline, c.line)
    notifyListeners()
end

local function registerDaylight()
    if Theme.daylight then return true end
    local api = type(_G.DaylightUI) == "table" and _G.DaylightUI.API
    if not (type(api) == "table" and api.major == 1 and type(api.Accent) == "function" and type(api.Font) == "function") then
        return false
    end
    Theme.daylight, Theme.ellesmere, Theme.skin = api, false, nil
    if api.On then
        api.On("StyleChanged", syncDaylight, ADDON)
        api.On("Login", syncDaylight, ADDON)
    end
    return true
end

local function syncFromSkin(S)
    if type(S) ~= "table" then
        return
    end
    Theme.ellesmere = true
    if type(S.GetAccentColor) == "function" then
        local ok, r, g, b = pcall(S.GetAccentColor)
        if ok and type(r) == "number" then
            Theme.accent = { r, g, b, 1 }
        end
    end
    if type(S.GetPanelColor) == "function" then
        local ok, r, g, b, a = pcall(S.GetPanelColor)
        if ok and type(r) == "number" then
            Theme.bgRaised = { r, g, b, a or 0.92 }
        end
    end
    if type(S.GetFont) == "function" then
        local ok, path, flags = pcall(S.GetFont)
        if ok and type(path) == "string" and path ~= "" then
            Theme.font = path
            Theme.fontFlags = type(flags) == "string" and flags or ""
            Theme.fontShadow = Theme.fontFlags == ""
        end
    end
end

local function syncFromCore()
    local eui = _G.EllesmereUI
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("EllesmereUI")
    if not (loaded and type(eui) == "table") then
        return
    end
    Theme.ellesmere = true
    local r, g, b = readColor(eui.ELLESMERE_GREEN)
    if r then
        Theme.accent = { r, g, b, 1 }
    end
    if type(eui.GetFontPath) == "function" then
        local ok, path = pcall(eui.GetFontPath, "blizzardSkin")
        if not (ok and type(path) == "string" and path ~= "") then
            ok, path = pcall(eui.GetFontPath, "packRat")
        end
        if ok and type(path) == "string" and path ~= "" then
            Theme.font = path
        end
    end
    if type(eui.GetFontOutlineFlag) == "function" then
        local ok, flags = pcall(eui.GetFontOutlineFlag, "blizzardSkin")
        if ok and type(flags) == "string" then
            Theme.fontFlags = flags
            Theme.fontShadow = flags == ""
        end
    end
end

local function onSkinReady(S)
    if Theme.daylight then return end
    Theme.skin = S
    syncFromSkin(S)
    if type(S.OnLooksChanged) == "function" then
        S.OnLooksChanged(function()
            if Theme.daylight then return end
            syncFromSkin(S)
            notifyListeners()
        end)
    end
    notifyListeners()
end

function Theme.OnChange(fn)
    if type(fn) == "function" then
        listeners[#listeners + 1] = fn
    end
end

function Theme.RegisterSkin()
    if registerDaylight() or skinRegistered then
        return
    end
    local eui = _G.EllesmereUI
    if type(eui) == "table" and type(eui.RegisterSkin) == "function" then
        skinRegistered = true
        eui.RegisterSkin("packRat", onSkinReady)
    end
end

function Theme.Load()
    Theme.RegisterSkin()
    if Theme.daylight then return syncDaylight() end
    if Theme.skin then
        syncFromSkin(Theme.skin)
    else
        syncFromCore()
    end
    notifyListeners()
end

Theme.RegisterSkin()

function Theme.Hex(color)
    return string.format("|cff%02x%02x%02x",
        math.floor(color[1] * 255 + 0.5),
        math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

-- How each action looks in lists, badges and bag icons.
Theme.ACTION = {
    keep = { label = "Keep", color = { 0.60, 0.63, 0.68, 1 }, icon = nil },
    use = { label = "Use", color = { 0.30, 0.80, 0.45, 1 }, icon = "Interface\\RaidFrame\\ReadyCheck-Ready" },
    flag = { label = "Flag", color = { 1, 0.82, 0.25, 1 }, icon = "Interface\\RaidFrame\\ReadyCheck-Waiting" },
    toss = { label = "Toss", color = { 1, 0.36, 0.36, 1 }, icon = "Interface\\RaidFrame\\ReadyCheck-NotReady" },
    unsorted = { label = "-", color = { 0.45, 0.47, 0.52, 1 }, icon = nil },
}

-- Button icons: textures every client has (Classic Era and Forever).
local skinnedButtons = {
    lock = "Interface\\Buttons\\LockButton-Unlocked-Up",
    locked = "Interface\\Buttons\\LockButton-Locked-Up",
    keep = "Interface\\RaidFrame\\ReadyCheck-Ready",
    toss = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
    delete = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
}

local standaloneButtons = {}
for key in pairs(skinnedButtons) do
    standaloneButtons[key] = "Interface\\AddOns\\packRat\\Media\\Icons\\" .. key .. ".tga"
end

function Theme.ButtonIcons()
    return Theme.skin and skinnedButtons or standaloneButtons
end

function Theme.ActionText(action)
    local a = Theme.ACTION[action] or Theme.ACTION.unsorted
    return Theme.Hex(a.color) .. a.label .. "|r"
end

local QUALITY_FALLBACK = {
    [0] = { 0.62, 0.62, 0.62, "ff9d9d9d" },
    [1] = { 1.00, 1.00, 1.00, "ffffffff" },
    [2] = { 0.12, 1.00, 0.00, "ff1eff00" },
    [3] = { 0.00, 0.44, 0.87, "ff0070dd" },
    [4] = { 0.64, 0.21, 0.93, "ffa335ee" },
    [5] = { 1.00, 0.50, 0.00, "ffff8000" },
}

function Theme.QualityHex(quality)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
    if c and c.hex then
        return c.hex
    end
    local fb = QUALITY_FALLBACK[quality or 1] or QUALITY_FALLBACK[1]
    return "|c" .. fb[4]
end

function Theme.QualityBorderColor(quality)
    if not quality or quality < 2 then
        return nil
    end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and type(c.r) == "number" then
        return c.r, c.g, c.b
    end
    local fb = QUALITY_FALLBACK[quality]
    if fb then
        return fb[1], fb[2], fb[3]
    end
    return nil
end
