-- TAT-2 UE4SS flight recorder (Milestone 2).
--
-- Opt-in companion to the Godot FlightRecorder autoload
-- (game/debug/flight_recorder.gd). Load ONLY for telemetry captures:
-- it logs the authoritative UE player/camera state at 10 Hz plus
-- level-load transitions to ue4ss_flight_recorder.jsonl beside the game
-- exe. It never modifies game state.
--
-- Anti-cheat note: this repo's Steam install ships no known anti-cheat
-- binary (Milestone 0 search found none), and the mapping file already
-- exists (tools/ue4ss/output/*.usmap), so static extraction remains the
-- primary path. Under Proton, UE4SS needs:
--   WINEDLLOVERRIDES="dwmapi=n,b" %command%
-- Do not inject into anti-cheat-protected titles.
--
-- Sampling uses the same field names as flight_recorder.gd so the two
-- streams join on "t" (UE world time vs Godot run clock — compare
-- shapes/transitions, not absolute clocks).

local LOG = "ue4ss_flight_recorder.jsonl"
local HANDLE = nil
local SAMPLES = 0

local function open_log()
  HANDLE = io.open(LOG, "a")
  if HANDLE then
    HANDLE:write('{"type":"meta","version":1,"source":"ue4ss","sample_hz":10}\n')
    HANDLE:flush()
  end
end

local function write_sample()
  if not HANDLE then return end
  SAMPLES = SAMPLES + 1
  local ok, rec = pcall(function()
    local pc = FindFirstOf("PlayerController")
    local pawn = pc and pc.Pawn or nil
    local cam = pc and pc.PlayerCameraManager or nil
    local loc = pawn and pawn:K2_GetActorLocation() or nil
    local rot = pawn and pawn:K2_GetActorRotation() or nil
    local fov = cam and cam.ViewTargetPOV.FOV or -1.0
    local world = FindFirstOf("World") or FindFirstOf("GameInstance")
    local level = world and world.PersistentLevel and world.PersistentLevel:GetFullName() or "unknown"
    return string.format(
      '{"type":"sample","n":%d,"level":%q,"fov":%.3f,"pos":[%.3f,%.3f,%.3f],"yaw":%.3f,"pitch":%.3f}\n',
      SAMPLES, tostring(level), tonumber(fov) or -1.0,
      loc and loc.X or 0.0, loc and loc.Y or 0.0, loc and loc.Z or 0.0,
      rot and rot.Yaw or 0.0, rot and rot.Pitch or 0.0)
  end)
  if ok and rec then
    HANDLE:write(rec)
    HANDLE:flush()
  end
end

local function on_post_load_map()
  if HANDLE then
    HANDLE:write('{"type":"transition","event":"post_load_map"}\n')
    HANDLE:flush()
  end
end

print("[TATFlightRecorder] loaded")
RegisterHook("/Script/Engine.World:SetCurrentWorld", function() end)
RegisterHook("/Script/Engine.PlayerController:ServerPostLogin", function() end)
ExecuteInGameThread(function()
  open_log()
  on_post_load_map()
  -- 10 Hz sampler on the game thread; LoopAsync keeps UE4SS responsive.
  LoopAsync(100, function()
    write_sample()
    return false
  end)
end)
