# lc-vehicle-extras

Menu de controles do veículo em NUI: janelas, portas, capô/porta-malas, troca de assento, farol, setas, alerta, motor e limitador de velocidade.

O menu **não tem tecla própria**. Ele foi feito para ser aberto por um **radial menu** (ou por outro script), usando um comando, um evento ou um export.

---

## Requisitos

- [ox_lib](https://github.com/overextended/ox_lib) (obrigatório: cache, notificações)

## Instalação

1. Coloque a pasta `lc-vehicle-extras` em `resources/` (ex.: `resources/[castro]/`).
2. No `server.cfg`, inicie **depois** do `ox_lib`:

   ```cfg
   ensure ox_lib
   # ...
   ensure lc-vehicle-extras
   ```

3. Ajuste o `config.lua` (veja [Configuração](#configuração)).
4. Adicione o item no seu radial menu (veja [Abrindo pelo radial menu](#abrindo-pelo-radial-menu)).

---

## Formas de abrir o menu

As três formas fazem **toggle** (abrem se estiver fechado, fecham se estiver aberto). O menu só abre se o jogador estiver dentro de um veículo permitido; fora do veículo a chamada é ignorada.

| Forma    | Uso                                                       | Quando usar                                  |
|----------|-----------------------------------------------------------|----------------------------------------------|
| Export   | `exports['lc-vehicle-extras']:toggleMenu()`               | **Recomendado.** Radial com `onSelect`/função |
| Evento   | `TriggerEvent('lc-vehicle-extras:client:toggleMenu')`     | Radial que só aceita nome de evento          |
| Comando  | `/controlesveiculo` (nome em `Config.MenuCommand`)        | Teste no chat / F8, ou radial por comando    |

> O evento é **local** (client → mesmo client). Use `TriggerEvent`, não `TriggerServerEvent`/`TriggerClientEvent`.

Para fechar o menu: **ESC** (ou chamar o toggle de novo). Ele também fecha sozinho se o jogador sair do veículo ou morrer.

---

## Abrindo pelo radial menu

### qbx_radialmenu (Qbox)

O submenu **Veículo** do `qbx_radialmenu` é montado em código, não no config. Para o item ficar **dentro de Veículo** (só aparece no carro), edite `qbx_radialmenu/client/main.lua`, na função `setupVehicleMenu`, logo após o item `vehicle-flip`:

```lua
    local vehicleItems = {{
        id = 'vehicle-flip',
        -- ...
    }}

    -- Menu de controles do veículo (lc-vehicle-extras)
    vehicleItems[#vehicleItems + 1] = {
        id = 'vehicle-extras',
        label = 'Controles',
        icon = 'sliders',
        onSelect = function()
            if GetResourceState('lc-vehicle-extras') ~= 'started' then
                return exports.qbx_core:Notify('Controles do veículo indisponíveis', 'error')
            end
            exports['lc-vehicle-extras']:toggleMenu()
        end
    }
```

Depois: `ensure qbx_radialmenu`.

> ⚠️ Essa edição fica no arquivo do `qbx_radialmenu`. Se você atualizar o resource, refaça.

**Alternativa sem editar código** (item na raiz do radial, aparece também a pé): em `qbx_radialmenu/config/client.lua`, dentro de `menuItems`:

```lua
    {
        id = 'vehicle-extras',
        icon = 'sliders',
        label = 'Controles do Veículo',
        event = 'lc-vehicle-extras:client:toggleMenu'
    },
```

> ❌ Não use `command = 'controlesveiculo'` no config do qbx_radialmenu sem `args`: ele monta `tbl.command .. ' ' .. tbl.args` e dá erro quando `args` é `nil`. Prefira `event`.

---

### qb-radialmenu (QBCore)

Em `qb-radialmenu/config.lua`, adicione no menu desejado (ex.: dentro de `Config.MenuItems`, ou nos itens de veículo):

```lua
{
    id = 'vehicle-extras',
    title = 'Controles',
    icon = 'sliders',
    type = 'client',
    event = 'lc-vehicle-extras:client:toggleMenu',
    shouldClose = true
},
```

> `shouldClose = true` é importante: o radial precisa fechar para o menu receber o foco do mouse.

---

### ox_lib radial (qualquer framework)

Se o seu servidor usa o radial do próprio ox_lib (ou você quer o item sem mexer em outro resource), registre em **qualquer script client** seu. O item aparece só quando o jogador está num veículo:

```lua
lib.onCache('vehicle', function(vehicle)
    if vehicle then
        lib.addRadialItem({
            id = 'lc_vehicle_extras',
            icon = 'sliders',
            label = 'Controles',
            onSelect = function()
                exports['lc-vehicle-extras']:toggleMenu()
            end
        })
    else
        lib.removeRadialItem('lc_vehicle_extras')
    end
end)
```

O ox_lib fecha o radial **antes** de chamar o `onSelect`, então o menu abre já com o foco do mouse.

---

### Outros radiais / menus / scripts

Qualquer sistema que consiga executar uma das opções abaixo funciona:

- **Função Lua (client):** `exports['lc-vehicle-extras']:toggleMenu()`
- **Evento client:** `TriggerEvent('lc-vehicle-extras:client:toggleMenu')`
- **Comando:** `ExecuteCommand('controlesveiculo')`

Pontos de atenção para qualquer radial:

1. **Feche o radial antes de abrir o menu.** Se o radial continuar com foco de NUI, o menu abre mas o mouse fica preso no radial.
2. **Mostre o item só dentro do veículo**, se o radial permitir (fora do veículo a chamada não faz nada).
3. O nome do resource no export precisa ser **exatamente** o nome da pasta (`lc-vehicle-extras`).

---

## Configuração

`config.lua`:

| Opção                     | Padrão               | Descrição |
|---------------------------|----------------------|-----------|
| `Config.Locale`           | `'pt-br'`            | Idioma (`'pt-br'` ou `'en'`, arquivos em `locales/`) |
| `Config.MenuCommand`      | `'controlesveiculo'` | Nome do comando que abre/fecha o menu |
| `Config.UITitle` / `UISubtitle` | `'CONTROLES'` / `'VEÍCULO'` | Textos do cabeçalho |
| `Config.PrimaryColor`     | `'#00f2ff'`          | Cor de destaque (`#rgb` ou `#rrggbb`) |
| `Config.TextColor`        | `'#ffffff'`          | Cor do texto principal |
| `Config.MutedColor`       | `'#8b9bb4'`          | Cor do texto secundário |
| `Config.SpeedUnit`        | `'kmh'`              | `'kmh'` ou `'mph'` |
| `Config.MaxSpeed`         | `250`                | Velocidade máxima aceita no `/limitador` |
| `Config.BlockedVehicles`  | barcos/helis/aviões  | Classes onde o menu não abre |
| `Config.AllowDriveInMenu` | `true`               | `true`: dirige com o menu aberto (câmera/ataque bloqueados). `false`: menu segura todo o input |
| `Config.MenuSyncInterval` | `500`                | Intervalo (ms) para refletir mudanças feitas fora do menu |

### Limitador de velocidade

- Botão no menu: liga/desliga. Sem velocidade salva, trava na velocidade atual (mínimo ~7 km/h).
- `/limitador [velocidade]`: salva a velocidade para o veículo **pela placa** (fica salvo no PC do jogador e sobrevive a garagem/relog). Se o limitador já estiver ativo, atualiza na hora.
- O limitador desliga sozinho se o motorista sair do banco.

### Permissões no menu

- **Motorista:** todos os controles.
- **Passageiro:** só troca de assento (os demais cards ficam desabilitados).

---

## Solução de problemas

**O item não aparece no radial**
- Confira se o resource está rodando: `ensure lc-vehicle-extras` (e se está no `server.cfg`).
- Reinicie o radial depois de editar: `ensure qbx_radialmenu` (ou o seu radial).
- No qbx_radialmenu, o submenu Veículo é refeito ao entrar no carro: saia e entre de novo.

**Uma tecla antiga (ex.: Y ou F7) ainda abre o menu**
Versões antigas registravam a tecla Y no comando `extrasmenu`, e o FiveM salva atalhos no PC do jogador (`%APPDATA%\CitizenFX\fivem.cfg`, linha `rbind lc-vehicle-extras KEYBOARD Y "extrasmenu"`). Por isso o comando atual se chama `controlesveiculo` — **não renomeie de volta para `extrasmenu`**, senão o atalho antigo volta a funcionar para quem já jogou. A linha antiga pode ser apagada do `fivem.cfg` (com o FiveM fechado), mas não é necessário.

**O menu abre mas o mouse não funciona**
O radial não fechou antes de abrir o menu. Use `shouldClose = true` (qb-radialmenu) ou garanta que o radial seja fechado no `onSelect`.

**O farol não liga/desliga pelo menu**
O script usa `SetVehicleLights` com os estados 3 (ligar) e 4 (desligar). Se no seu build o farol travar, troque para 2 e 1 em `client/extras.lua` (callback `toggleLights`).
