-- =====================================================
-- CONFIG & CONSTANTES
-- =====================================================
local InternalConfig = {
    PreventShuffleFlag = 184,
    ExpectedConfigVersion = '1.0.0',
    LimiterReapplyMs = 1000, -- Reaplica SetEntityMaxSpeed (caso outro script/handling remova)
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

-- Estado do menu
local Menu = {
    open = false,
    vehicle = nil,
    session = 0, -- muda a cada abertura; threads antigas param sozinhas
    last = {},   -- último payload enviado por action (para mandar só o que mudou)
}

-- =====================================================
-- HELPERS (ox_lib cache: sem polling de PlayerPedId/GetVehiclePedIsIn)
-- =====================================================

---Retorna o veículo atual do jogador (ou nil).
---@param requireDriver boolean? exige banco do motorista
---@return integer|nil
local function GetCurrentVehicle(requireDriver)
    local veh = cache.vehicle
    if not veh then return nil end
    if requireDriver and cache.seat ~= -1 then return nil end
    return veh
end

-- =====================================================
-- JANELAS: estado "abaixada" guardado no statebag do veículo
-- (IsVehicleWindowIntact não diferencia abaixada de quebrada)
-- =====================================================
local function GetWindowsDown(veh)
    return Entity(veh).state.lcWindows or {}
end

local function SetWindowDown(veh, name, down)
    local t = {}
    for k, v in pairs(GetWindowsDown(veh)) do t[k] = v end
    t[name] = down or nil
    -- Replicado quando o veículo é networked: outros motoristas veem o mesmo estado
    Entity(veh).state:set('lcWindows', t, NetworkGetEntityIsNetworked(veh))
end

-- =====================================================
-- ESTADO → MENSAGENS NUI
-- =====================================================
local Limiter = { vehicle = nil, speed = 0.0, id = 0 }

local function BuildLights(veh)
    local _, lightsOn = GetVehicleLightsState(veh)
    return { action = 'updateLightsState', active = (lightsOn == 1 or lightsOn == true) }
end

local function BuildSeats(veh)
    local activeSeat = nil
    for name, index in pairs(SeatIndex) do
        if index == cache.seat then activeSeat = name break end
    end
    return { action = 'updateSeatsState', active = activeSeat }
end

local function BuildWindows(veh)
    local down = GetWindowsDown(veh)
    local states = {}
    for name in pairs(WindowIndex) do
        states[name] = down[name] == true
    end
    return { action = 'updateWindowsState', states = states }
end

local function BuildDoors(veh)
    local states = {}
    for name, index in pairs(DoorIndex) do
        states[name] = GetVehicleDoorAngleRatio(veh, index) > 0.1
    end
    return { action = 'updateDoorsState', states = states }
end

local function BuildSignals(veh)
    local s = GetVehicleIndicatorLights(veh) -- 0: off, 1: esquerda, 2: direita, 3: alerta
    return { action = 'updateSignalState', left = (s == 1 or s == 3), right = (s == 2 or s == 3), hazard = (s == 3) }
end

local function BuildEngine(veh)
    return { action = 'updateEngineState', active = GetIsVehicleEngineRunning(veh) }
end

local function BuildLimiter(veh)
    return { action = 'updateLimiterState', active = (Limiter.vehicle == veh) }
end

local function BuildVehicleConfig(veh)
    local doors = {}
    for name, index in pairs(DoorIndex) do
        doors[name] = DoesVehicleHaveDoor(veh, index)
    end

    -- Sem nativo confiável para "janela existe": segue a porta correspondente
    local windows = {}
    for name in pairs(WindowIndex) do
        windows[name] = doors[name]
    end

    local seats = {}
    local maxSeats = GetVehicleMaxNumberOfPassengers(veh)
    for name, index in pairs(SeatIndex) do
        seats[name] = (index == -1) or (index < maxSeats)
    end

    local displayName = GetDisplayNameFromVehicleModel(GetEntityModel(veh))
    local labelText = GetLabelText(displayName)

    return {
        action = 'setupVehicleConfig',
        doors = doors,
        seats = seats,
        windows = windows,
        info = {
            model = (labelText ~= 'NULL') and labelText or displayName,
            class = VehicleClasses[GetVehicleClass(veh)] or 'Unknown'
        },
        isDriver = (cache.seat == -1),
        config = {
            title = Config.UITitle,
            subtitle = Config.UISubtitle,
            color = Config.PrimaryColor,
            textColor = Config.TextColor,
            mutedColor = Config.MutedColor,
            locale = GetUILocale()
        }
    }
end

local Builders = {
    BuildVehicleConfig, BuildLights, BuildSeats, BuildWindows,
    BuildDoors, BuildSignals, BuildEngine, BuildLimiter
}

---Monta o estado e retorna só as mensagens que mudaram desde o último envio.
local function CollectChanges(veh, force)
    local out = {}
    for i = 1, #Builders do
        local msg = Builders[i](veh)
        local encoded = json.encode(msg)
        if force or Menu.last[msg.action] ~= encoded then
            Menu.last[msg.action] = encoded
            out[#out + 1] = msg
        end
    end
    return out
end

---Envia imediatamente o que mudou (usado após cada ação e pelo loop de sync).
local function SyncMenu()
    if not Menu.open or not Menu.vehicle or not DoesEntityExist(Menu.vehicle) then return end
    local changes = CollectChanges(Menu.vehicle, false)
    if #changes > 0 then
        SendNUIMessage({ action = 'batch', updates = changes })
    end
end

-- =====================================================
-- ANTI-SHUFFLE (por evento, sem loop)
-- =====================================================
local function ApplyNoShuffle()
    SetPedConfigFlag(cache.ped, InternalConfig.PreventShuffleFlag, true)
end

if cache.vehicle then ApplyNoShuffle() end

-- =====================================================
-- LIMITADOR DE VELOCIDADE
-- =====================================================

-- Velocidade salva por placa (KVP local: sobrevive a garagem e a reinícios)
local function LimitKey(veh)
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+', '')
    return 'limit:' .. plate
end

local function GetSavedLimit(veh)
    local v = GetResourceKvpFloat(LimitKey(veh))
    return (v and v > 0) and v or nil
end

local function StopLimiter(notify)
    local veh = Limiter.vehicle
    if not veh then return end
    Limiter.vehicle = nil
    Limiter.id = Limiter.id + 1
    if DoesEntityExist(veh) then
        SetEntityMaxSpeed(veh, 999.0) -- Remove o limite da entidade
    end
    if notify then Notify(L('limiter_off')) end
    SyncMenu()
end

local function StartLimiter(veh, speed)
    Limiter.vehicle = veh
    Limiter.speed = speed
    Limiter.id = Limiter.id + 1
    local id = Limiter.id

    SetEntityMaxSpeed(veh, speed)

    CreateThread(function()
        local nextReapply = GetGameTimer() + InternalConfig.LimiterReapplyMs
        while Limiter.id == id do
            if not DoesEntityExist(veh) then
                StopLimiter(false)
                break
            end

            local now = GetGameTimer()
            if now >= nextReapply then
                SetEntityMaxSpeed(veh, Limiter.speed)
                nextReapply = now + InternalConfig.LimiterReapplyMs
            end

            local current = GetEntitySpeed(veh)
            if current > Limiter.speed then
                -- Corte de aceleração: precisa ser aplicado todo frame enquanto passar do limite
                DisableControlAction(0, 71, true)
                Wait(0)
            elseif current > Limiter.speed * 0.9 then
                Wait(0)   -- perto do limite: reage rápido
            else
                Wait(100) -- longe do limite: quase sem custo
            end
        end
    end)
end

local function ToggleLimiter(veh)
    if Limiter.vehicle == veh then
        StopLimiter(true)
        return
    end

    local targetSpeed = GetSavedLimit(veh)
    if not targetSpeed then
        local current = GetEntitySpeed(veh)
        if current < 2.0 then
            Notify(L('limiter_too_slow'), 'error')
            return
        end
        targetSpeed = current
    end

    StopLimiter(false) -- garante que só um veículo esteja limitado
    StartLimiter(veh, targetSpeed)
    SyncMenu()
    Notify(L('limiter_on', math.floor(FromMS(targetSpeed)), SpeedLabel()))
end

-- Comando /limitador [velocidade]
RegisterCommand('limitador', function(_, args)
    local veh = GetCurrentVehicle(true)
    if not veh then
        Notify(L('must_be_driving'), 'error')
        return
    end

    local input = tonumber(args[1])
    if not input or input <= 0 then
        Notify(L('limiter_usage'), 'error')
        return
    end

    if Config.MaxSpeed and input > Config.MaxSpeed then
        Notify(L('limiter_too_fast', Config.MaxSpeed, SpeedLabel()), 'error')
        return
    end

    local speedMS = ToMS(input)
    SetResourceKvpFloat(LimitKey(veh), speedMS)
    Notify(L('limiter_set', input, SpeedLabel()))

    -- Atualiza em tempo real se já estiver ativo neste carro
    if Limiter.vehicle == veh then
        Limiter.speed = speedMS
        SetEntityMaxSpeed(veh, speedMS)
        Notify(L('limiter_updated'))
    end
end)

-- =====================================================
-- SINALIZAÇÃO / MOTOR
-- =====================================================
local function ToggleIndicator(veh, dir)
    local current = GetVehicleIndicatorLights(veh)
    if dir == 'left' then
        SetVehicleIndicatorLights(veh, 1, not (current == 1 or current == 3)) -- índice 1 = esquerda
    elseif dir == 'right' then
        SetVehicleIndicatorLights(veh, 0, not (current == 2 or current == 3)) -- índice 0 = direita
    end
end

local function ToggleHazard(veh)
    local on = GetVehicleIndicatorLights(veh) ~= 3
    SetVehicleIndicatorLights(veh, 0, on)
    SetVehicleIndicatorLights(veh, 1, on)
end

local function ToggleEngine(veh)
    SetVehicleEngineOn(veh, not GetIsVehicleEngineRunning(veh), true, true)
end

-- =====================================================
-- CONTROLE DO MENU
-- =====================================================
local function CloseMenu()
    if not Menu.open then return end
    Menu.open = false
    Menu.vehicle = nil
    Menu.session = Menu.session + 1
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ action = 'close' })
end

local function OpenMenu()
    local veh = GetCurrentVehicle(false) -- Passageiros também podem abrir
    if not veh then return end

    if not IsVehicleAllowed(veh) then
        Notify(L('vehicle_blocked'), 'error')
        return
    end

    Menu.open = true
    Menu.vehicle = veh
    Menu.session = Menu.session + 1
    Menu.last = {}
    local session = Menu.session

    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(Config.AllowDriveInMenu == true)

    -- Estado inicial completo em UMA mensagem
    SendNUIMessage({ action = 'open', updates = CollectChanges(veh, true) })

    -- Sync periódico: reflete mudanças feitas fora do menu (H, setas, portas...)
    CreateThread(function()
        local interval = Config.MenuSyncInterval or 500
        while Menu.open and Menu.session == session do
            Wait(interval)
            if not (Menu.open and Menu.session == session) then break end

            if IsEntityDead(cache.ped) or not DoesEntityExist(veh) then
                CloseMenu()
                break
            end
            SyncMenu()
        end
    end)

    -- Com KeepInput o jogo recebe input: bloqueia câmera/ataque/ESC por frame
    if Config.AllowDriveInMenu then
        CreateThread(function()
            while Menu.open and Menu.session == session do
                DisableControlAction(0, 1, true)   -- LookLeftRight
                DisableControlAction(0, 2, true)   -- LookUpDown
                DisableControlAction(0, 24, true)  -- Attack
                DisableControlAction(0, 257, true) -- Attack 2
                DisableControlAction(0, 177, true) -- Back
                DisableControlAction(0, 200, true) -- Pause (ESC)

                if IsDisabledControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200) then
                    CloseMenu()
                    break
                end
                Wait(0)
            end
        end)
    end
end

local function ToggleMenu()
    if Menu.open then CloseMenu() else OpenMenu() end
end

-- Abertura por comando (sem tecla), para uso em radial menu / outros scripts:
--   comando:  /controlesveiculo (nome em Config.MenuCommand)
--   evento:   TriggerEvent('lc-vehicle-extras:client:toggleMenu')
--   export:   exports['lc-vehicle-extras']:toggleMenu()
RegisterCommand(Config.MenuCommand or 'controlesveiculo', ToggleMenu, false)
AddEventHandler('lc-vehicle-extras:client:toggleMenu', ToggleMenu) -- evento local (TriggerEvent no client)
exports('toggleMenu', ToggleMenu)

-- =====================================================
-- EVENTOS DO CACHE (entrar/sair/trocar de banco)
-- Obs.: no callback, cache.<chave> ainda tem o valor ANTIGO; usar o argumento.
-- =====================================================
lib.onCache('vehicle', function(veh)
    if veh then ApplyNoShuffle() end

    if Menu.open and veh ~= Menu.vehicle then
        CloseMenu()
    end

    if Limiter.vehicle and veh ~= Limiter.vehicle then
        StopLimiter(false)
    end
end)

lib.onCache('seat', function(seat)
    if seat then ApplyNoShuffle() end

    -- Limitador só vale no banco do motorista
    if Limiter.vehicle and seat ~= -1 then
        StopLimiter(false)
    end

    -- Atualiza permissões (isDriver) e assento ativo no próximo frame, já com o cache novo
    if Menu.open then
        SetTimeout(0, SyncMenu)
    end
end)

-- Limpeza ao parar o resource (não deixa carro limitado nem foco preso)
AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if Limiter.vehicle and DoesEntityExist(Limiter.vehicle) then
        SetEntityMaxSpeed(Limiter.vehicle, 999.0)
    end
    if Menu.open then
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end)

-- =====================================================
-- CALLBACKS NUI
-- =====================================================
RegisterNUICallback('toggleWindow', function(data, cb)
    local veh = GetCurrentVehicle(true)
    local index = veh and WindowIndex[data.window]
    if not index then cb(false) return end

    local isDown = GetWindowsDown(veh)[data.window] == true
    if isDown then
        RollUpWindow(veh, index)
    else
        RollDownWindow(veh, index)
    end
    SetWindowDown(veh, data.window, not isDown)
    SyncMenu()
    cb(true)
end)

RegisterNUICallback('toggleDoor', function(data, cb)
    local veh = GetCurrentVehicle(true)
    local index = veh and DoorIndex[data.door]
    if not index then cb(false) return end

    local isOpen = GetVehicleDoorAngleRatio(veh, index) > 0.1
    if isOpen then
        SetVehicleDoorShut(veh, index, false)
    else
        SetVehicleDoorOpen(veh, index, false, false)
    end
    -- Feedback otimista: a porta anima e o sync periódico confirma o estado real
    SendNUIMessage({ action = 'updateDoorsState', states = { [data.door] = not isOpen } })
    cb(true)
end)

RegisterNUICallback('changeSeat', function(data, cb)
    local veh = GetCurrentVehicle(false)
    local seat = veh and SeatIndex[data.seat]
    if seat == nil or not veh then cb(false) return end

    if not IsVehicleSeatFree(veh, seat) then
        if cache.seat ~= seat then Notify(L('seat_occupied'), 'error') end
        cb(false)
        return
    end

    TaskWarpPedIntoVehicle(cache.ped, veh, seat)
    ApplyNoShuffle()
    -- O resto (assento ativo, isDriver, limitador) é atualizado pelo lib.onCache('seat')
    cb(true)
end)

RegisterNUICallback('toggleLights', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end

    -- 3 = ligar / 4 = desligar, sem travar: o jogador ainda pode alternar com H
    local _, lightsOn = GetVehicleLightsState(veh)
    local isOn = (lightsOn == 1 or lightsOn == true)
    SetVehicleLights(veh, isOn and 4 or 3)
    Wait(50) -- o estado das luzes só atualiza no frame seguinte
    SyncMenu()
    cb(true)
end)

RegisterNUICallback('toggleEngine', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ToggleEngine(veh)
    SyncMenu()
    cb(true)
end)

RegisterNUICallback('toggleLimiter', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ToggleLimiter(veh)
    cb(true)
end)

RegisterNUICallback('toggleIndicator', function(data, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ToggleIndicator(veh, data.dir)
    SyncMenu()
    cb(true)
end)

RegisterNUICallback('toggleHazard', function(_, cb)
    local veh = GetCurrentVehicle(true)
    if not veh then cb(false) return end
    ToggleHazard(veh)
    SyncMenu()
    cb(true)
end)

RegisterNUICallback('close', function(_, cb)
    CloseMenu()
    cb(true)
end)
