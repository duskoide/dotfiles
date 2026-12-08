-- Shows niri's live transform for the panel; nothing is stored or persisted.
-- Touch/tablet input follows because config.kdl maps them to this output.
local OUTPUT = "eDP-1"
local PORTRAIT = "90" -- "270" if portrait should face the other way

local busy = false
local changing = false
local state = "unknown" -- "landscape" | "portrait" | "other" | "error"
local current = nil
local lastError = "Checking niri output…"

local function render()
    local land, port = state == "landscape", state == "portrait"
    local ok = land or port or state == "other"
    barWidget.setGlyph(port and "device-mobile" or (ok and "device-laptop" or "device-mobile-exclamation"))
    barWidget.setText(changing and "Rotate …" or (port and "Portrait" or (land and "Landscape"
        or (state == "other" and ("Rotated " .. tostring(current)) or "Rotate !"))))
    local color = port and "primary" or (ok and "on_surface_variant" or "error")
    barWidget.setColor(color)
    barWidget.setGlyphColor(color)
    barWidget.setTooltip(ok and (OUTPUT .. " is " .. (port and "portrait" or (land and "landscape" or ("transform " .. tostring(current))))
        .. ". Click to switch to " .. (land and "portrait" or "landscape") .. "." .. string.char(10)
        .. "Temporary: resets to config.kdl on login or config reload.") or lastError)
end

local function fail(message, notify)
    state, lastError = "error", message
    if notify then noctalia.notify("Screen Rotate", message) end
end

local function status(notify)
    local accepted = noctalia.runAsync({ "niri", "msg", "--json", "outputs" }, function(result)
        busy, changing = false, false
        local decoded = noctalia.json.decode(result.stdout or "")
        local out = type(decoded) == "table" and decoded[OUTPUT] or nil
        local t = type(out) == "table" and type(out.logical) == "table" and out.logical.transform or nil
        if result.exitCode ~= 0 or result.timedOut or type(t) ~= "string" then
            fail("Cannot read " .. OUTPUT .. " from niri. Is niri running and the output connected?", notify)
        else
            current = string.lower(t) -- niri reports "Normal", "90", "Flipped90", …
            state = (current == "normal") and "landscape" or ((current == "90" or current == "270") and "portrait" or "other")
            lastError = ""
        end
        render()
    end)
    if not accepted then
        busy, changing = false, false
        fail("Could not launch niri msg.", notify)
        render()
    end
end

local function set(target)
    if busy then return end
    busy, changing = true, true
    render()
    local accepted = noctalia.runAsync({ "niri", "msg", "output", OUTPUT, "transform", target }, function(result)
        if result.exitCode ~= 0 or result.timedOut then
            busy, changing = false, false
            fail("niri refused transform " .. target .. ": " .. tostring(result.stderr or ""), true)
            render()
        else
            status(true)
        end
    end)
    if not accepted then
        busy, changing = false, false
        fail("Could not launch niri msg.", true)
        render()
    end
end

local function toggle()
    if busy then return end
    if state == "landscape" then set(PORTRAIT) else set("normal") end
end

function update()
    noctalia.setUpdateInterval(5000)
    if busy then return end
    busy = true
    status(false)
end

function onClick()
    toggle()
end

function onIpc(event)
    if event == "toggle" then toggle()
    elseif event == "portrait" then set(PORTRAIT)
    elseif event == "landscape" then set("normal")
    elseif event == "status" and not busy then busy = true; status(false) end
end

render()
