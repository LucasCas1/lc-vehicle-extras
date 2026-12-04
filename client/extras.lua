-- =====================================================
-- CONFIG & CONSTANTES
-- =====================================================
local InternalConfig = {
    ShuffleLoopInterval = 1000, -- Intervalo de verificação para prevenir shuffle
    PreventShuffleFlag = 184,
    ExpectedConfigVersion = '1.0.0'
}

-- Validação de Versão
if Config.Version ~= InternalConfig.ExpectedConfigVersion then
    print('^1[LC-EXTRAS] AVISO: Versão do config.lua incompatível!^7')
    print('^1esperado: ' .. InternalConfig.ExpectedConfigVersion .. ' | Encontrado: ' .. (Config.Version or 'Nulo') .. '^7')
    print('^3Recomenda-se atualizar o config.lua para evitar erros.^7')
end

local WindowIndex = { fl = 0, fr = 1, rl = 2, rr = 3 }
local DoorIndex   = { fl = 0, fr = 1, rl = 2, rr = 3, hood = 4, trunk = 5 }
local SeatIndex   = { driver = -1, passenger = 0, rl = 1, rr = 2 }

local VehicleClasses = {
    [0] = 'Compacts', [1] = 'Sedans', [2] = 'SUVs', [3] = 'Coupes',
    [4] = 'Muscle', [5] = 'Sports Classics', [6] = 'Sports', [7] = 'Super',
    [8] = 'Motorcycles', [9] = 'Off-road', [10] = 'Industrial', [11] = 'Utility',
    [12] = 'Vans', [13] = 'Cycles', [14] = 'Boats', [15] = 'Helicopters',
    [16] = 'Planes', [17] = 'Service', [18] = 'Emergency', [19] = 'Military',
    [20] = 'Commercial', [21] = 'Trains', [22] = 'Open Wheel'
}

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
        local sleep = InternalConfig.ShuffleLoopInterval
        local ped = PlayerPedId()
        
        if IsPedInAnyVehicle(ped, false) then
            SetPedConfigFlag(ped, InternalConfig.PreventShuffleFlag, true)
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
        -- GetVehicleLightsState retorna: bool retval, bool lightsOn, bool highbeamsOn
        local _, lightsOn, _ = GetVehicleLightsState(veh)
        active = (lightsOn == 1 or lightsOn == true)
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
                -- Desativa se sair do carro (remove o limite da entidade para não ficar travado)
                if DoesEntityExist(veh) then
                    SetEntityMaxSpeed(veh, 999.0)
                end
                LimiterState.active = false
                LimiterState.vehicle = nil
                LimiterState.speed = 0.0
                SendNUIMessage({ action = 'updateLimiterState', active = false })
            end
        end
        Wait(sleep)
    end
end)

local function SendLimiterState(veh)
    -- Se veh for nil, assume false
    local active = (LimiterState.active and LimiterState.vehicle == veh)
    SendNUIMessage({ action = 'updateLimiterState', active = active })
end

local function ManageLimiter(veh)
    -- Se já estava ativo no mesmo veículo, desativa
    if LimiterState.active and LimiterState.vehicle == veh then
        LimiterState.active = false
        LimiterState.vehicle = nil
        SetEntityMaxSpeed(veh, 999.0) -- Remove limite
        SendLimiterState(veh)
        Notify('Limitador desativado')
    else
        -- Ativa
        local targetSpeed = GetVehicleLimit(veh)
        
        -- Se não tiver limite salvo via comando, usa a atual
        if not targetSpeed then
            local current = GetEntitySpeed(veh)
            if current < 2.0 then 
                Notify('Velocidade muito baixa para travar', 'error')
                return 
            end
            targetSpeed = current
        else
            -- Preset salvo
        end
        
        LimiterState.active = true
        LimiterState.vehicle = veh
        LimiterState.speed = targetSpeed -- Salva para o loop
        SetEntityMaxSpeed(veh, targetSpeed)
        
        SendLimiterState(veh)
        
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

    -- Opção A: Validação de Segurança
    if Config.MaxSpeed and input > Config.MaxSpeed then
        Notify('Velocidade acima do permitido. Máximo: ' .. Config.MaxSpeed .. ' ' .. SpeedLabel(), 'error')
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

local function SendSignalState(veh)
    if not veh or veh == 0 then return end
    
    -- Revertendo para estado "Funcional":
    -- Index 1 (Left?) -> Value 1
    -- Index 0 (Right?) -> Value 2
    
    local lightsState = GetVehicleIndicatorLights(veh)
    
    SendNUIMessage({
        action = 'updateSignalState',
        left = (lightsState == 1 or lightsState == 3), -- Left é 1
        right = (lightsState == 2 or lightsState == 3), -- Right é 2
        hazard = (lightsState == 3)
    })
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
    
    -- Infos do Veículo
    local modelHash = GetEntityModel(veh)
    local displayName = GetDisplayNameFromVehicleModel(modelHash)
    local labelText = GetLabelText(displayName)
    local modelName = (labelText ~= 'NULL') and labelText or displayName

    local classId = GetVehicleClass(veh)
    local className = VehicleClasses[classId] or 'Unknown'

    local ped = PlayerPedId()
    local isDriver = (GetPedInVehicleSeat(veh, -1) == ped)

    SendNUIMessage({
        action = 'setupVehicleConfig',
        doors = doors,
        seats = seats,
        windows = windows,
        info = { model = modelName, class = className },
        isDriver = isDriver,
        config = {
            title = Config.UITitle,
            subtitle = Config.UISubtitle,
            color = Config.PrimaryColor,
            textColor = Config.TextColor,
            mutedColor = Config.MutedColor
        }
    })
end

-- =====================================================
-- SINALIZAÇÃO
-- =====================================================
local function ManageIndicator(veh, dir)
    -- dir: 'left' ou 'right'
    local current = GetVehicleIndicatorLights(veh)
    -- 0: Off, 1: Left, 2: Right, 3: Hazard
    
    if dir == 'left' then
        -- Estado Step 816: Left sets Index 1.
        local isLeftOn = (current == 1 or current == 3)
        local newState = not isLeftOn
        
        SetVehicleIndicatorLights(veh, 1, newState) -- 1 = Left check
        
    elseif dir == 'right' then
        -- Estado Step 816: Right sets Index 0.
        local isRightOn = (current == 2 or current == 3)
        local newState = not isRightOn
        
        SetVehicleIndicatorLights(veh, 0, newState) -- 0 = Right check
    end
    
    SendSignalState(veh)
end

local function ManageHazard(veh)
    local current = GetVehicleIndicatorLights(veh)
    if current == 3 then
        -- Desliga tudo se já estiver em alerta
        SetVehicleIndicatorLights(veh, 0, false)
        SetVehicleIndicatorLights(veh, 1, false)
    else
        -- Liga tudo
        SetVehicleIndicatorLights(veh, 0, true)
        SetVehicleIndicatorLights(veh, 1, true)
    end
    SendSignalState(veh)
end

-- =====================================================
-- MOTOR
-- =====================================================

local function SendEngineState(veh)
    local active = false
    if veh and veh ~= 0 then
        active = GetIsVehicleEngineRunning(veh)
    end
    SendNUIMessage({ action = 'updateEngineState', active = active })
end

local function ManageEngine(veh)
    if not veh or veh == 0 then return end
    local isRunning = GetIsVehicleEngineRunning(veh)
    local targetState = not isRunning
    
    -- Toggle INSTANTÂNEO (instant = true) para feedback visual imediato
    SetVehicleEngineOn(veh, targetState, true, true) 
    
    -- Envia estado imediatamente
    SendEngineState(veh)
end

-- =====================================================
-- CONTROLE DO MENU
-- =====================================================

local function CloseMenu()
    menuOpen = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ action = 'close' })
end

local function OpenMenu()
    local veh = GetCurrentVehicle(false) -- Permite Passageiros abrirem
    if not veh then return end
    
    -- Verifica se o veículo é permitido (Barcos, Helicópteros, etc)
    if not IsVehicleAllowed(veh) then
        Notify('Este veículo não possui sistema de extras acessível.', 'error')
        return
    end

    menuOpen = true
    SetNuiFocus(true, true) -- Teclado e Mouse no NUI
    
    -- Se permitir dirigir, mantém inputs do jogo e inicia thread de controle
    if Config.AllowDriveInMenu then
        SetNuiFocusKeepInput(true)
    else
        SetNuiFocusKeepInput(false)
    end
    
    SendNUIMessage({ action = 'open' })

    SendLightsState(veh)
    SendSeatsState(veh)
    SendWindowsState(veh)
    SendDoorsState(veh)
    SendSignalState(veh)
    SendEngineState(veh) -- Sync Motor
    SendLimiterState(veh) -- Sync Limitador
    SendVehicleConfig(veh)

    -- Thread para gerenciar controles enquanto menu aberto
    CreateThread(function()
        while menuOpen do
            -- Fecha automaticamente se saiu/morreu/trocou de veículo
            if GetCurrentVehicle(false) ~= veh or IsEntityDead(PlayerPedId()) then
                CloseMenu()
                break
            end

            -- Se permitir dirigir, precisamos bloquear Câmera e Ataque manualmente
            if Config.AllowDriveInMenu then
                -- Bloqueia movimento da câmera (Mouse Look)
                DisableControlAction(0, 1, true) -- LookLeftRight
                DisableControlAction(0, 2, true) -- LookUpDown
                
                -- Bloqueia Ataque/Clique
                DisableControlAction(0, 24, true) -- Attack
                DisableControlAction(0, 257, true) -- Attack 2
            end

            -- Desabilita ESC/Back SEMPRE para garantir o fechamento correto pelo script
            DisableControlAction(0, 177, true)
            DisableControlAction(0, 200, true)
            
            if IsDisabledControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200) then
                CloseMenu()
            end
            
            -- Se NÃO permite dirigir, não precisamos de Wait(0) agressivo, pode ser maior?
            -- Não, pois precisamos capturar o ESC instantaneamente. 
            -- Mas se não estiver "Keeping Input", o jogo já pausa inputs nativamente?
            -- SetNuiFocus(true, true) já bloqueia inputs de jogo SE KeepInput for false.
            -- Porém, o ESC ainda precisa ser tratado para fechar o NUI.
            Wait(0)
        end
    end)
end



RegisterCommand('extrasmenu', function()
    if menuOpen then CloseMenu() else OpenMenu() end
end, false)

local menuKey = (Config and Config.MenuKey) or 'Y'
RegisterKeyMapping('extrasmenu', 'Abrir/Fechar menu de extras do veículo', 'keyboard', menuKey)

-- =====================================================
-- CALLBACKS NUI (JANELAS, PORTAS, ETC)
-- =====================================================

RegisterNUICallback('toggleWindow', function(data, cb)
    local veh = GetCurrentVehicle(true) -- Requer motorista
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
    local veh = GetCurrentVehicle(true) -- Requer motorista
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
    -- Passageiros podem mudar de assento
    local veh = GetCurrentVehicle(false) 
    if not veh then cb(false) return end

    local seat = SeatIndex[data.seat]
    if seat == nil then cb(false) return end

    -- Tenta mudar de assento apenas se estiver livre
    -- (Nota: TaskWarp força a entrada, mas é bom checar)
    if IsVehicleSeatFree(veh, seat) then
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, seat)
        -- Reaplica a flag para garantir que não troque de novo indesejadamente
        SetPedConfigFlag(PlayerPedId(), InternalConfig.PreventShuffleFlag, true)
        
        Wait(50) -- Pequeno delay para atualizar estado
        SendSeatsState(veh)
        SendVehicleConfig(veh) -- Atualiza permissões (isDriver)
        cb(true)
    else
        -- Opcional: Notificar que assento está ocupado
        cb(false)
    end
end)

RegisterNUICallback('toggleLights', function(_, cb)
    local veh = GetCurrentVehicle(true) -- Requer ser motorista
    if not veh then cb(false) return end

    -- Usa o nativo direto (funciona mesmo com a NUI segurando o input)
    -- 3 = ligar / 4 = desligar, sem travar: o jogador ainda pode alternar com H
    local _, lightsOn = GetVehicleLightsState(veh)
    local isOn = (lightsOn == 1 or lightsOn == true)
    SetVehicleLights(veh, isOn and 4 or 3)
    Wait(50)
    SendLightsState(veh)
    cb(true)
end)

RegisterNUICallback('toggleEngine', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ManageEngine(veh)
    cb(true)
end)

RegisterNUICallback('toggleLimiter', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end

    ManageLimiter(veh)
    cb(true)
end)

RegisterNUICallback('toggleIndicator', function(data, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ManageIndicator(veh, data.dir)
    cb(true)
end)

RegisterNUICallback('toggleHazard', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ManageHazard(veh)
    cb(true)
end)

RegisterNUICallback('close', function(_, cb)
    CloseMenu()
    cb(true)
end)
