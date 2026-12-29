local protectionActive = false
local protectionEndsAt = 0
local protectionReason = nil

local function isZoneProtected()
    local zoneType = LocalPlayer.state.pvpZoneType
    return zoneType == 'safe' or zoneType == 'event'
end

local function stopProtection(reason)
    if not protectionActive then return end

    protectionActive = false
    protectionEndsAt = 0
    protectionReason = nil
    LocalPlayer.state:set('spawnProtected', false, true)

    if not isZoneProtected() then
        SetEntityCanBeDamaged(cache.ped, true)
        SetEntityInvincible(cache.ped, false)
    end

    if Config.Notify then
        exports['nd-pvp-bridge']:Notify(('Spawn-Schutz beendet (%s)'):format(reason), 'inform')
    end
end

local function startProtection(reason)
    protectionActive = true
    protectionEndsAt = GetGameTimer() + Config.ProtectionDurationMs
    protectionReason = reason or 'spawn'

    LocalPlayer.state:set('spawnProtected', true, true)
    SetEntityCanBeDamaged(cache.ped, false)
    SetEntityInvincible(cache.ped, true)

    if Config.Notify then
        exports['nd-pvp-bridge']:Notify('Spawn-Schutz aktiv (3s). Kein Schaden/Schuss.', 'success')
    end
end

RegisterNetEvent('ND:characterLoaded', function()
    startProtection('player_loaded')
end)

RegisterNetEvent('nd-pvp-revive:client:revived', function()
    startProtection('medical_revive')
end)

RegisterNetEvent('nd-pvp-revive:client:performAction', function(action)
    if action == 'respawn' or action == 'revive' then
        SetTimeout(100, function()
            startProtection(('lemon_%s'):format(action))
        end)
    end
end)

AddEventHandler('playerSpawned', function()
    startProtection('player_spawned')
end)

CreateThread(function()
    while true do
        if protectionActive then
            local now = GetGameTimer()
            if now >= protectionEndsAt then
                stopProtection('timer')
            else
                DisablePlayerFiring(cache.playerId, true)
                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                DisableControlAction(0, 257, true)
                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)

                if IsDisabledControlPressed(0, 24) or IsDisabledControlPressed(0, 25) or IsControlJustPressed(0, 24) or IsControlJustPressed(0, 25) then
                    stopProtection('schuss')
                elseif LocalPlayer.state.pvpZoneType == 'hot' and GetEntitySpeed(cache.ped) > Config.BreakSpeedInHotzone then
                    stopProtection('bewegung_hotzone')
                end
            end
        end

        Wait(0)
    end
end)

exports('IsSpawnProtectionActive', function()
    return protectionActive, protectionReason, protectionEndsAt
end)
