Limiter = {
    active = false,
    speed = 0.0,
    vehicle = nil
}

RegisterCommand('limitador', function(_, args)
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if GetPedInVehicleSeat(vehicle, -1) ~= ped then return end
    if not IsVehicleAllowed(vehicle) then return end
    if not VehicleExtras.limiter then
        Notify('Limitador desligado no menu', 'error')
        return
    end

    local v = tonumber(args[1])
    if not v or v < 0 or v > Config.MaxSpeed then return end

    if v == 0 then
        Limiter.active = false
        Limiter.vehicle = nil
        SetEntityMaxSpeed(vehicle, 999.0)
        Notify('Limitador desligado')
        return
    end

    Limiter.active = true
    Limiter.speed = ToMS(v)
    Limiter.vehicle = vehicle
    SetEntityMaxSpeed(vehicle, Limiter.speed)
    Notify('Limitador ajustado para '..v..' '..SpeedLabel(), 'success')
end)
