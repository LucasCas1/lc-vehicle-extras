-- QBCore automático (ou standalone)
local hasQBCore = false
QBCore = nil

CreateThread(function()
    if GetResourceState('qb-core') == 'started' then
        QBCore = exports['qb-core']:GetCoreObject()
        hasQBCore = true
    end
end)

function Notify(msg, type)
    if hasQBCore and QBCore then
        QBCore.Functions.Notify(msg, type or 'primary')
    else
        SetNotificationTextEntry("STRING")
        AddTextComponentString(msg)
        DrawNotification(false, false)
    end
end

-- Conversões
function ToMS(speed)
    return Config.SpeedUnit == 'kmh' and speed / 3.6 or speed / 2.237
end

function FromMS(speed)
    return Config.SpeedUnit == 'kmh' and speed * 3.6 or speed * 2.237
end

function SpeedLabel()
    return Config.SpeedUnit == 'kmh' and 'km/h' or 'mph'
end

-- Bloqueio por tipo
function IsVehicleAllowed(vehicle)
    local class = GetVehicleClass(vehicle)
    if class == 14 and Config.BlockedVehicles.Boats then return false end
    if class == 15 and Config.BlockedVehicles.Helicopters then return false end
    if class == 16 and Config.BlockedVehicles.Planes then return false end
    return true
end

-- Globais para compatibilidade (Legacy)
VehicleExtras = {
    cruise = true,
    limiter = true
}
