-- =====================================================
-- CONFIG & CONSTANTES
-- =====================================================
local Config = {
    ShuffleLoopInterval = 1000, -- Intervalo de verificação para prevenir shuffle
    PreventShuffleFlag = 184
}

local WindowIndex = { fl = 0, fr = 1, rl = 2, rr = 3 }
local DoorIndex   = { fl = 0, fr = 1, rl = 2, rr = 3, hood = 4, trunk = 5 }
local SeatIndex   = { driver = -1, passenger = 0, rl = 1, rr = 2 }

-- Estado local
local menuOpen = false

-- =====================================================
-- UTILIDADES / HELPERS
-- =====================================================

---Retorna o veículo atual do jogador se ele estiver em um.
---@param requireDriver boolean? Se true, requer que o jogador seja o motorista.
---@return integer|nil vehicle Handle do veículo ou nil
local function GetCurrentVehicle(requireDriver)
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return nil end
    
    local veh = GetVehiclePedIsIn(ped, false)
    
    if requireDriver then
        if GetPedInVehicleSeat(veh, -1) ~= ped then
            return nil
        end
    end
    
    return veh
end

-- =====================================================
-- LOOP: CONFIGURAÇÃO DE PED (PREVENT SHUFFLE)
-- =====================================================
CreateThread(function()
    while true do
        local sleep = Config.ShuffleLoopInterval
        local ped = PlayerPedId()
        
        if IsPedInAnyVehicle(ped, false) then
            SetPedConfigFlag(ped, Config.PreventShuffleFlag, true)
        else
            -- Se não estiver em veículo, podemos checar com menos frequência
            sleep = 2000 
        end
        
        Wait(sleep)
    end
end)

-- =====================================================
-- SINCRONIZAÇÃO DE ESTADO (NUI)
-- =====================================================

local function SendLightsState(veh)
    local active = false
    if veh and veh ~= 0 then
        local state, _ = GetVehicleLightsState(veh)
        active = (state == 1)
    end
    SendNUIMessage({ action = 'updateLightsState', active = active })
end

local function SendSeatsState(veh)
    if not veh or veh == 0 then return end
    
    local ped = PlayerPedId()
    local activeSeat = nil
    
    -- Verifica qual assento o ped está ocupando
    for name, index in pairs(SeatIndex) do
        if GetPedInVehicleSeat(veh, index) == ped then
            activeSeat = name
            break
        end
    end
    
    SendNUIMessage({ action = 'updateSeatsState', active = activeSeat })
end

local function SendWindowsState(veh)
    if not veh or veh == 0 then return end
    local states = {}
    for name, index in pairs(WindowIndex) do
        -- IsVehicleWindowIntact retorna true se a janela está INTEIRA (fechada)
        -- Na UI, 'active' significa 'aberta'. Então invertemos.
        states[name] = not IsVehicleWindowIntact(veh, index)
    end
    SendNUIMessage({ action = 'updateWindowsState', states = states })
end

local function SendDoorsState(veh)
    if not veh or veh == 0 then return end
    local states = {}
    for name, index in pairs(DoorIndex) do
        -- GetVehicleDoorAngleRatio > 0 significa que está aberta
        states[name] = GetVehicleDoorAngleRatio(veh, index) > 0.1
    end
    SendNUIMessage({ action = 'updateDoorsState', states = states })
end

-- =====================================================
-- LIMITE DE VELOCIDADE
-- =====================================================
-- =====================================================
-- LIMITE DE VELOCIDADE
-- =====================================================
local VehicleLimits = {} -- Armazena a velocidade definida por veículo: { [vehicleHandle] = speedMS }
local LimiterState = { active = false, vehicle = nil, speed = 0.0 }

-- Helper para obter velocidade salva ou padrão
local function GetVehicleLimit(veh)
    return VehicleLimits[veh]
end

-- Loop de Força Bruta (Garante que o limite não seja removido por outros scripts/handling)
CreateThread(function()
    while true do
        local sleep = 1000
        if LimiterState.active and LimiterState.vehicle then
            local veh = LimiterState.vehicle
            local ped = PlayerPedId()
            
            -- Verifica se ainda está no veículo e no banco do motorista
            if DoesEntityExist(veh) and GetPedInVehicleSeat(veh, -1) == ped then
                sleep = 0
                
                -- Método 1: Tenta o nativo padrão
                SetEntityMaxSpeed(veh, LimiterState.speed)

                -- Método 2: "Corte de Combustível" (Mais suave que forçar a velocidade)
                -- Se passar do limite, desabilita o acelerador para o carro parar de ganhar velocidade
                local current = GetEntitySpeed(veh)
                if current > LimiterState.speed then
                     DisableControlAction(0, 71, true) -- Desativa Aceleração (W / RT)
                end
            else
                -- Desativa se sair do carro
                LimiterState.active = false
                LimiterState.vehicle = nil
                LimiterState.speed = 0.0
                SendNUIMessage({ action = 'updateLimiterState', active = false })
            end
        end
        Wait(sleep)
    end
end)

local function ManageLimiter(veh)
    -- Se já estava ativo no mesmo veículo, desativa
    if LimiterState.active and LimiterState.vehicle == veh then
        LimiterState.active = false
        LimiterState.vehicle = nil
        SetEntityMaxSpeed(veh, 999.0) -- Remove limite
        SendNUIMessage({ action = 'updateLimiterState', active = false })
        Notify('Limitador desativado')
    else
        -- Ativa
        local targetSpeed = GetVehicleLimit(veh)
        
        -- Se não tiver limite salvo via comando, usa a atual
        if not targetSpeed then
            local current = GetEntitySpeed(veh)
            print('[DEBUG] Limitador: Sem preset. Velocidade atual: ' .. current)
            if current < 2.0 then 
                Notify('Velocidade muito baixa para travar', 'error')
                return 
            end
            targetSpeed = current
        else
            print('[DEBUG] Limitador: Usando preset salvo: ' .. targetSpeed)
        end
        
        LimiterState.active = true
        LimiterState.vehicle = veh
        LimiterState.speed = targetSpeed -- Salva para o loop
        SetEntityMaxSpeed(veh, targetSpeed)
        print('[DEBUG] Limitador: SetEntityMaxSpeed aplicado: ' .. targetSpeed)
        
        SendNUIMessage({ action = 'updateLimiterState', active = true })
        
        local label = SpeedLabel() -- Função do utils.lua
        local displaySpeed = math.floor(FromMS(targetSpeed))
        Notify('Limitador ativado: ' .. displaySpeed .. ' ' .. label)
    end
end

-- Comando /limitador [velocidade]
RegisterCommand('limitador', function(source, args)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    
    if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then 
        Notify('Você precisa estar dirigindo um veículo', 'error')
        return 
    end

    local input = tonumber(args[1])
    if not input or input <= 0 then
        Notify('Uso: /limitador [velocidade]', 'error')
        return
    end

    -- Converte input (kmh/mph) para m/s
    local speedMS = ToMS(input) 
    
    -- Salva no veículo atual
    VehicleLimits[veh] = speedMS
    
    local label = SpeedLabel()
    Notify('Velocidade do limitador definida para ' .. input .. ' ' .. label)
    
    -- Se o limitador já estiver ativo neste carro, atualiza em tempo real
    if LimiterState.active and LimiterState.vehicle == veh then
        LimiterState.speed = speedMS -- ATUALIZA O ESTADO DO LOOP
        SetEntityMaxSpeed(veh, speedMS)
        Notify('Limitador atualizado em tempo real')
    end
end)

local function SendNeonState(veh)
    if not veh or veh == 0 then return end
    local anyOn = false
    for i = 0, 3 do
        if IsVehicleNeonLightEnabled(veh, i) then
            anyOn = true
            break
        end
    end
    SendNUIMessage({ action = 'updateNeonState', active = anyOn })
end

local function SendVehicleConfig(veh)
    if not veh or veh == 0 then return end
    
    local doors = {}
    for name, index in pairs(DoorIndex) do
        -- DoesVehicleHaveDoor nativo retorna se a porta existe
        doors[name] = DoesVehicleHaveDoor(veh, index)
    end

    local windows = {}
    for name, index in pairs(WindowIndex) do
        -- Não existe check nativo confiável para "janela existe", mas geralmente:
        -- Janela da frente (0/1) existe se a porta da frente (0/1) existir.
        -- Janela de trás (2/3) existe se a porta de trás (2/3) existir.
        if name == 'fl' then windows[name] = doors['fl'] 
        elseif name == 'fr' then windows[name] = doors['fr'] 
        elseif name == 'rl' then windows[name] = doors['rl'] 
        elseif name == 'rr' then windows[name] = doors['rr'] 
        else windows[name] = true end
    end
    
    local seats = {}
    local maxSeats = GetVehicleMaxNumberOfPassengers(veh)
    for name, index in pairs(SeatIndex) do
        -- Se o índice do assento for menor que maxSeats (considerando motorista -1 e API retornando passageiros)
        -- Driver (-1) sempre existe se o carro anda. Passageiros são 0 a max-1.
        if index == -1 then
            seats[name] = true
        else
            seats[name] = index < maxSeats
        end
    end
    
    SendNUIMessage({
        action = 'setupVehicleConfig',
        doors = doors,
        seats = seats,
        windows = windows
    })
end

-- =====================================================
-- NEON
-- =====================================================
local function ManageNeon(veh)
    -- Verifica estado atual (se qualquer um estiver ligado, assumimos que é para desligar)
    local anyOn = false
    for i = 0, 3 do
        if IsVehicleNeonLightEnabled(veh, i) then
            anyOn = true
            break
        end
    end

    if anyOn then
        -- Desligar todos
        for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, false) end
        SendNUIMessage({ action = 'updateNeonState', active = false })
    else
        -- Ligar todos (Apenas se o veículo "deveria" ter, mas a API nativa não diz isso)
        -- Togglando todos para verdadeiro
        for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, true) end
        SendNUIMessage({ action = 'updateNeonState', active = true })
    end
end

-- =====================================================
-- CONTROLE DO MENU
-- =====================================================

local function OpenMenu()
    local veh = GetCurrentVehicle(false)
    if not veh then return end

    menuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open' })

    SendLightsState(veh)
    SendSeatsState(veh)
    SendWindowsState(veh)
    SendDoorsState(veh)
    SendLightsState(veh)
    SendSeatsState(veh)
    SendWindowsState(veh)
    SendDoorsState(veh)
    SendNeonState(veh)
    SendVehicleConfig(veh)
end

local function CloseMenu()
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterCommand('extrasmenu', function()
    if menuOpen then CloseMenu() else OpenMenu() end
end, false)

RegisterKeyMapping('extrasmenu', 'Abrir/Fechar menu de extras do veículo', 'keyboard', 'F7')

-- =====================================================
-- CALLBACKS NUI (JANELAS, PORTAS, ETC)
-- =====================================================

RegisterNUICallback('toggleWindow', function(data, cb)
    local veh = GetCurrentVehicle(false)
    if not veh then cb(false) return end

    local index = WindowIndex[data.window]
    if index == nil then cb(false) return end

    -- Determina o novo estado baseado no estado ATUAL
    local isIntact = IsVehicleWindowIntact(veh, index)
    if isIntact then
        RollDownWindow(veh, index)
        -- Envia feedback imediato para a UI (Aberto = true)
        SendNUIMessage({ action = 'updateWindowsState', states = { [data.window] = true } })
    else
        RollUpWindow(veh, index)
        -- Envia feedback imediato para a UI (Fechado = false)
        SendNUIMessage({ action = 'updateWindowsState', states = { [data.window] = false } })
    end
    cb(true)
end)

RegisterNUICallback('toggleDoor', function(data, cb)
    local veh = GetCurrentVehicle(false)
    if not veh then cb(false) return end

    local index = DoorIndex[data.door]
    if index == nil then cb(false) return end

    local isOpen = GetVehicleDoorAngleRatio(veh, index) > 0.1
    if isOpen then
        SetVehicleDoorShut(veh, index, false)
        SendNUIMessage({ action = 'updateDoorsState', states = { [data.door] = false } })
    else
        SetVehicleDoorOpen(veh, index, false, false)
        SendNUIMessage({ action = 'updateDoorsState', states = { [data.door] = true } })
    end
    cb(true)
end)

RegisterNUICallback('changeSeat', function(data, cb)
    local veh = GetCurrentVehicle(false)
    if not veh then cb(false) return end

    local seat = SeatIndex[data.seat]
    if seat == nil then cb(false) return end

    -- Tenta mudar de assento apenas se estiver livre
    -- (Nota: TaskWarp força a entrada, mas é bom checar)
    if IsVehicleSeatFree(veh, seat) then
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, seat)
        -- Reaplica a flag para garantir que não troque de novo indesejadamente
        SetPedConfigFlag(PlayerPedId(), Config.PreventShuffleFlag, true)
        
        Wait(50) -- Pequeno delay para atualizar estado
        SendSeatsState(veh)
        cb(true)
    else
        -- Opcional: Notificar que assento está ocupado
        cb(false)
    end
end)

RegisterNUICallback('toggleLights', function(_, cb)
    local veh = GetCurrentVehicle(true) -- Requer ser motorista
    if not veh then cb(false) return end

    SetControlNormal(0, 74, 1.0) -- INPUT_VEH_HEADLIGHT (H)
    Wait(50)
    SendLightsState(veh)
    cb(true)
end)

RegisterNUICallback('toggleLimiter', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end

    ManageLimiter(veh)
    cb(true)
end)

RegisterNUICallback('toggleNeon', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end

    ManageNeon(veh)
    cb(true)
end)

RegisterNUICallback('close', function(_, cb)
    CloseMenu()
    cb(true)
end)
