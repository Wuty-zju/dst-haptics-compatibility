-- Chain engine calls unchanged. All compatibility side effects are protected.
local G = GLOBAL
local Hooks = {}
function Hooks.Install(state, callbacks, Util, onerror)
    local installed = {}
    local function Wrap(object, name, observe)
        local original = object ~= nil and object[name] or nil
        if type(original) ~= "function" then return end
        local hook = { object = object, name = name, original = original }
        -- Observers need at most four inputs (including self). Pass *all*
        -- engine results as the final varargs, including zero or trailing nils.
        function hook.after(a, b, c, d, ...)
            if state.installed then
                local ok, err = G.pcall(observe, a, b, c, d)
                if not ok then G.pcall(onerror, err) end
            end
            return ...
        end
        function hook.wrapper(...)
            if hook.after == nil then return original(...) end
            local a, b, c, d = ...
            return hook.after(a, b, c, d, original(...))
        end
        object[name] = hook.wrapper
        installed[#installed + 1] = hook
    end
    Wrap(G.SoundEmitter, "PlaySound", function(emitter, event, name, volume)
        callbacks.play(emitter, event, name, volume)
    end)
    Wrap(G.SoundEmitter, "PlaySoundWithParams", function(emitter, event, params, volume)
        callbacks.play(emitter, event, nil, volume, params)
    end)
    Wrap(G.SoundEmitter, "KillSound", callbacks.kill)
    Wrap(G.SoundEmitter, "KillAllSounds", callbacks.kill_all)
    Wrap(G.SoundEmitter, "SetVolume", callbacks.volume)
    Wrap(G.SoundEmitter, "SetParameter", callbacks.parameter)
    Wrap(G.Sim, "SetListener", function(_, x, y, z)
        local pos = state.listener_position or {}
        pos[1], pos[2], pos[3] = Util.NumberOr(x, 0), Util.NumberOr(y, 0), Util.NumberOr(z, 0)
        state.listener_position = pos
    end)
    return function()
        -- Do not remove another mod's later wrapper. Our nested wrapper becomes inert.
        state.installed = false
        for i = #installed, 1, -1 do
            local hook = installed[i]
            hook.after = nil -- release observer captures even inside a later mod's wrapper
            if hook.object[hook.name] == hook.wrapper then hook.object[hook.name] = hook.original end
        end
    end
end
return Hooks
