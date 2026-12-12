GLOBAL = _G

local now = 0
local paused = false
local profile_enabled = true
local controller_enabled = true
local controller_id = 1
local controller_type = 1
local vibrations = {}
local removes = {}
local stop_count = 0
local native_enable_calls = {}
local delayed = {}
local periodic = {}
local world_postinit = nil
local world_postinits = {}

function GetTimeRealSeconds() return now end
function IsPaused() return paused end
function AddPrefabPostInit(name, fn)
    assert(name == "world")
    world_postinit = fn
    world_postinits[#world_postinits + 1] = fn
end

scheduler = {}
function scheduler:ExecuteInTime(delay, fn)
    table.insert(delayed, { at = now + delay, fn = fn })
end
function scheduler:ExecutePeriodic(period, fn)
    table.insert(periodic, { period = period, fn = fn })
    return periodic[#periodic]
end

local function TickOutputs()
    for i = 1, #periodic do
        if periodic[i].period == 0.085 then periodic[i].fn() end
    end
end

local function RunDelayed()
    local pending = delayed
    delayed = {}
    for i = 1, #pending do pending[i].fn() end
end

Profile = { GetVibrationEnabled = function() return profile_enabled end }
TheInput =
{
    ControllerAttached = function() return controller_enabled end,
    GetControllerID = function() return controller_enabled and controller_id or 0 end,
}
TheInputProxy =
{
    IsInputDeviceConnected = function(_, id) return controller_enabled and id == controller_id end,
    IsInputDeviceEnabled = function(_, id) return controller_enabled and id == controller_id end,
    GetInputDeviceCount = function() return 3 end,
    GetInputDeviceType = function(_, id) return id == controller_id and controller_type or 0 end,
    GetInputDeviceName = function(_, id) return id == controller_id and "Test controller" or "Keyboard" end,
    EnableVibration = function() end,
    AddVibration = function(_, channel, duration, magnitude, looped)
        table.insert(vibrations, { channel = channel, duration = duration, magnitude = magnitude, looped = looped })
    end,
    RemoveVibration = function(_, channel) table.insert(removes, channel) end,
    StopVibration = function() stop_count = stop_count + 1 end,
}
TheHaptics =
{
    EnableVibration = function(_, value) table.insert(native_enable_calls, value) end,
}

local function Transform(x, z, y)
    return { GetWorldPosition = function() return x, y or 0, z end }
end
local player = { GUID = 1, prefab = "wilson", Transform = Transform(0, 0), IsValid = function() return true end }
local other_player = { GUID = 2, prefab = "willow", Transform = Transform(0, 0), IsValid = function() return true end }
local near_boss = { GUID = 3, prefab = "deerclops", Transform = Transform(14, 0), IsValid = function() return true end }
local far_boss = { GUID = 4, prefab = "deerclops", Transform = Transform(100, 0), IsValid = function() return true end }
local focal_entity = { GUID = 5, prefab = "focalpoint", Transform = Transform(100, 0), IsValid = function() return true end }
ThePlayer = player

local function Emitter(entity)
    local e = { entity = entity, playing = {} }
    function e:GetEntity() return self.entity end
    function e:PlayingSound(name) return self.playing[name] == true end
    return e
end

local frontend_emitter = Emitter(nil)
local focal_emitter = Emitter(focal_entity)
TheFrontEnd = { GetSound = function() return frontend_emitter end }
TheFocalPoint = { SoundEmitter = focal_emitter }
Sim = { SetListener = function(_, x, y, z) return "listener-ok", x, y, z end }

SoundEmitter = {}
function SoundEmitter.PlaySound(emitter, event, name, volume)
    if name then emitter.playing[name] = true end
    return "sound-ok", nil, "tail"
end
function SoundEmitter.PlaySoundWithParams(emitter, event, params, volume)
    return "params-ok", params
end
function SoundEmitter.KillSound(emitter, name)
    emitter.playing[name] = nil
    return "kill-ok"
end
function SoundEmitter.KillAllSounds(emitter)
    emitter.playing = {}
    return "kill-all-ok"
end
function SoundEmitter.SetVolume(emitter, name, volume)
    return "volume-ok", volume
end
function SoundEmitter.SetParameter(emitter, name, parameter, value)
    return "parameter-ok", parameter, value
end

VIBRATION_CAMERA_SHAKE = 0
VIBRATION_BLOOD_FLASH = 1
VIBRATION_BLOOD_OVER = 2

package.preload.haptics = function()
    return {
        { event = "test/player", vibration = true, vibration_intensity = 1, player_only = true, category = "PLAYER" },
        { event = "test/boss/step", vibration = true, vibration_intensity = 1, category = "BOSS" },
        { event = "test/ui/click", vibration = true, vibration_intensity = 0.5, category = "UI" },
        { event = "test/strong", vibration = true, vibration_intensity = 10, category = "PLAYER" },
        { event = "test/loop_LP", vibration = true, vibration_intensity = 1, category = "ENVIRONMENT" },
        { event = "test/environment/local", vibration = true, vibration_intensity = 1, category = "ENVIRONMENT" },
        { event = "test/boss/attack", vibration = true, vibration_intensity = 1, category = "BOSS" },
        { event = "dontstarve/characters/walter/woby/big/footstep", vibration = true, vibration_intensity = 1, category = "PLAYER" },
        { event = "hookline_2/creatures/boss/crabking/magic_LP", vibration = true, vibration_intensity = 1, category = "BOSS" },
        { event = "dontstarve/wilson/equip_item", vibration = true, vibration_intensity = 1, category = "PLAYER" },
        { event = "dontstarve/common/nightmareAddFuel", vibration = true, vibration_intensity = 1, category = "ENVIRONMENT" },
        { event = "dontstarve/wilson/burned", vibration = true, vibration_intensity = 1, category = "ENVIRONMENT" },
        { event = "dontstarve/common/teleportworm/travel", vibration = true, vibration_intensity = 1, category = "ENVIRONMENT" },
        { event = "rifts4/worm_boss/beingdigested_lp", vibration = true, vibration_intensity = 1, category = "BOSS" },
        { event = "rifts5/lunar_boss/supernova_burst_LP", vibration = true, vibration_intensity = 1, category = "BOSS" },
        { event = "test/duplicate", vibration = true, vibration_intensity = 0.5, category = "PLAYER" },
        { event = "test/duplicate", vibration = true, vibration_intensity = 2, category = "PLAYER" },
    }
end

local source_root = assert(os.getenv("DST_HAPTICS_MOD_ROOT"), "DST_HAPTICS_MOD_ROOT is required") .. "/"
local function LoadLocalModule(relative)
    local fn, err = loadfile(source_root .. relative)
    assert(fn, err)
    setfenv(fn, _G)
    return fn()
end

local Adapter = LoadLocalModule("scripts/haptic_adapter.lua")
-- A later mod can keep a hook alive after removal. It must retain neither
-- the old observer nor its state. Exercise zero results and trailing nils too.
do
    local original = SoundEmitter.PlaySound
    SoundEmitter.PlaySound = function(...)
        if select("#", ...) == 0 then return end
        return ...
    end
    local hooks = LoadLocalModule("scripts/haptic_hooks.lua")
    local util = LoadLocalModule("scripts/haptic_util.lua")
    local weak = setmetatable({}, { __mode = "v" })
    local calls = 0
    local function RetainHook()
        local state = { installed = true }
        weak[1] = state
        local remove = hooks.Install(state, { play = function()
            calls = calls + 1
            error("observer failure")
        end }, util, function() error("reporter failure") end)
        local retained = SoundEmitter.PlaySound
        assert(select("#", retained()) == 0)
        assert(select("#", retained("a", nil, "b", nil, nil)) == 5)
        local first, gap, last = retained("a", nil, "b", nil)
        assert(first == "a" and gap == nil and last == "b")
        SoundEmitter.PlaySound = function(...) return retained(...) end
        remove()
    end
    RetainHook()
    collectgarbage("collect")
    assert(weak[1] == nil, "retained hook kept the retired adapter alive")
    assert(select("#", SoundEmitter.PlaySound(1, nil)) == 2 and calls == 3)
    SoundEmitter.PlaySound = original
end
-- A previously loaded mod has already wrapped PlaySound. Our hook must chain
-- it, including the nil gap and trailing arguments in the engine signature.
local prior_calls, prior_tail = 0, nil
local engine_play = SoundEmitter.PlaySound
SoundEmitter.PlaySound = function(emitter, event, name, volume, ...)
    prior_calls = prior_calls + 1
    prior_tail = { n = select("#", ...), ... }
    return engine_play(emitter, event, name, volume, ...)
end
local api = Adapter.Install({ language = "en", strength = 1, debug = false }, LoadLocalModule)
assert(api ~= nil and api.Emit ~= nil)
assert(SoundEmitter._dst_haptics_compat ~= nil)
assert(SoundEmitter._dst_haptics_compat.definitions == 17)
assert(SoundEmitter._dst_haptics_compat.duplicate_events == 1)
assert(native_enable_calls[#native_enable_calls] == false)

local calibration_before = #vibrations
assert(api.TestPulse("weak"))
assert(#vibrations == calibration_before + 1, "explicit calibration pulse did not run")
assert(not api.TestPulse("unknown"), "unknown calibration level was accepted")
vibrations = {}

local player_emitter = Emitter(player)
local a, b, c = SoundEmitter.PlaySound(player_emitter, "not/matched")
assert(a == "sound-ok" and b == nil and c == "tail")
assert(#vibrations == 0)

SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == 1 and vibrations[1].magnitude > 0)
RunDelayed()

now = now + 1
local before = #vibrations
assert(api.Emit("test/player", player, { source = "test_bridge", semantic_key = "bridge-1" }))
assert(#vibrations == before + 1, "bridge event was not emitted")
local xbox_duration = vibrations[#vibrations].duration

local family_duration = {}
for _, device_type in ipairs({ 2, 7, 11 }) do
    controller_type = device_type -- DS4, PS5 controller, DualSense
    now = now + 1
    before = #vibrations
    assert(api.Emit("test/player", player, { source = "controller_matrix", semantic_key = "device-" .. device_type }))
    assert(#vibrations == before + 1, "PlayStation controller type was rejected: " .. device_type)
    family_duration[device_type] = vibrations[#vibrations].duration
end
assert(family_duration[2] > xbox_duration, "DS4 pulse calibration was not applied")
assert(family_duration[7] > family_duration[2], "DualSense pulse calibration was not applied")
assert(math.abs(family_duration[7] - family_duration[11]) < 0.0001, "PS5 controller aliases diverged")
controller_type = 0
now = now + 1
before = #vibrations
assert(not api.Emit("test/player", player, { source = "controller_matrix", semantic_key = "keyboard" }))
assert(#vibrations == before, "keyboard device was treated as a controller")
controller_type = 1

api.ApplyConfig({ player_scale = 0 })
now = now + 1
before = #vibrations
assert(api.Emit("test/player", player, { source = "runtime_config", semantic_key = "player-muted" }))
assert(#vibrations == before, "runtime category scale did not mute output")
api.ApplyConfig({ player_scale = 1, response_mode = "soft", controller_profile = "xbox" })
now = now + 1
assert(api.Emit("test/player", player, { source = "runtime_config", semantic_key = "soft" }))
local soft_magnitude = vibrations[#vibrations].magnitude
api.ApplyConfig({ response_mode = "detail" })
now = now + 1
assert(api.Emit("test/player", player, { source = "runtime_config", semantic_key = "detail" }))
assert(vibrations[#vibrations].magnitude > soft_magnitude, "runtime response mode was not applied")

before = #vibrations
api.ApplyConfig({ compatibility = false })
assert(native_enable_calls[#native_enable_calls] == true, "runtime bypass did not restore native TheHaptics")
now = now + 1
assert(not api.Emit("test/player", player, { source = "runtime_config", semantic_key = "disabled" }))
assert(#vibrations == before, "runtime compatibility OFF still emitted vibration")
api.ApplyConfig({ compatibility = true })
assert(native_enable_calls[#native_enable_calls] == false, "runtime re-enable did not suppress native TheHaptics")

api.ApplyConfig({ output_mode = "diagnostic" })
now = now + 1
before = #vibrations
assert(api.Emit("test/player", player, { source = "diagnostic", semantic_key = "diagnostic" }))
assert(#vibrations == before, "diagnostic mode emitted motor output")
assert(native_enable_calls[#native_enable_calls] == false, "diagnostic mode did not suppress native output")
api.ApplyConfig({ output_mode = "native" })
now = now + 1
assert(not api.Emit("test/player", player, { source = "native", semantic_key = "native" }))
assert(native_enable_calls[#native_enable_calls] == true, "native mode did not restore TheHaptics")
api.ApplyConfig({ output_mode = "compatibility" })
assert(native_enable_calls[#native_enable_calls] == false, "compatibility mode did not suppress native TheHaptics")

before = #vibrations
SoundEmitter.PlaySound(Emitter(other_player), "test/player")
assert(#vibrations == before, "player_only accepted a nonlocal player")

now = now + 1
SoundEmitter.PlaySound(frontend_emitter, "test/player")
assert(#vibrations == before + 1, "local HUD player_only event was rejected")

now = now + 1
before = #vibrations
SoundEmitter.PlaySound(focal_emitter, "test/environment/local")
assert(#vibrations == before + 1, "listener-local FocalPoint event was spatially filtered")

for _, event in ipairs({
    "dontstarve/wilson/equip_item",
    "dontstarve/common/nightmareAddFuel",
    "dontstarve/wilson/burned",
    "dontstarve/common/teleportworm/travel",
}) do
    now = now + 1
    before = #vibrations
    SoundEmitter.PlaySound(focal_emitter, event)
    assert(#vibrations == before + 1, "native FocalPoint event was filtered: " .. event)
end

SoundEmitter.PlaySound(focal_emitter, "rifts4/worm_boss/beingdigested_lp", "worm_boss_digest")
SoundEmitter.PlaySound(focal_emitter, "rifts5/lunar_boss/supernova_burst_LP", "lunarburn_supernova")
assert(next(SoundEmitter._dst_haptics_compat.loops) ~= nil, "native FocalPoint loops were not registered")
SoundEmitter.KillSound(focal_emitter, "worm_boss_digest")
SoundEmitter.KillSound(focal_emitter, "lunarburn_supernova")

now = now + 1
before = #vibrations
SoundEmitter.PlaySound(Emitter(nil), "test/environment/local")
assert(#vibrations == before, "unowned non-UI event bypassed spatial filtering")

now = now + 1
SoundEmitter.PlaySound(Emitter(near_boss), "test/boss/step")
local near_magnitude = vibrations[#vibrations].magnitude
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(Emitter(far_boss), "test/boss/step")
assert(#vibrations == before, "far boss was not filtered")

Sim:SetListener(1, 2, 3)
local position = api.GetState().listener_position
local listener_a, listener_b = Sim:SetListener(100, 20, 0, 0, 1, 0, 1, 0, 0)
assert(position == api.GetState().listener_position and position[1] == 100 and position[2] == 20
    and position[3] == 0, "listener storage should update in place")
assert(listener_a == "listener-ok" and listener_b == 100, "Sim.SetListener return values changed")
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(Emitter(near_boss), "test/boss/step")
assert(#vibrations == before, "3D audio listener position was ignored")
Sim:SetListener(0, 0, 0)

now = now + 1
SoundEmitter.PlaySound(Emitter(nil), "test/ui/click")
assert(vibrations[#vibrations].magnitude > 0, "UI event with no entity was filtered")

now = now + 1
SoundEmitter.PlaySound(player_emitter, "test/strong")
local strong_magnitude = vibrations[#vibrations].magnitude
assert(strong_magnitude > near_magnitude, "native intensity mapping is not monotonic")

now = now + 1
SoundEmitter.PlaySoundWithParams(player_emitter, "dontstarve/characters/walter/woby/big/footstep", { intensity = 0.1 })
local weak_parameter_magnitude = vibrations[#vibrations].magnitude
now = now + 1
SoundEmitter.PlaySoundWithParams(player_emitter, "dontstarve/characters/walter/woby/big/footstep", { intensity = 1 })
assert(vibrations[#vibrations].magnitude > weak_parameter_magnitude, "PlaySoundWithParams intensity was discarded")

api.ApplyConfig({ boss_scale = 0, combat_scale = 1 })
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(Emitter(near_boss), "test/boss/attack")
assert(#vibrations == before, "Boss category scale did not apply to a combat-family event")
api.ApplyConfig({ boss_scale = 1, combat_scale = 0 })
now = now + 1
SoundEmitter.PlaySound(Emitter(near_boss), "test/boss/attack")
assert(#vibrations == before, "Combat semantic scale did not apply to a Boss event")
api.ApplyConfig({ boss_scale = 1, combat_scale = 1 })

now = now + 1
SoundEmitter.PlaySound(player_emitter, "test/duplicate")
assert(vibrations[#vibrations].magnitude > 0.3, "duplicate event did not use final native definition")

now = now + 1
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player")
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before + 1, "same-frame duplicate was not suppressed")

profile_enabled = false
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before, "profile vibration OFF was ignored")
profile_enabled = true

controller_enabled = false
now = now + 1
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before, "controller disconnect was ignored")
controller_enabled = true

paused = true
now = now + 1
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before, "pause was ignored")
paused = false

now = now + 1
local loop_emitter = Emitter(near_boss)
SoundEmitter.PlaySound(loop_emitter, "test/loop_LP", "beam", 1)
assert(next(SoundEmitter._dst_haptics_compat.loops) ~= nil)
TickOutputs()
assert(vibrations[#vibrations].channel == 2, "loop did not use its dedicated channel")
SoundEmitter.SetVolume(loop_emitter, "beam", 0)
TickOutputs()
assert(removes[#removes] == 2, "muted loop did not stop its channel")
SoundEmitter.KillSound(loop_emitter, "beam")
assert(next(SoundEmitter._dst_haptics_compat.loops) == nil)

now = now + 1
local crab_emitter = Emitter(near_boss)
SoundEmitter.PlaySound(crab_emitter, "hookline_2/creatures/boss/crabking/magic_LP", "crabmagic", 1)
local p1, p2, p3 = SoundEmitter.SetParameter(crab_emitter, "crabmagic", "intensity", 0)
assert(p1 == "parameter-ok" and p2 == "intensity" and p3 == 0, "SetParameter return values changed")
before = #vibrations
TickOutputs()
assert(#vibrations == before, "zero loop parameter still produced vibration")
SoundEmitter.SetParameter(crab_emitter, "crabmagic", "intensity", 1)
assert(#vibrations == before, "positive loop gain restarted the mix before its sample")
TickOutputs()
assert(#vibrations == before + 1, "live loop parameter did not restore vibration on its next sample")
TickOutputs()
assert(#vibrations == before + 2, "live loop parameter did not persist")
SoundEmitter.KillSound(crab_emitter, "crabmagic")

-- Loop pulse width follows both the native category and loop duration axes.
api.ApplyConfig({ controller_profile = "xbox", duration = 1, loop_duration = 0.5, environment_duration = 1 })
now = now + 1
SoundEmitter.PlaySound(loop_emitter, "test/loop_LP", "beam", 1)
TickOutputs()
assert(math.abs(vibrations[#vibrations].duration - 0.05) < 1e-9, "loop width ignored 50%")
api.ApplyConfig({ loop_duration = 0 })
before = #vibrations
TickOutputs()
assert(#vibrations == before, "zero loop duration produced output")
api.ApplyConfig({ loop_duration = 2 })
TickOutputs()
assert(math.abs(vibrations[#vibrations].duration - 0.2) < 1e-9, "loop width ignored 200%")
SoundEmitter.KillSound(loop_emitter, "beam")
RunDelayed()
api.ApplyConfig({ loop_duration = 1 })

-- User duration scales the complete envelope after device response. In
-- A pause observed by the output sampler cancels already queued tails. Resuming
-- must not replay an old impact, even when the controller has reconnected.
now = now + 1
SoundEmitter.PlaySound(player_emitter, "dontstarve/characters/walter/woby/big/footstep")
assert(#delayed > 0, "test requires a multi-pulse envelope")
paused = true
TickOutputs()
paused = false
before = #vibrations
RunDelayed()
assert(#vibrations == before, "paused envelope resumed stale pulses")
paused = true
TickOutputs()
now = now + 1
local paused_tasks = #delayed
SoundEmitter.PlaySound(player_emitter, "dontstarve/characters/walter/woby/big/footstep")
assert(#delayed == paused_tasks, "event born while paused queued a future pulse")
paused = false
RunDelayed()
assert(#vibrations == before, "paused event escaped after resume")
now = now + 1
SoundEmitter.PlaySound(player_emitter, "dontstarve/characters/walter/woby/big/footstep")
controller_enabled = false
TickOutputs()
controller_enabled = true
before = #vibrations
RunDelayed()
assert(#vibrations == before, "reconnected controller replayed stale pulses")

-- User duration scales the complete envelope after device response. In
-- particular DS4/DS5 minimum pulse widths must not erase the 5% setting.
RunDelayed()
for _, family in ipairs({ "xbox", "ds4", "ds5" }) do
    api.ApplyConfig({ controller_profile = family, controller_adaptation = true, duration = 1, ui_duration = 1 })
    now = now + 1
    SoundEmitter.PlaySound(Emitter(nil), "test/ui/click")
    local baseline = vibrations[#vibrations].duration
    for _, percent in ipairs({ 0, 0.05, 0.5, 1, 2 }) do
        api.ApplyConfig({ ui_duration = percent })
        now = now + 1
        before = #vibrations
        local tasks = #delayed
        SoundEmitter.PlaySound(Emitter(nil), "test/ui/click")
        if percent == 0 then
            assert(#vibrations == before and #delayed == tasks, "zero duration scheduled output")
        else
            assert(#vibrations == before + 1)
            assert(math.abs(vibrations[#vibrations].duration - baseline * percent) < 0.000001,
                family .. " duration ratio changed")
        end
    end
end
api.ApplyConfig({ controller_profile = "ds5", controller_adaptation = false, ui_duration = 1 })
now = now + 1
SoundEmitter.PlaySound(Emitter(nil), "test/ui/click")
local generic_duration = vibrations[#vibrations].duration
api.ApplyConfig({ controller_profile = "xbox", controller_adaptation = true })
now = now + 1
SoundEmitter.PlaySound(Emitter(nil), "test/ui/click")
assert(generic_duration == vibrations[#vibrations].duration, "generic fallback retained DS5 timing")

-- Every supported family must preserve the complete native intensity order.
for _, family in ipairs({ "xbox", "ds4", "ds5" }) do
    api.ApplyConfig({ controller_profile = family, controller_adaptation = true, strength = 1 })
    local previous = 0
    for _, raw in ipairs({ 0.5, 1, 1.5, 2, 2.5, 3, 10 }) do
        api.GetEffect("test/player").vibration_intensity = raw
        now = now + 1
        SoundEmitter.PlaySound(player_emitter, "test/player")
        local magnitude = vibrations[#vibrations].magnitude
        assert(magnitude > previous and magnitude <= 1, family .. " collapsed a native intensity level")
        previous = magnitude
    end
    api.GetEffect("test/player").vibration_intensity = 1
    previous = 0
    for step = 0, 40 do
        api.ApplyConfig({ strength = step / 20 })
        now = now + 1
        before = #vibrations
        SoundEmitter.PlaySound(player_emitter, "test/player")
        if step == 0 then
            assert(#vibrations == before, "zero global strength emitted")
        else
            local magnitude = vibrations[#vibrations].magnitude
            assert(magnitude > previous, family .. " collapsed a 5% tuning level at ordinary native intensity")
            previous = magnitude
        end
    end
end
api.ApplyConfig({ strength = 1, controller_profile = "xbox" })

local installed_play = SoundEmitter.PlaySound
local scheduler_count = #periodic
local reloaded = Adapter.Install(api.GetState().config, LoadLocalModule)
assert(reloaded == api and SoundEmitter.PlaySound == installed_play and #periodic == scheduler_count,
    "reload added another wrapper or periodic worker")
local later_calls = 0
SoundEmitter.PlaySound = function(...)
    later_calls = later_calls + 1
    return installed_play(...)
end
now = now + 1
before = #vibrations
local old_prior_calls = prior_calls
local r1, r2, r3 = SoundEmitter.PlaySound(player_emitter, "test/player", nil, 1, "extra", nil, "last")
assert(r1 == "sound-ok" and r2 == nil and r3 == "tail", "chained return tuple changed")
assert(prior_calls == old_prior_calls + 1 and later_calls == 1, "hook chain skipped a mod")
assert(prior_tail.n == 3 and prior_tail[1] == "extra" and prior_tail[2] == nil and prior_tail[3] == "last",
    "hook chain changed trailing arguments")
assert(#vibrations == before + 1, "hook chain duplicated haptic output")

api.GetState().last_special_hurt_time = nil
now = now + 1
SoundEmitter.PlaySound(Emitter(other_player), "dontstarve/wilson/burned")
assert(not api.HasRecentSpecialHurt(), "another player's burn suppressed local hurt")
now = now + 1
SoundEmitter.PlaySound(player_emitter, "dontstarve/wilson/burned")
assert(api.HasRecentSpecialHurt(), "local special hurt was not tracked")

local world =
{
    ListenForEvent = function(self, event, fn) self[event] = fn end,
    DoStaticPeriodicTask = function(self, _, fn) self.static_gate = fn end,
}
world_postinit(world)
world.playerdeactivated(world, player)
before = #vibrations
now = now + 1
api.Emit("test/player", player, { source = "deactivated_player" })
assert(#vibrations == before and not api.CanObserve(), "deactivated player resumed output before world removal")
world.playeractivated(world, player)

-- A true server pause does not run ordinary scheduler callbacks. The replicated
-- event must cancel now; resuming cannot resurrect an already queued tail.
now = now + 1
SoundEmitter.PlaySound(player_emitter, "dontstarve/characters/walter/woby/big/footstep")
assert(#delayed > 0)
local pause_stops = stop_count
world.serverpauseddirty(world, { pause = true })
assert(stop_count == pause_stops + 1, "server pause did not cancel immediately")
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before, "server pause was ignored while IsPaused was false")
world.serverpauseddirty(world, { pause = false })
RunDelayed()
assert(#vibrations == before, "server pause replayed stale tails")
world.serverpauseddirty(world, { pause = true })
assert(api.TestPulse("weak"))
TickOutputs()
assert(#vibrations == before, "user calibration ignored pause")
world.serverpauseddirty(world, { pause = false })
TickOutputs()
assert(#vibrations == before + 1, "explicit calibration did not resume once")
TickOutputs()
assert(#vibrations == before + 1, "explicit calibration repeated")
world.serverpauseddirty(world, { pause = true })
assert(api.TestPulse("weak"))
now = now + 11
world.serverpauseddirty(world, { pause = false })
TickOutputs()
assert(#vibrations == before + 1, "expired calibration replayed")

local Profiles = LoadLocalModule("scripts/haptic_profiles.lua")
local function AddEffect(effect)
    api.GetState().effects[effect.event] = effect
    api.GetState().profiles[effect.event] = Profiles.Get(effect)
end
AddEffect({ event = "test/ui/owned", vibration = true, vibration_intensity = 1,
    category = "UI", player_only = true })
before = #vibrations
SoundEmitter.PlaySound(Emitter(other_player), "test/ui/owned")
assert(#vibrations == before, "UI bypassed player_only ownership")
SoundEmitter.PlaySound(frontend_emitter, "test/ui/owned")
assert(#vibrations > before, "verified local UI emitter was rejected")
AddEffect({ event = "test/disabled_LP", vibration = false, category = "BOSS" })
SoundEmitter.PlaySound(loop_emitter, "test/disabled_LP", "disabled")
assert(next(api.GetState().loops) == nil, "disabled native loop was registered")

-- Same-frame native calls at different volumes must not lose the stronger call.
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player", nil, 0.7)
SoundEmitter.PlaySound(player_emitter, "test/player", nil, 0.8)
assert(#vibrations == before + 2 and vibrations[#vibrations].magnitude > vibrations[#vibrations - 1].magnitude)

-- Register distant loops so that walking into range works without another PlaySound.
local distant = Emitter(far_boss)
SoundEmitter.PlaySound(distant, "test/loop_LP", "moving", 1)
before = #vibrations
TickOutputs()
assert(#vibrations == before)
far_boss.Transform = Transform(12, 0)
TickOutputs()
assert(#vibrations > before, "approaching an already-playing loop did not restore feedback")
SoundEmitter.PlaySound(distant, "ordinary/unmatched/replacement", "moving", 1)
assert(next(api.GetState().loops) == nil, "a replacement sound inherited the previous haptic loop")
SoundEmitter.PlaySound(distant, "test/loop_LP", "removed", 1)
far_boss.IsValid = function() return false end
controller_enabled = false
TickOutputs()
assert(next(api.GetState().loops) == nil, "disconnected output retained a removed entity")
controller_enabled = true
far_boss.IsValid = function() return true end
far_boss.Transform = Transform(100, 0)

-- Only a live native handle can start an observed loop; the same key is shared
-- with the sound hook, including parameter and volume state.
loop_emitter.playing.observed = false
assert(not api.ObserveLoop("test/loop_LP", loop_emitter, near_boss, "observed"))
loop_emitter.playing.observed = true
assert(api.ObserveLoop("test/loop_LP", loop_emitter, near_boss, "observed"))
local observed_key, observed_record = next(api.GetState().loops)
observed_record.volume = 0.25
assert(api.ObserveLoop("test/loop_LP", loop_emitter, near_boss, "observed"))
assert(api.GetState().loops[observed_key] == observed_record and observed_record.volume == 0.25)
SoundEmitter.KillSound(loop_emitter, "observed")
assert(next(api.GetState().loops) == nil)

-- Weather loops have audited lifecycle metadata even without an _LP suffix.
TheWorld = world
world.Transform = Transform(500, 500)
AddEffect({ event = "dontstarve/AMB/rain", vibration = true, vibration_intensity = 1 })
local rain = Emitter(world)
SoundEmitter.PlaySound(rain, "dontstarve/AMB/rain", "rain", 1)
SoundEmitter.SetParameter(rain, "rain", "intensity", 0)
before = #vibrations
TickOutputs()
assert(#vibrations == before, "zero precipitation produced rumble")
SoundEmitter.SetParameter(rain, "rain", "intensity", 1)
assert(#vibrations == before, "rain parameter bypassed the loop sampler")
TickOutputs()
assert(#vibrations > before, "world-attached rain was incorrectly distance-filtered")
SoundEmitter.KillAllSounds(rain)
assert(next(api.GetState().loops) == nil)

local rain_event, rain_key = "dontstarve/AMB/rain", tostring(rain) .. "|rain"
do
    -- The native seamless swap deactivates the old player before changing
    -- ThePlayer. The weather component keeps the same world sound handle.
    local shave = "dontstarve/wilson/shave_LP"
    AddEffect({ event = shave, vibration = true, vibration_intensity = 1, player_only = true, category = "PLAYER" })
    local removed_entity = { Transform = Transform(0, 0), valid = true, IsValid = function(self) return self.valid end }
    local removed_emitter = Emitter(removed_entity)
    SoundEmitter.PlaySound(rain, rain_event, "rain", 1)
    SoundEmitter.SetParameter(rain, "rain", "intensity", 0.4)
    SoundEmitter.PlaySound(player_emitter, shave, "shave")
    SoundEmitter.PlaySound(removed_emitter, "test/loop_LP", "deleted")
    TickOutputs()
    local running_rain = api.GetState().loops[rain_key]
    assert(running_rain ~= nil and rain:PlayingSound("rain"))
    local stops_before_swap = stop_count
    player.isseamlessswapsource = true
    world.playerdeactivated(world, player)
    assert(stop_count == stops_before_swap + 1 and not api.CanObserve(), "local swap did not immediately cancel output")
    assert(api.GetState().loops[tostring(player_emitter) .. "|shave"] == nil, "seamless swap retained the previous player's loop")
    removed_entity.valid = false
    before = #vibrations
    TickOutputs()
    assert(#vibrations == before and api.GetState().loops[tostring(removed_emitter) .. "|deleted"] == nil,
        "inactive player caused vibration or retained a removed entity")
    player.isseamlessswapsource = nil
    ThePlayer = other_player
    world.playeractivated(world, other_player)
    SoundEmitter.SetParameter(rain, "rain", "intensity", 0.6)
    TickOutputs()
    assert(#vibrations == before + 1 and api.GetState().loops[rain_key] == running_rain,
        "live world rain was lost after a seamless player swap")
    SoundEmitter.KillSound(rain, "rain")
    assert(next(api.GetState().loops) == nil)
    ThePlayer = player
    world.playeractivated(world, player)
end

do
    local probes, enables = 0, 0
    local engine_playing = rain.PlayingSound
    local proxy_enable = TheInputProxy.EnableVibration
    rain.PlayingSound = function(emitter, name)
        probes = probes + 1
        return engine_playing(emitter, name)
    end
    TheInputProxy.EnableVibration = function(...)
        enables = enables + 1
        return proxy_enable(...)
    end
    for _, mode in ipairs({ "native", "diagnostic", "profile_off" }) do
        if mode == "profile_off" then
            profile_enabled = false
            TickOutputs() -- Cancel the previous compatibility ownership.
        else
            api.ApplyConfig({ output_mode = mode })
        end
        local prior_probes, prior_removes, prior_stops = probes, #removes, stop_count
        local prior_delays, prior_enables = #delayed, enables
        before = #vibrations
        SoundEmitter.PlaySound(rain, rain_event)
        SoundEmitter.PlaySound(rain, rain_event, "killed", 1)
        SoundEmitter.KillSound(rain, "killed")
        SoundEmitter.PlaySound(rain, rain_event, "replaced", 1)
        SoundEmitter.PlaySound(rain, "ordinary/unmatched/replacement", "replaced", 1)
        SoundEmitter.PlaySound(rain, rain_event, "ended", 1)
        rain.playing.ended = false
        SoundEmitter.PlaySound(rain, rain_event, "rain", 0.75)
        SoundEmitter.SetParameter(rain, "rain", "intensity", 0.4)
        TickOutputs()
        assert(#vibrations == before and #removes == prior_removes and stop_count == prior_stops
            and #delayed == prior_delays and probes == prior_probes and enables == prior_enables,
            mode .. " probed or touched compatibility output")
        assert(api.GetState().loops[tostring(rain) .. "|killed"] == nil
            and api.GetState().loops[tostring(rain) .. "|replaced"] == nil, mode .. " retained a killed or replaced handle")
        api.ApplyConfig({ output_mode = "compatibility" })
        profile_enabled = true
        SoundEmitter.SetParameter(rain, "rain", "intensity", 0.6)
        TickOutputs()
        local record = api.GetState().loops[rain_key]
        assert(#vibrations == before + 1 and record ~= nil and record.volume == 0.75 and record.params.intensity == 0.6,
            mode .. " lost the live named sound when compatibility output resumed")
        assert(api.GetState().loops[tostring(rain) .. "|ended"] == nil, mode .. " kept a handle that the engine had ended")

        -- A real stop immediately after pause must remove the record without
        -- emitting any compatibility calls after the already-completed stop.
        world.serverpauseddirty(world, { pause = true })
        prior_stops, prior_removes, prior_probes = stop_count, #removes, probes
        before = #vibrations
        SoundEmitter.KillSound(rain, "rain")
        assert(stop_count == prior_stops and #removes == prior_removes and probes == prior_probes)
        world.serverpauseddirty(world, { pause = false })
        TickOutputs()
        assert(#vibrations == before and next(api.GetState().loops) == nil, "paused kill leaked into resumed output")
    end
    rain.PlayingSound = engine_playing
    TheInputProxy.EnableVibration = proxy_enable
end

SoundEmitter.PlaySound(rain, rain_event, "rain", 1)
TickOutputs()
local stops_before_unload = stop_count
world.onremove()
assert(stop_count == stops_before_unload + 1, "world unload did not stop all vibration")
assert(next(api.GetState().loops) == nil, "world unload retained a live named sound")


if os.getenv("DST_HAPTICS_BENCHMARK") == "1" then
    collectgarbage("collect")
    local started = os.clock()
    for i = 1, 200000 do
        SoundEmitter.PlaySound(player_emitter, "ordinary/unmatched/sound")
    end
    local elapsed = os.clock() - started
    print(string.format("BENCH unmatched_sound calls=200000 elapsed=%.6fs per_call=%.3fus", elapsed, elapsed * 1e6 / 200000))
    local Mixer = dofile(source_root .. "scripts/haptic_mixer.lua")
    local contributions = {}
    for i = 1, 64 do contributions[i] = { duration = i * 0.002, magnitude = (65-i)/65 } end
    started = os.clock()
    for i = 1, 10000 do Mixer.Build(contributions) end
    elapsed = os.clock() - started
    print(string.format("BENCH mixer loops=64 samples=10000 elapsed=%.6fs per_sample=%.3fus", elapsed, elapsed * 100))
end

-- Clean shutdown keeps a later mod's wrapper and turns our nested hook inert.
local later_wrapper = SoundEmitter.PlaySound
api.Shutdown()
before = #vibrations
now = now + 1
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(SoundEmitter.PlaySound == later_wrapper and #vibrations == before)
assert(native_enable_calls[#native_enable_calls] == true, "shutdown did not restore native preference")

-- Prefab postinits survive a same-VM reinstall, just as another mod's wrapper
-- can keep an old adapter alive. Only the current owner may touch output.
local function LiveWorld()
    local inst = { callbacks = {} }
    function inst:ListenForEvent(event, fn)
        local callbacks = self.callbacks[event] or {}
        self.callbacks[event] = callbacks
        callbacks[#callbacks + 1] = fn
    end
    function inst:RemoveEventCallback(event, fn)
        local callbacks = self.callbacks[event] or {}
        for i = #callbacks, 1, -1 do
            if callbacks[i] == fn then table.remove(callbacks, i) end
        end
    end
    function inst:PushEvent(event, data)
        local pending = {}
        for i, fn in ipairs(self.callbacks[event] or {}) do pending[i] = fn end
        for _, fn in ipairs(pending) do fn(self, data) end
    end
    function inst:CallbackCount()
        local total = 0
        for _, callbacks in pairs(self.callbacks) do total = total + #callbacks end
        return total
    end
    return inst
end
TheWorld = nil
local fresh_api = Adapter.Install({ language = "en", strength = 1 }, LoadLocalModule)
local live_world = LiveWorld()
TheWorld = live_world
for _, postinit in ipairs(world_postinits) do postinit(live_world) end
assert(live_world:CallbackCount() == 4, "inactive adapter attached world listeners")
local old_stops = stop_count
live_world:PushEvent("serverpauseddirty", { pause = true })
assert(stop_count == old_stops + 1, "inactive world callback cancelled the new adapter's output")
live_world:PushEvent("serverpauseddirty", { pause = false })
old_stops = stop_count
api.Shutdown()
assert(stop_count == old_stops, "repeated shutdown of an old owner stopped the current adapter")
api.ApplyConfig({ language = "zh" })
assert(stop_count == old_stops, "old settings callback stopped the current adapter")
fresh_api.Shutdown()
assert(live_world:CallbackCount() == 0, "shutdown retained world listeners")
old_stops = stop_count
live_world:PushEvent("onremove")
assert(stop_count == old_stops, "shut-down world callback still changed output")

-- Reload while a world already exists must bind it immediately, without
-- depending on another prefab creation. Historical postinits stay inert.
local rebound_api = Adapter.Install({ language = "en", strength = 1 }, LoadLocalModule)
assert(live_world:CallbackCount() == 4, "existing world was not rebound on reinstall")
for _, postinit in ipairs(world_postinits) do postinit(live_world) end
assert(live_world:CallbackCount() == 4, "world callbacks were installed twice")
rebound_api.GetState().listener_position = { 1000, 0, 1000 }
live_world:PushEvent("onremove")
assert(live_world:CallbackCount() == 0, "removed world retained adapter callbacks")
assert(rebound_api.GetState().listener_position == nil, "world unload retained the old listener position")
rebound_api.Shutdown()

-- The shared proxy must be stopped before restoring Native. Native and OFF
-- should have no subsequent motor calls through the adapter, including reload.
local trace = {}
TheInputProxy.StopVibration = function() trace[#trace + 1] = "stop" end
TheInputProxy.EnableVibration = function() trace[#trace + 1] = "proxy-enable" end
TheHaptics.EnableVibration = function(_, enabled) trace[#trace + 1] = "native:" .. tostring(enabled) end
local function CheckNativeOwnership(values, mode, preference)
    local ownership_world = LiveWorld()
    TheWorld = ownership_world
    local owner = Adapter.Install({ language = "en" }, LoadLocalModule)
    assert(owner.TestPulse("weak"))
    trace = {}
    profile_enabled = preference
    owner.ApplyConfig(values)
    assert(table.concat(trace, ",") == "stop,native:" .. tostring(preference),
        mode .. " did not stop once before restoring the Profile preference")
    trace = {}
    TickOutputs()
    owner.ApplyConfig({ language = "zh" })
    assert(Adapter.Install(values, LoadLocalModule) == owner)
    ownership_world:PushEvent("serverpauseddirty", { pause = true })
    ownership_world:PushEvent("playerdeactivated", player)
    ownership_world:PushEvent("onremove")
    owner.Shutdown()
    assert(#trace == 0, mode .. " changed shared controller output after restoring Native")
    profile_enabled = true
end
CheckNativeOwnership({ language = "en", output_mode = "native" }, "Native", true)
CheckNativeOwnership({ language = "en", output_mode = "diagnostic", compatibility = false }, "OFF", false)

TheWorld = LiveWorld()
local output_api = Adapter.Install({ language = "en", output_mode = "diagnostic" }, LoadLocalModule)
assert(trace[#trace] == "native:false", "Diagnostic did not suppress Native")
trace = {}
before = #vibrations
assert(output_api.Emit("test/player", player))
assert(not output_api.TestPulse("weak"))
TheWorld:PushEvent("serverpauseddirty", { pause = true })
TheWorld:PushEvent("playerdeactivated", player)
TickOutputs()
assert(#vibrations == before and #trace == 0, "Diagnostic wrote to the Legacy Rumble proxy")
TheWorld:PushEvent("serverpauseddirty", { pause = false })
TheWorld:PushEvent("playeractivated", player)
output_api.ApplyConfig({ output_mode = "compatibility" })

local function QueueCalibration()
    TheWorld:PushEvent("serverpauseddirty", { pause = true })
    assert(output_api.TestPulse("weak"))
    return #vibrations
end
local function ResumeCalibration()
    TheWorld:PushEvent("serverpauseddirty", { pause = false })
    TickOutputs()
end
local function AssertCalibrationCancelled(label, change, restore)
    local count = QueueCalibration()
    change()
    TickOutputs()
    restore()
    ResumeCalibration()
    assert(#vibrations == count, label .. " replayed a paused calibration request")
end
AssertCalibrationCancelled("Disconnect", function() controller_enabled = false end, function() controller_enabled = true end)
AssertCalibrationCancelled("Profile OFF", function() profile_enabled = false end, function() profile_enabled = true end)
AssertCalibrationCancelled("Controller index change", function() controller_id = 2 end, function() end)
AssertCalibrationCancelled("Controller type change", function() controller_type = 2 end, function() end)
AssertCalibrationCancelled("Local player change", function() ThePlayer = other_player end, function() ThePlayer = player end)
before = QueueCalibration()
TheWorld:PushEvent("playerdeactivated", player)
assert(not output_api.TestPulse("weak"), "deactivated player could request calibration")
TheWorld:PushEvent("playeractivated", player)
ResumeCalibration()
assert(#vibrations == before, "player deactivation replayed a paused calibration request")

-- The action bridge calls CanObserve before comparing its capture's generation.
-- A changed controller must be visible to it without waiting for the next tick.
assert(output_api.CanObserve())
local captured_generation = output_api.GetGeneration()
controller_type = 7
assert(output_api.CanObserve() and output_api.GetGeneration() ~= captured_generation,
    "bridge could acknowledge an old prediction after an unsampled controller change")

now = now + 1
TheWorld:PushEvent("serverpauseddirty", { pause = true })
before = #vibrations
trace = {}
controller_type = 11
assert(not output_api.Emit("test/player", player, { source = "sound" }))
assert(#trace == 0, "paused one-shot took ownership of the controller")
TheWorld:PushEvent("serverpauseddirty", { pause = false })
assert(output_api.Emit("test/player", player, { source = "sound" }))
assert(#vibrations == before + 1, "paused one-shot deduplicated a valid event on immediate resume")

local function CheckFreshEvent(label, transition, from_bridge)
    now = now + 1
    local count = #vibrations
    SoundEmitter.PlaySound(player_emitter, "test/player")
    assert(#vibrations == count + 1)
    local generation = output_api.GetGeneration()
    now = now + 0.033
    transition()
    if from_bridge then
        output_api.Emit("test/player", player, { source = "server_confirmed_work", semantic_key = label })
    else
        SoundEmitter.PlaySound(player_emitter, "test/player")
    end
    assert(output_api.GetGeneration() ~= generation, label .. " did not invalidate output")
    assert(#vibrations == count + 2, label .. " deduplicated an event against cancelled output")
end
CheckFreshEvent("Controller index change", function() controller_id = 1 end)
CheckFreshEvent("Controller type change", function() controller_type = 2 end, true)
CheckFreshEvent("Server pause/resume", function()
    TheWorld:PushEvent("serverpauseddirty", { pause = true })
    TheWorld:PushEvent("serverpauseddirty", { pause = false })
end)
CheckFreshEvent("Sampled Profile OFF", function()
    profile_enabled = false
    TickOutputs()
    profile_enabled = true
end)
CheckFreshEvent("Compatibility settings", function() output_api.ApplyConfig({ strength = 0.9 }) end)
CheckFreshEvent("Native round trip", function()
    output_api.ApplyConfig({ output_mode = "native" })
    output_api.ApplyConfig({ output_mode = "compatibility" })
end)

now = now + 1
SoundEmitter.PlaySound(focal_emitter, "dontstarve/wilson/burned")
now = now + 0.05
assert(output_api.HasRecentSpecialHurt(), "current special hurt lost priority")
controller_type = 7
assert(output_api.CanObserve())
assert(not output_api.HasRecentSpecialHurt(), "cancelled special hurt suppressed a new controller's feedback")

-- A same-source retry must not extend the cross-route window.
now = now + 1
local first_sound = now
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player")
now = first_sound + 0.02
assert(not output_api.Emit("test/player", player, { source = "server_confirmed_work", semantic_key = "paired" }),
    "valid cross-route dedupe was lost")
now = first_sound + 0.035
SoundEmitter.PlaySound(player_emitter, "test/player")
assert(#vibrations == before + 1, "valid same-source dedupe was lost")
now = first_sound + 0.1
assert(output_api.Emit("test/player", player, { source = "server_confirmed_work", semantic_key = "distinct" }),
    "rejected sound replay extended cross-route dedupe")
assert(#vibrations == before + 2)

-- A silent parameter must not consume the next real sound's dedupe window.
now = now + 1
before = #vibrations
local footstep = "dontstarve/characters/walter/woby/big/footstep"
SoundEmitter.PlaySoundWithParams(player_emitter, footstep, { intensity = 0 })
assert(#vibrations == before)
now = now + 0.033
SoundEmitter.PlaySoundWithParams(player_emitter, footstep, { intensity = 1 })
assert(#vibrations == before + 1, "a silent parameter swallowed the next footstep")
SoundEmitter.PlaySoundWithParams(player_emitter, footstep, { intensity = 1 })
assert(#vibrations == before + 1, "the audible footstep did not start a dedupe window")
now = now + 1
before = #vibrations
SoundEmitter.PlaySound(player_emitter, "test/player", nil, 0)
assert(#vibrations == before)
-- Keep the native sound authoritative over the action bridge even when
-- the original volume explicitly muted the effect.
assert(not output_api.Emit("test/player", player, { source = "server_confirmed_work" }))
assert(#vibrations == before, "the action bridge overrode a muted sound")
output_api.Shutdown()

print("adapter behavior tests passed")
