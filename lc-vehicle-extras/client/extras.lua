-- =====================================================
-- ESCONDER UI AO INICIAR RESOURCE
-- =====================================================
CreateThread(function()
    Wait(5)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end)

-- =====================================================
-- UTILIDADES DE VEÍCULO
-- =====================================================
local VehicleData = {}

local function GetPlayerVehicle()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return nil end
    return GetVehiclePedIsIn(ped, false)
end

local function IsDriver(veh)
    return GetPedInVehicleSeat(veh, -1) == PlayerPedId()
end

local function GetVehiclePlate(veh)
    return string.gsub(GetVehicleNumberPlateText(veh), "%s+", "")
end

local function GetOrCreateVehicleData(veh)
    local plate = GetVehiclePlate(veh)

    if not VehicleData[plate] then
        VehicleData[plate] = {
            limiter = false,
            cruise  = false,
            highbeam = false,
            windows = { fl=false, fr=false, rl=false, rr=false },
            doors   = { fl=false, fr=false, rl=false, rr=false, hood=false, trunk=false }
        }
    end

    return VehicleData[plate]
end

-- =====================================================
-- VEHICLE INFO
-- =====================================================
local VehicleClassLabel = {
    [0]  = 'Compact',
    [1]  = 'Sedan',
    [2]  = 'SUV',
    [3]  = 'Coupe',
    [4]  = 'Muscle',
    [5]  = 'Sport Classic',
    [6]  = 'Sport',
    [7]  = 'Super',
    [8]  = 'Motorcycle',
    [9]  = 'Off-road',
    [10] = 'Industrial',
    [11] = 'Utility',
    [12] = 'Van',
    [13] = 'Cycle',
    [14] = 'Boat',
    [15] = 'Helicopter',
    [16] = 'Plane',
    [17] = 'Service',
    [18] = 'Emergency',
    [19] = 'Military',
    [20] = 'Commercial',
    [21] = 'Train'
}

local function GetVehicleInfo(veh)
    local model = GetEntityModel(veh)
    local display = GetDisplayNameFromVehicleModel(model)
    local modelName = GetLabelText(display)

    local classId = GetVehicleClass(veh)
    local className = VehicleClassLabel[classId] or 'Unknown'

    return modelName, className
end

-- =====================================================
-- LIGHTS STATE → NUI
-- =====================================================
local function SendLightsState(veh)
    local lightsState, _ = GetVehicleLightsState(veh)

    SendNUIMessage({
        action   = 'updateLightsState',
        lightsOn = (lightsState ~= 0)
    })
end

-- =====================================================
-- ÍNDICES
-- =====================================================
local WindowIndex = { fl=0, fr=1, rl=2, rr=3 }

local DoorIndex = {
    fl = 0,
    fr = 1,
    rl = 2,
    rr = 3,
    hood = 4,
    trunk = 5
}

local SeatIndex = {
    driver     = -1,
    passenger  = 0,
    rl         = 1,
    rr         = 2
}

-- =====================================================
-- ABRIR MENU
-- =====================================================
RegisterCommand('extrasmenu', function()
    local veh = GetPlayerVehicle()
    if not veh then return end

    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open' })

    -- vehicle info
    local modelName, className = GetVehicleInfo(veh)
    SendNUIMessage({
        action = 'setVehicleInfo',
        model  = modelName,
        class  = className
    })

    SendNUIMessage({ action = 'permissions', isDriver = IsDriver(veh) })

    SendLightsState(veh)
end, false)

RegisterKeyMapping('extrasmenu', 'Abrir menu de extras do veículo', 'keyboard', 'F7')

-- =====================================================
-- LIGHTS
-- =====================================================
RegisterNUICallback('toggleLights', function(_, cb)
    local veh = GetPlayerVehicle()
    if not veh or not IsDriver(veh) then cb('fail') return end

    local lightsState, _ = GetVehicleLightsState(veh)

    if lightsState == 0 then
        SetVehicleLights(veh, 0) -- ligar
    else
        SetVehicleLights(veh, 2) -- desligar
    end

    SendLightsState(veh)
    cb('ok')
end)

RegisterNUICallback('toggleHighBeam', function(_, cb)
    local veh = GetPlayerVehicle()
    if not veh or not IsDriver(veh) then cb('fail') return end

    local lightsState, _ = GetVehicleLightsState(veh)
    if lightsState == 0 then
        cb('light_off')
        return
    end

    local data = GetOrCreateVehicleData(veh)
    data.highbeam = not data.highbeam
    SetVehicleFullbeam(veh, data.highbeam)

    cb('ok')
end)

-- =====================================================
-- FECHAR MENU
-- =====================================================
RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    cb('ok')
end)
