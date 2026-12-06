fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'LucasCas'
description 'Sistema avançado de Controles de Veículos'
version '1.0.0'

dependency 'ox_lib'

escrow_ignore {
    'config.lua',
    'locales/*.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

shared_script '@ox_lib/init.lua'

client_scripts {
    'config.lua',
    'locales/*.lua',
    'client/utils.lua',
    'client/extras.lua'
}
