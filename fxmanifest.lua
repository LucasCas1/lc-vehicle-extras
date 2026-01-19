fx_version 'cerulean'
game 'gta5'

author 'Castro Scripts'
description 'Sistema avançado de Controles de Veículos'
version '0.9.0'

escrow_ignore { 
'config.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

client_scripts {
    'config.lua',
    'client/utils.lua',
    'client/extras.lua'
}


lua54 'yes'