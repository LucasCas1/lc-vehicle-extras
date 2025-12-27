Cruise = {
    active = false,
    speed = 0.0,
    vehicle = nil
}

RegisterCommand('cruise', function()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if GetPedInVehicleSeat(vehicle, -1) ~= ped then return end
    if not IsVehicleAllowed(vehicle) then return end
    if not VehicleExtras.cruise then
        Notify('Cruise desligado no menu', 'error')
        return
    end

    local speed = GetEntitySpeed(vehicle)
    if FromMS(speed) < Config.MinCruiseSpeed then return end

    Cruise.active = true
    Cruise.speed = speed
    Cruise.vehicle = vehicle
    Notify('Cruise control ativado', 'success')
end)
