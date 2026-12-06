Config = {}
Config.Version = '1.0.0' -- Versão da Config (Não altere manualmente a menos que saiba o que está fazendo)

Config.Locale = 'pt-br' -- Idioma: 'pt-br' ou 'en' (arquivos em locales/)

-- Comando que abre/fecha o menu (sem tecla; use no radial menu).
-- Também disponível: TriggerEvent('lc-vehicle-extras:client:toggleMenu') ou exports['lc-vehicle-extras']:toggleMenu()
-- Obs.: não use 'extrasmenu' — jogadores antigos têm a tecla Y salva no FiveM apontando para ele.
Config.MenuCommand = 'controlesveiculo'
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

-- Intervalo (ms) da sincronização do menu enquanto aberto
-- (reflete mudanças feitas fora do menu: tecla H, setas, portas abertas por outros, etc.)
Config.MenuSyncInterval = 500
