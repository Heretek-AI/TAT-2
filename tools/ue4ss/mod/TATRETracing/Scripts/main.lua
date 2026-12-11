-- TATRETracing: RE runtime-tracing mod (user-authorized Steam runtime lane).
-- Hooks native UFunctions whose static bodies are exhausted, logs calls:
--   * UTATAISense_Hearing ReportNoiseEvent[WithLoudness] (hearing law)
--   * UOSEInputFunctionLibrary GetKeyTextForInputAction (02-14 glyph winner)
--   * BPUI_InputActionIcon UpdateInputGlyph (02-14 BP side)
-- Plus delayed censuses of StateTreeComponent objects (F08 tick leg).
-- All output goes to UE4SS.log with prefix [TATRETracing].

local function log(msg)
    print("[TATRETracing] " .. tostring(msg))
end

-- CR457 CXcrK: UE4SS v4.0.0 hook params arrive as RemoteUnrealParam
-- wrappers with no tostring decoding (LuaUObject.cpp get() unwraps).
-- Unwrap via get() inside pcall before formatting; a wrapper without a
-- working get() (plain values, census labels, registration errors)
-- falls through to the raw value unchanged.
local function unwrap(v)
    if type(v) ~= "userdata" then return v end
    local ok, r = pcall(function() return v:get() end)
    if ok and r ~= nil then return r end
    return v
end

-- Value-specific formatting: strings pass through, tables keep the
-- pcall'd tostring path, and UObject userdata print their GetName() so
-- the log carries the object identity instead of the wrapper repr.
local function s(v)
    v = unwrap(v)
    if type(v) == "string" then return v end
    if type(v) == "userdata" then
        local ok, name = pcall(function() return v:GetName() end)
        if ok and name ~= nil then
            local ok2, cls = pcall(function() return v:GetClass():GetName() end)
            if ok2 and cls ~= nil then return cls .. "/" .. tostring(name) end
            return tostring(name)
        end
    end
    local ok, r = pcall(function() return tostring(v) end)
    if ok then return r end
    return "<unprintable>"
end

local function try_hook(path, pre, post)
    local ok, err = pcall(function() RegisterHook(path, pre, post) end)
    log("hook " .. path .. " -> " .. (ok and "OK" or ("FAIL " .. s(err))))
end

-- CR457 CXcrT: UE4SS passes the implicit Context (object) FIRST, then the
-- reflected params in declaration order -- WorldContext is the first
-- reflected param, so callbacks need a slot for it before the real ones.
-- Hearing law: ReportNoiseEvent(WorldContext, Tag, NoiseLocation, Instigator, suppress)
try_hook("/Script/TAT.UTATAISense_Hearing:ReportNoiseEvent", function(ctx, worldCtx, tag, loc, inst, suppress)
    log("ReportNoiseEvent tag=" .. s(tag) .. " loc=" .. s(loc) .. " suppress=" .. s(suppress))
end, nil)

-- ReportNoiseEventWithLoudness(WorldContext, Tag, NoiseLocation, Instigator, suppress, Loudness)
try_hook("/Script/TAT.UTATAISense_Hearing:ReportNoiseEventWithLoudness", function(ctx, worldCtx, tag, loc, inst, suppress, loudness)
    log("ReportNoiseEventWithLoudness tag=" .. s(tag) .. " loudness=" .. s(loudness) .. " loc=" .. s(loc))
end, nil)

-- Glyph winner: GetKeyTextForInputAction(WorldContext, InputAction, HardwareType, longDisplay)
try_hook("/Script/OSECore.UOSEInputFunctionLibrary:GetKeyTextForInputAction", function(ctx, worldCtx, action, hw, longdisp)
    log("GetKeyTextForInputAction action=" .. s(action) .. " hw=" .. s(hw))
end, nil)

-- BP side glyph update (best-effort path; BP hook paths vary by UE4SS version)
try_hook("/Game/UI/HUD/BPUI_InputActionIcon.BPUI_InputActionIcon_C:UpdateInputGlyph", function(self)
    log("BPUI_InputActionIcon:UpdateInputGlyph self=" .. s(self))
end, nil)

-- Proof of in-world pawn spawn (Den boot marker)
try_hook("/Script/Engine.PlayerController:ClientRestart", function(self, pawn)
    log("ClientRestart pawn=" .. s(pawn))
end, nil)

local function census(label)
    local ok, comp = pcall(function() return FindFirstOf("StateTreeComponent") end)
    log(label .. " StateTreeComponent first=" .. (ok and s(comp) or ("ERR " .. s(comp))))
    if ok and comp ~= nil then
        for _, field in ipairs({ "CurrentPhase", "RunStatus", "StateTree" }) do
            local ok2, v = pcall(function() return comp[field] end)
            log(label .. "  ." .. field .. " = " .. (ok2 and s(v) or ("ERR " .. s(v))))
        end
    end
    local ok3, dt = pcall(function() return FindFirstOf("DataTable") end)
    log(label .. " DataTable first=" .. (ok3 and s(dt) or ("ERR " .. s(dt))))
end

ExecuteWithDelay(15000, function() census("[census15s]") end)
ExecuteWithDelay(45000, function() census("[census45s]") end)
ExecuteWithDelay(90000, function() census("[census90s]") end)

log("loaded")
