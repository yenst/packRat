-- Run the whole Baganator and bag triage flow with native Daylight controls.
local events, plugin, accent = {}, {}, 0.4
local shells, buttons, closes = 0, 0, 0
local mover, unlocked
function plugin.RegisterMover(button, key, _, home)
    assert(key == "button" and home[1] and not mover)
    mover = button
    return true
end
DaylightUI = { API = {
    major = 1,
    Font = function() return "DaylightFace" end,
    Accent = function() return accent, 0.8, 0.5 end,
    Colors = function() return { TEXT = { 1, 0.9, 0.8 } } end,
    CardColors = function() return { card = { 0.1, 0.12, 0.14 } } end,
    For = function(owner) assert(owner == "packRat"); return plugin end,
    On = function(event, fn, owner) assert(owner == "packRat" and not events[event]); events[event] = fn end,
    IsUnlocked = function() return unlocked end,
    Button = function(parent)
        buttons = buttons + 1
        local button = CreateFrame("Button", nil, parent)
        button.daylightButton = true
        return button
    end,
    Skin = function(f) shells = shells + 1; return f end,
    Close = function(parent, onClick)
        local button = CreateFrame("Button", nil, parent)
        button:SetScript("OnClick", onClick)
        closes = closes + 1
        return button
    end,
} }

assert(loadfile("tests/smoke.lua"))(function(ns, broker, baganator)
    assert(ns.Theme.font == "DaylightFace" and ns.Theme.accent[1] == accent and ns.Theme.inset[3] == 0.14)
    assert(buttons > 0 and shells > 0 and closes > 0)
    assert(baganator.regions.packrat.daylightButton == true and not mover)
    assert(broker.obj.type == "data source")
    accent = 0.7
    events.StyleChanged()
    assert(ns.Theme.accent[1] == accent)
    -- Without Baganator, only the floating button gets a mover.
    Baganator = nil
    ns.db.settings.floatingButton = false
    ns.Integrations.Setup()
    assert(mover and not mover.shown)
    unlocked = true
    events.UnlockChanged()
    assert(mover.shown and not ns.db.settings.floatingButton)
    unlocked = false
    events.UnlockChanged()
    assert(not mover.shown)
    print("Packrat Daylight UI theme, Baganator, floating launcher and broker tests passed")
end)
