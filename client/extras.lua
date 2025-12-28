-- =====================================================
-- INIT
-- =====================================================
CreateThread(function()
    Wait(500)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end)

-- =====================================================
-- UTILIDADES
-- =====================================================
local function GetPlayerVehicle()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return nil end
    return GetVehiclePedIsIn(ped, false)
end

local function IsDriver(veh)
    return GetPedInVehicleSeat(veh, -1) == PlayerPedId()
end


-- =====================================================
-- ÍNDICES
-- =====================================================
local WindowIndex = { fl=0, fr=1, rl=2, rr=3 }
local DoorIndex   = { fl=0, fr=1, rl=2, rr=3, hood=4, trunk=5 }
local SeatIndex   = { driver=-1, passenger=0, rl=1, rr=2 }

-- =====================================================
-- ABRIR MENU
-- =====================================================
RegisterCommand('extrasmenu', function()
    local veh = GetPlayerVehicle()
    if not veh then return end

    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open' })
end, false)

RegisterKeyMapping('extrasmenu', 'Abrir menu de extras do veículo', 'keyboard', 'F7')

-- =====================================================
-- JANELAS
-- =====================================================
RegisterNUICallback('toggleWindow', function(data, cb)
    local veh = GetPlayerVehicle()
    if not veh then cb(false) return end

    local index = WindowIndex[data.window]
    if index == nil then cb(false) return end

    if IsVehicleWindowIntact(veh, index) then
        RollDownWindow(veh, index)
    else
        RollUpWindow(veh, index)
    end

    cb(true)
end)

-- =====================================================
-- PORTAS
-- =====================================================
RegisterNUICallback('toggleDoor', function(data, cb)
    local veh = GetPlayerVehicle()
    if not veh then cb(false) return end

    local index = DoorIndex[data.door]
    if index == nil then cb(false) return end

    if GetVehicleDoorAngleRatio(veh, index) > 0.1 then
        SetVehicleDoorShut(veh, index, false)
    else
        SetVehicleDoorOpen(veh, index, false, false)
    end

    cb(true)
end)

-- =====================================================
-- ASSENTOS
-- =====================================================
RegisterNUICallback('changeSeat', function(data, cb)
    local veh = GetPlayerVehicle()
    if not veh then cb(false) return end

    local seat = SeatIndex[data.seat]
    if seat == nil then cb(false) return end

    TaskWarpPedIntoVehicle(PlayerPedId(), veh, seat)
    cb(true)
end)

-- =====================================================
-- LUZES (ON / OFF)
-- =====================================================
RegisterNUICallback('toggleLights', function(_, cb)
    local veh = GetPlayerVehicle()
    if not veh or not IsDriver(veh) then
        cb(false)
        return
    end

    local lightsOn, _ = GetVehicleLightsState(veh)

    if lightsOn == 0 then
        -- LIGAR farol
        SetVehicleLights(veh, 0)
    else
        -- DESLIGAR farol (correto)
        SetVehicleLights(veh, 1)
    end

    cb(true)
end)


-- =====================================================
-- FECHAR MENU
-- =====================================================
RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    cb(true)
end)
