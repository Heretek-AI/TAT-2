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

local function s(v)
    local ok, r = pcall(function() return tostring(v) end)
    if ok then return r end
    return "<unprintable>"
end

local function try_hook(path, pre, post)
    local ok, err = pcall(function() RegisterHook(path, pre, post) end)
    log("hook " .. path .. " -> " .. (ok and "OK" or ("FAIL " .. s(err))))
end

-- Hearing law: ReportNoiseEvent(WorldContext, Tag, NoiseLocation, Instigator, suppress)
try_hook("/Script/TAT.UTATAISense_Hearing:ReportNoiseEvent", function(ctx, tag, loc, inst, suppress)
    log("ReportNoiseEvent tag=" .. s(tag) .. " loc=" .. s(loc) .. " suppress=" .. s(suppress))
end, nil)

-- ReportNoiseEventWithLoudness(..., suppress, Loudness)
try_hook("/Script/TAT.UTATAISense_Hearing:ReportNoiseEventWithLoudness", function(ctx, tag, loc, inst, suppress, loudness)
    log("ReportNoiseEventWithLoudness tag=" .. s(tag) .. " loudness=" .. s(loudness) .. " loc=" .. s(loc))
end, nil)

-- Glyph winner: GetKeyTextForInputAction(WorldContext, InputAction, HardwareType, longDisplay)
try_hook("/Script/OSECore.UOSEInputFunctionLibrary:GetKeyTextForInputAction", function(ctx, action, hw, longdisp)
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
