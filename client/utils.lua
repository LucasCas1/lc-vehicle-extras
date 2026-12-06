-- =====================================================
-- IDIOMA
-- =====================================================
local lang = (Locales and Locales[Config.Locale]) or (Locales and Locales['pt-br']) or {}

---Retorna o texto traduzido; argumentos extras são aplicados com string.format.
---@param key string
---@return string
function L(key, ...)
    local text = lang[key] or key
    if select('#', ...) > 0 then
        return text:format(...)
    end
    return text
end

---Todas as chaves de UI (prefixo ui_) para enviar à NUI.
function GetUILocale()
    local ui = {}
    for k, v in pairs(lang) do
        if k:sub(1, 3) == 'ui_' then ui[k] = v end
    end
    return ui
end

-- =====================================================
-- NOTIFICAÇÃO (ox_lib)
-- =====================================================
local notifyTypes = { primary = 'inform', inform = 'inform', success = 'success', error = 'error', warning = 'warning' }

function Notify(msg, type)
    lib.notify({ description = msg, type = notifyTypes[type or 'primary'] or 'inform' })
end

-- =====================================================
-- VELOCIDADE
-- =====================================================
function ToMS(speed)
    return Config.SpeedUnit == 'kmh' and speed / 3.6 or speed / 2.237
end

function FromMS(speed)
    return Config.SpeedUnit == 'kmh' and speed * 3.6 or speed * 2.237
end

function SpeedLabel()
    return Config.SpeedUnit == 'kmh' and 'km/h' or 'mph'
end

-- =====================================================
-- BLOQUEIO POR TIPO
-- =====================================================
function IsVehicleAllowed(vehicle)
    local class = GetVehicleClass(vehicle)
    if class == 14 and Config.BlockedVehicles.Boats then return false end
    if class == 15 and Config.BlockedVehicles.Helicopters then return false end
    if class == 16 and Config.BlockedVehicles.Planes then return false end
    return true
end
