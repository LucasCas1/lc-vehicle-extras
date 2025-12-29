CreateThread(function()
    while true do
        if Cruise and Cruise.active then
            local ped = PlayerPedId()

            if not IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then
                Cruise.active = false
                Cruise.vehicle = nil
                Wait(500)
            else
                local vehicle = GetVehiclePedIsIn(ped, false)

                if Cruise.active and not VehicleExtras.cruise then
                    Cruise.active = false
                    Cruise.vehicle = nil
                end

                if Cruise.active and vehicle == Cruise.vehicle then
                    if IsControlPressed(0, 72) then -- S / Brake
                        Cruise.active = false
                        Cruise.vehicle = nil
                        Notify('Cruise control desativado')
                    else
                        local s = GetEntitySpeed(vehicle)
                        -- Simples manutenção de velocidade (meio agressiva, mas é o código legacy)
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
