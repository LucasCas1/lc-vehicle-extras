Config = {}
Config.Version = '1.0.0' -- Versão da Config (Não altere manualmente a menos que saiba o que está fazendo)

Config.MenuKey = 'Y' -- Tecla para abrir o menu
Config.UITitle = 'CONTROLES'
Config.UISubtitle = 'VEÍCULO'

-- Cores da Interface
Config.PrimaryColor = '#00f2ff'   -- Cor Principal (Destaques/Ícones ativos)
Config.TextColor = '#ffffff'      -- Cor do Texto Principal
Config.MutedColor = '#8b9bb4'     -- Cor do Texto Secundário (Tags/Desativado)

Config.SpeedUnit = 'kmh' -- mph/kmh
Config.MaxSpeed = 250

Config.BlockedVehicles = {
    Boats = true,
    Helicopters = true,
    Planes = true
}

-- Opções de Sistema
-- true: Permite dirigir com menu aberto (Consome ~0.02ms por causa do loop de bloqueio de câmera)
-- false: Trava o carro enquanto o menu está aberto (Consome 0.00ms, performance máxima)
Config.AllowDriveInMenu = true
