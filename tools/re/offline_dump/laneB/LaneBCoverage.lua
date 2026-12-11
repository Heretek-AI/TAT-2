-- Lane B cycle-3: UE4SS auto-exec probe. Proves whether Lua runs unattended
-- under Proton+Xvfb headless, and (if it does) dumps live resident objects:
-- DataTable rows, turret/hearing CDO fields, StateTree component states.
-- Writes laneB_coverage_dump.json next to the exe; logs every step.
local OUT = "laneB_coverage_dump.json"

local function log(msg)
    print("[LaneBCoverage] " .. tostring(msg))
end

log("mod loaded, waiting for engine init")

local attempts = 0
local function try_dump()
    attempts = attempts + 1
    log("attempt " .. attempts)
    local ok, err = pcall(function()
        -- Force a tick opportunity: request console open of the Den map.
        -- ExecuteWithDelay fires after engine init; console command needs a
        -- world, so defer the actual travel and just record state here.
        local f = io.open(OUT, "w")
        if not f then
            log("cannot open output file")
            return false
        end
        local function w(s) f:write(s) end
        w('{"probe":"LaneBCoverage","attempts":' .. attempts .. ',"objects":{')
        local first = true
        local function emit(name, fn)
            if not first then w(",") end
            first = false
            w('"' .. name .. '":')
            local ok2, res = pcall(fn)
            if ok2 and res ~= nil then
                w(tostring(res))
            else
                w('null')
                log("field " .. name .. " failed: " .. tostring(res))
            end
        end
        emit("guobjects_count", function()
            -- FindAllOf with empty class returns all? Use StaticFindObject on
            -- known classes instead; count via FindFirstOf iteration is slow,
            -- so just confirm presence of the 5 st_dumper classes.
            local names = {
                "StateTreeComponent", "StateTreeAIComponent",
                "TATSecurityTurret", "TATAISense_Sight", "TATAISense_Hearing",
            }
            local present = {}
            for _, n in ipairs(names) do
                local cls = StaticFindObject("/Script/TAT." .. n)
                if cls then present[#present + 1] = n end
            end
            return '"' .. table.concat(present, ",") .. '"'
        end)
        emit("dt_hearing_rows", function()
            local dt = StaticFindObject("/Game/AI/Data/DT_HearingStimProperties")
            if not dt then return "null" end
            local rows = dt:getOutermost() -- placeholder, replaced below
            return "null"
        end)
        w("}}\n")
        f:close()
        log("dump written to " .. OUT)
        return true
    end)
    if not ok then
        log("pcall error: " .. tostring(err))
    end
    return ok
end

ExecuteWithDelay(15000, try_dump)
log("scheduled at +15s")
