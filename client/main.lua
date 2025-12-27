CreateThread(function()
    while true do
        if Limiter.active or Cruise.active then
            local ped = PlayerPedId()

            if not IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then
                Limiter.active = false
                Cruise.active = false
                Limiter.vehicle = nil
                Cruise.vehicle = nil
                Wait(500)
            else
                local vehicle = GetVehiclePedIsIn(ped, false)

                if Limiter.active and not VehicleExtras.limiter then
                    Limiter.active = false
                    Limiter.vehicle = nil
                end

                if Cruise.active and not VehicleExtras.cruise then
                    Cruise.active = false
                    Cruise.vehicle = nil
                end

                if Limiter.active and vehicle == Limiter.vehicle then
                    if GetEntitySpeed(vehicle) > Limiter.speed + 0.5 then
                        SetVehicleForwardSpeed(vehicle, Limiter.speed)
                    end
                end

                if Cruise.active and vehicle == Cruise.vehicle then
                    if IsControlPressed(0, 72) then
                        Cruise.active = false
                        Cruise.vehicle = nil
                    else
                        local s = GetEntitySpeed(vehicle)
                        if s < Cruise.speed - 0.5 then
                            SetVehicleForwardSpeed(vehicle, s + 0.3)
                        elseif s > Cruise.speed + 0.5 then
                            SetVehicleForwardSpeed(vehicle, s - 0.3)
                        end
                    end
                end
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)
