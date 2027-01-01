fx_version 'cerulean'
game 'common'
lua54 'yes'

name 'realrpg'
author 'Hexney'
description 'RealRPG szerepjáték szerver VI:MP-re'
version '1.10.0'

shared_scripts {
    'shared/config.lua',
    'shared/targyak.lua',
    'shared/autok.lua',
    'shared/jarmunevek.lua',
    'shared/cimek.lua',
    'shared/leonida.lua',
    'shared/leonida2.lua',
    'shared/kamion.lua',
    'shared/frakcio.lua',
    'shared/illegal.lua',
    'shared/mozdulat.lua',
    'shared/muhely.lua',
    'shared/gazdasag.lua',
    'shared/horgaszat.lua',
    'shared/segito.lua',
    'shared/emberek.lua',
    'shared/kinezet_lista.lua',
    'shared/kinezet_kepek.lua',
    'shared/kinezet.lua',
}

server_scripts {
    'server/kapu.lua',
    'server/adat.lua',
    'server/taska.lua',
    'server/fegyver.lua',
    'server/csere.lua',
    'server/kinezet.lua',
    'server/jatekos.lua',
    'server/gazdasag.lua',
    'server/bolt.lua',
    'server/auto.lua',
    'server/munka.lua',
    'server/kamion.lua',
    'server/chat.lua',
    'server/vilag.lua',
    'server/tarolo.lua',
    'server/parkolas.lua',
    'server/muhely.lua',
    'server/nyom.lua',
    'server/frakcio.lua',
    'server/rablas.lua',
    'server/noveny.lua',
    'server/alvilag_pontok.lua',
    'server/alvilag.lua',
    'server/horgaszat.lua',
    'server/admin.lua',
}

client_scripts {
    'client/alap.lua',
    'client/hud.lua',
    'client/inventory.lua',
    'client/fegyver.lua',
    'client/karakter.lua',
    'client/helyek.lua',
    'client/auto.lua',
    'client/allapot.lua',
    'client/munka.lua',
    'client/kamion.lua',
    'client/halal.lua',
    'client/mozdulat.lua',
    'client/frakcio.lua',
    'client/vilag.lua',
    'client/tarolo.lua',
    'client/parkolas.lua',
    'client/muhely.lua',
    'client/horgaszat.lua',
    'client/admin.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/*.css',
    'html/*.js',
    'html/*.svg',
    'html/fonts/*.woff2',
    'html/kepek/*.png',
    'html/sheets/*.webp',
    'html/adr/*.png',
    'html/kamion/*.webp',
    'html/jarmu/*.webp',
    'html/horgasz/*.webp',
}
