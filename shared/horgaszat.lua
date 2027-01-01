-- Horgászat: halak, felszerelés, esélyek, kincsesládák. Minden szám itt állítható.
Horgasz = {}
-- kg: átlagsúly, ar: eladási ár, r: 1 gyakori, 2 szokatlan, 3 ritka, 4 legendás, 5 mitikus. vedett: a halpiac nem veszi át, csak a feketepiac
Horgasz.halak = {
    skeleton = { nev = 'Halcsontváz', kg = 1, ar = 1, r = 1, viz = { 'tenger', 'folyo', 'to', 'mocsar' } },
    roach = { nev = 'Bodorka', kg = 0.5, ar = 12, r = 1, viz = { 'to', 'folyo', 'tenger', 'mocsar' } },
    chub = { nev = 'Domolykó', kg = 1.5, ar = 12, r = 1, viz = { 'to', 'folyo' } },
    yellow_perch = { nev = 'Sárga sügér', kg = 0.4, ar = 13, r = 1, viz = { 'folyo', 'to' } },
    common_bleak = { nev = 'Küsz', kg = 0.1, ar = 13, r = 1, viz = { 'tenger', 'to', 'folyo' } },
    prussian_carp = { nev = 'Ezüstkárász', kg = 0.9, ar = 14, r = 1, viz = { 'to', 'folyo' } },
    bluegill = { nev = 'Kékkopoltyús naphal', kg = 1.2, ar = 14, r = 1, viz = { 'to', 'folyo' } },
    grayling = { nev = 'Pénzes pér', kg = 0.8, ar = 15, r = 1, viz = { 'to' } },
    garfish = { nev = 'Csőrös csuka', kg = 0.5, ar = 15, r = 1, viz = { 'tenger' } },
    indian_threadfish = { nev = 'Indiai fonalasmakréla', kg = 2.5, ar = 16, r = 1, viz = { 'tenger' } },
    pumpkinseed = { nev = 'Naphal', kg = 0.4, ar = 16, r = 1, viz = { 'to', 'mocsar' } },
    brown_trout = { nev = 'Sebes pisztráng', kg = 2.3, ar = 18, r = 1, viz = { 'to', 'folyo' } },
    european_perch = { nev = 'Sügér', kg = 5, ar = 18, r = 1, viz = { 'to', 'folyo', 'mocsar' } },
    grass_pickerel = { nev = 'Füves csuka', kg = 0.9, ar = 19, r = 1, viz = { 'mocsar' } },
    mirror_carp = { nev = 'Tükörponty', kg = 7, ar = 19, r = 1, viz = { 'to', 'folyo' } },
    sea_trout = { nev = 'Tengeri pisztráng', kg = 2, ar = 20, r = 1, viz = { 'folyo', 'tenger' } },
    ide = { nev = 'Jászkeszeg', kg = 1, ar = 20, r = 1, viz = { 'folyo', 'to' } },
    crucian_carp = { nev = 'Széles kárász', kg = 1.4, ar = 21, r = 1, viz = { 'to', 'folyo' } },
    zander = { nev = 'Süllő', kg = 2, ar = 21, r = 1, viz = { 'tenger', 'folyo', 'to' } },
    common_bream = { nev = 'Dévérkeszeg', kg = 4, ar = 22, r = 1, viz = { 'folyo' } },
    european_flounder = { nev = 'Lepényhal', kg = 1.7, ar = 22, r = 1, viz = { 'tenger' } },
    european_bass = { nev = 'Farkassügér', kg = 2.5, ar = 23, r = 1, viz = { 'tenger' } },
    tench = { nev = 'Compó', kg = 2.5, ar = 23, r = 1, viz = { 'mocsar', 'folyo', 'to' } },
    barbel = { nev = 'Márna', kg = 6, ar = 24, r = 1, viz = { 'folyo', 'to' } },
    common_carp = { nev = 'Ponty', kg = 7, ar = 24, r = 2, viz = { 'tenger', 'to', 'folyo' } },
    chum_salmon = { nev = 'Ketalazac', kg = 6, ar = 25, r = 2, viz = { 'tenger', 'to', 'folyo' } },
    grey_snapper = { nev = 'Szürke csattogóhal', kg = 4, ar = 26, r = 2, viz = { 'tenger' } },
    redfin_pickerel = { nev = 'Vörösúszójú csuka', kg = 0.4, ar = 27, r = 2, viz = { 'to', 'mocsar' } },
    coho_salmon = { nev = 'Ezüstlazac', kg = 5, ar = 27, r = 2, viz = { 'tenger', 'to', 'folyo' } },
    pink_salmon = { nev = 'Gorbusa lazac', kg = 2, ar = 28, r = 2, viz = { 'folyo', 'tenger' } },
    rainbow_trout = { nev = 'Szivárványos pisztráng', kg = 1, ar = 29, r = 2, viz = { 'tenger', 'to', 'folyo' } },
    atlantic_salmon = { nev = 'Atlanti lazac', kg = 5, ar = 30, r = 2, viz = { 'tenger', 'to' } },
    northern_pike = { nev = 'Csuka', kg = 5, ar = 31, r = 2, viz = { 'to', 'folyo' } },
    brook_trout = { nev = 'Pataki szajbling', kg = 7, ar = 32, r = 2, viz = { 'to', 'folyo' } },
    yellowtail_barracuda = { nev = 'Sárgafarkú barrakuda', kg = 1.1, ar = 32, r = 2, viz = { 'tenger' } },
    amur_pike = { nev = 'Amuri csuka', kg = 7.5, ar = 33, r = 2, viz = { 'folyo', 'to', 'mocsar' } },
    redeye_piranha = { nev = 'Vörösszemű pirája', kg = 1.2, ar = 34, r = 2, viz = { 'mocsar' } },
    grass_carp = { nev = 'Amur', kg = 12, ar = 35, r = 2, viz = { 'to', 'folyo' } },
    silver_carp = { nev = 'Fehér busa', kg = 10, ar = 36, r = 2, viz = { 'folyo' } },
    black_grayling = { nev = 'Fekete pér', kg = 1.2, ar = 37, r = 2, viz = { 'folyo', 'to' } },
    smallmouth_bass = { nev = 'Kisszájú sügér', kg = 1.5, ar = 37, r = 2, viz = { 'mocsar' } },
    giant_trevally = { nev = 'Óriás tüskésmakréla', kg = 20, ar = 38, r = 2, viz = { 'tenger' } },
    great_barracuda = { nev = 'Nagy barrakuda', kg = 9, ar = 39, r = 2, viz = { 'tenger' } },
    malabar_grouper = { nev = 'Malabár fűrészsügér', kg = 15, ar = 40, r = 2, viz = { 'tenger' } },
    bull_trout = { nev = 'Bikapisztráng', kg = 2, ar = 36, r = 3, viz = { 'folyo' } },
    red_lionfish = { nev = 'Vörös tűzhal', kg = 1, ar = 38, r = 3, viz = { 'tenger' } },
    largemouth_bass = { nev = 'Pisztrángsügér', kg = 1, ar = 40, r = 3, viz = { 'mocsar' } },
    atlantic_cod = { nev = 'Atlanti tőkehal', kg = 30, ar = 42, r = 3, viz = { 'tenger' } },
    european_eel = { nev = 'Európai angolna', kg = 3, ar = 44, r = 3, viz = { 'to', 'folyo' } },
    giant_squid = { nev = 'Óriáskalmár', kg = 20, ar = 46, r = 3, viz = { 'tenger' } },
    mahi_mahi = { nev = 'Aranymakréla', kg = 10, ar = 48, r = 3, viz = { 'tenger' } },
    wels_catfish = { nev = 'Harcsa', kg = 40, ar = 50, r = 3, viz = { 'folyo', 'to', 'mocsar' } },
    yellowfin_tuna = { nev = 'Sárgaúszójú tonhal', kg = 90, ar = 52, r = 3, viz = { 'tenger' } },
    sockeye_salmon = { nev = 'Nerka lazac', kg = 3, ar = 54, r = 3, viz = { 'folyo', 'to' } },
    blacktip_reef_shark = { nev = 'Feketeúszójú szirticápa', kg = 15, ar = 56, r = 3, viz = { 'tenger' } },
    paddlefish = { nev = 'Lapátorrú tok', kg = 10, ar = 70, r = 3, viz = { 'folyo', 'to' }, vedett = true },
    eel = { nev = 'Óriás angolna', kg = 10, ar = 80, r = 3, viz = { 'mocsar', 'folyo' }, vedett = true },
    sawfish = { nev = 'Fűrészeshal', kg = 10, ar = 130, r = 3, viz = { 'folyo', 'to' }, vedett = true },
    leopardshark = { nev = 'Leopárdcápa', kg = 25, ar = 160, r = 3, viz = { 'tenger' }, vedett = true },
    seaturtle = { nev = 'Tengeri teknős', kg = 25, ar = 220, r = 3, viz = { 'tenger' }, vedett = true },
    hammerheadshark = { nev = 'Pörölycápa', kg = 25, ar = 300, r = 3, viz = { 'tenger' }, vedett = true },
    pufferfish = { nev = 'Gömbhal', kg = 1.5, ar = 75, r = 4, viz = { 'tenger' } },
    huchen = { nev = 'Dunai galóca', kg = 15, ar = 86, r = 4, viz = { 'folyo' } },
    lake_sturgeon = { nev = 'Tavi tok', kg = 16, ar = 96, r = 4, viz = { 'to' } },
    alligator_gar = { nev = 'Kajmánhal', kg = 55, ar = 107, r = 4, viz = { 'mocsar' } },
    giant_grouper = { nev = 'Óriás fűrészsügér', kg = 260, ar = 118, r = 4, viz = { 'tenger' } },
    white_sturgeon = { nev = 'Fehér tok', kg = 80, ar = 128, r = 4, viz = { 'folyo' } },
    blue_marlin = { nev = 'Kék marlin', kg = 200, ar = 139, r = 4, viz = { 'tenger' } },
    bluefin_tuna = { nev = 'Kékúszójú tonhal', kg = 270, ar = 149, r = 4, viz = { 'tenger' } },
    golden_trout = { nev = 'Aranypisztráng', kg = 0.4, ar = 160, r = 4, viz = { 'folyo', 'to' } },
    blueshark = { nev = 'Kékcápa', kg = 40, ar = 390, r = 4, viz = { 'tenger' }, vedett = true },
    european_sea_sturgeon = { nev = 'Közönséges tok', kg = 200, ar = 260, r = 5, viz = { 'tenger' } },
    beluga_sturgeon = { nev = 'Viza', kg = 264, ar = 332, r = 5, viz = { 'folyo' } },
    electric_eel = { nev = 'Elektromos angolna', kg = 15, ar = 404, r = 5, viz = { 'mocsar' } },
    giant_freshwater_stingray = { nev = 'Óriás folyami rája', kg = 350, ar = 476, r = 5, viz = { 'to' } },
    tiger_shark = { nev = 'Tigriscápa', kg = 550, ar = 548, r = 5, viz = { 'tenger' } },
    pink_river_dolphin = { nev = 'Folyami delfin', kg = 155, ar = 490, r = 5, viz = { 'folyo' }, vedett = true },
    south_sea_pearl_oyster = { nev = 'Gyöngykagyló', kg = 0.1, ar = 620, r = 5, viz = { 'tenger' } },
    greatwhiteshark = { nev = 'Nagy fehér cápa', kg = 100, ar = 860, r = 5, viz = { 'tenger' }, vedett = true },
}

-- { azonosító, név, ár, hatás, ettől a szinttől }. Az első mindenhol a bothoz jár, ingyen.
-- bot: ritkább halak, orsó: gyorsabb behúzás, horog: több idő bevágni, zsinór: lassabban feszül, csali: hamarabb jön a kapás (%)
Horgasz.felszereles = {
    bot = {
        { 'ufe_telerod_370', 'UFE Telerod 370', 0, 0, 0 },
        { 'carptack_feeder_master_250', 'Carptack Feeder Master 250', 800, 1, 3 },
        { 'sakura_tsubarea_tsa_552_xul', 'Sakura Tsubarea TSA 552 XUL', 1300, 1.5, 4 },
        { 'carpex_hybid_carp_270', 'Carpex Hybid Carp 270', 1700, 2, 5 },
        { 'ufe_float_x5_300', 'UFE Float X5 300', 1990, 2.5, 5 },
        { 'predatek_fast_perch_210', 'Predatek Fast Perch 210', 880, 1.5, 6 },
        { 'sakura_ionizer_bass_insb_701_ml', 'Sakura Ionizer Bass INSB 701', 2400, 3, 7 },
        { 'sakura_redbird_rds_602_l', 'Sakura Redbird RDS 602 L', 2700, 3.5, 8 },
        { 'carpex_cobalt_carp_360', 'Carpex Cobalt Carp 360', 1320, 3, 9 },
        { 'sakura_salt_sniper_salss_611_mj1', 'Sakura Salt Sniper SALSS 611', 2900, 4, 10 },
        { 'sakura_speciz_spes_light_602_zander', 'Sakura Speciz Spes Light 602', 3100, 4.5, 12 },
        { 'sakura_redbird_rds_662', 'Sakura Redbird RDS 662', 3500, 5, 14 },
        { 'sakura_salt_sniper_salss_902_h', 'Sakura Salt Sniper SALSS 902', 3800, 5.5, 16 },
        { 'predatek_seahunter_230', 'Predatek Seahunter 230', 4200, 6, 19 },
        { 'sakura_shukan_shuc_661_lj', 'Sakura Shukan Shuc 661 LJ', 4500, 7, 20 },
        { 'ufe_powercatch_270', 'UFE Powercatch 270', 4850, 8, 21 },
        { 'predatek_pilk_200', 'Predatek Pilk 200', 5050, 9, 23 },
        { 'robinson_carbonic_nordic_pilk_300', 'Robinson Carbonic Nordic Pilk', 5840, 10, 24 },
        { 'carptack_bottom_cast_360', 'Carptack Bottom Cast 360', 6100, 11, 26 },
        { 'seax_salfighter_170', 'Seax Salfighter 170', 6990, 12, 29 },
    },
    orso = {
        { 'ufe_canta_1000', 'UFE Canta 1000', 0, 0, 0 },
        { 'ufe_barracuda_2000bt', 'UFE Barracuda 2000BT', 1000, 1, 3 },
        { 'sakura_alpax_4508', 'Sakura Alpax 4508', 1150, 2, 5 },
        { 'sakura_alpax_8508', 'Sakura Alpax 8508', 1750, 4, 6 },
        { 'ufe_belona_4000', 'UFE Belona 4000', 2400, 6, 7 },
        { 'ufe_bigspin_8000b', 'UFE Bigspin 8000B', 2750, 9, 9 },
        { 'ufe_batara_8000g', 'UFE Batara 8000G', 2900, 12, 12 },
        { 'ufe_batara_1000r', 'UFE Batara 1000R', 3300, 15, 14 },
        { 'robinson_big_runner_807qd', 'Robinson Big Runner 807QD', 2600, 13, 15 },
        { 'spooler_catchpro_4000fd', 'Spooler Catchpro 4000FD', 3450, 18, 17 },
        { 'ufe_opensea_8000_x', 'UFE Opensea 8000-X', 4200, 22, 19 },
        { 'spooler_catchpro_8000fd', 'Spooler Catchpro 8000FD', 5950, 26, 22 },
        { 'spooler_catchpro_14000fd', 'Spooler Catchpro 14000FD', 7200, 30, 26 },
    },
    horog = {
        { 'ufa_bait_hook', 'UFA Bait', 0, 0, 0 },
        { 'ufa_sproat_hook', 'UFA Sproat', 250, 3, 2 },
        { 'captack_claw_xl_hook', 'Captack Claw XL', 320, 6, 3 },
        { 'ufa_sproat_g_hook', 'UFA Sproat-G', 380, 10, 5 },
        { 'carptack_carp_ss_hook', 'Carptack Carp S&S', 460, 14, 7 },
        { 'ufa_wide_gap_bl_hook', 'UFA Wide Gap BL', 520, 18, 9 },
        { 'ufa_aberdeen_hook', 'UFA Aberdeen', 600, 22, 10 },
        { 'ufa_octopus_bl_hook', 'UFA Octopus BL', 650, 26, 12 },
        { 'ufa_livebait_hook', 'UFA Livebait', 700, 30, 15 },
        { 'carptack_micro_barb_hook', 'Carptack Micro Barb', 780, 35, 17 },
        { 'carptack_carp_hook', 'Carptack Carp', 960, 40, 20 },
        { 'ufa_fusion_bl_hook', 'UFA Fusion BL', 1050, 45, 22 },
        { 'predatek_octopus_hook', 'Predatek Octopus', 1200, 50, 24 },
        { 'predatek_fusion_hook', 'Predatek Fusion', 1480, 60, 28 },
    },
    zsinor = {
        { 'express_fishing_super_line', 'Express Super Line 0.1mm', 0, 0, 0 },
        { 'syberia_indiana_green', 'Indiana Green 0.14mm', 820, 2, 3 },
        { 'syberia_indiana_white', 'Indiana White 0.18mm', 1150, 4, 5 },
        { 'simmons_mono_original', 'Simmons Original 0.25mm', 1300, 7, 6 },
        { 'simmons_mono_ss', 'Simmons SS 0.28mm', 1450, 10, 8 },
        { 'syberia_indiana_green_2', 'Indiana Green 0.32mm', 1520, 13, 9 },
        { 'syberia_indiana_white_2', 'Indiana White 0.36mm', 1690, 16, 11 },
        { 'snake_power_line_clr', 'Snake Power Line 0.41mm', 1800, 19, 12 },
        { 'simmons_mono_original_2', 'Simmons Original 0.48mm', 2100, 22, 14 },
        { 'simmons_mono_ss_2', 'Simmons SS 0.52mm', 2400, 25, 15 },
        { 'snake_power_line_clr_2', 'Snake Power Line 0.65mm', 2850, 28, 16 },
        { 'solid_hipower_nylon', 'HiPower Nylon 0.8mm', 3100, 31, 18 },
        { 'solid_hipower_nylon_lime', 'HiPower Nylon L 0.85mm', 3700, 34, 20 },
        { 'solid_hipower_nylon_orange', 'HiPower Nylon O 0.9mm', 4100, 38, 21 },
        { 'solid_hipower_nylon_2', 'HiPower Nylon 1.05mm', 4590, 42, 23 },
        { 'solid_hipower_nylon_lime_2', 'HiPower Nylon L 1.15mm', 5010, 46, 25 },
        { 'solid_hipower_nylon_orange_2', 'HiPower Nylon O 1.25mm', 5520, 50, 27 },
    },
    csali = {
        { 'bread', 'Kenyér', 1, 0, 0 },
        { 'earthworm', 'Giliszta', 1, 5, 1 },
        { 'dough', 'Gyurma', 1, 10, 2 },
        { 'grub', 'Pajor', 2, 15, 4 },
        { 'caddis_fly', 'Tegzes', 2, 20, 6 },
        { 'cheese', 'Sajt', 2, 25, 8 },
        { 'fly', 'Légy', 3, 30, 10 },
        { 'dragonfly', 'Szitakötő', 3, 35, 12 },
        { 'grasshoper', 'Szöcske', 4, 40, 14 },
        { 'shrimp', 'Garnéla', 4, 45, 16 },
        { 'leech', 'Pióca', 5, 50, 18 },
        { 'snail', 'Csiga', 5, 55, 20 },
        { 'liver', 'Máj', 6, 60, 25 },
    },
}

Horgasz.be = true
Horgasz.ritkasag = { 'Gyakori', 'Szokatlan', 'Ritka', 'Legendás', 'Mitikus' }
Horgasz.vizek = { tenger = 'Tenger', folyo = 'Folyó', to = 'Tó', mocsar = 'Mocsár' }
Horgasz.xp = { 50, 100, 300, 400, 800 }          -- ritkaságonként. Aki visszaengedi a halat, másfélszer ennyit kap
-- n. szinthez összesen ennyi tapasztalat kell; szintenként egy képességpont
Horgasz.szintXp = { 1000, 2000, 3000, 4000, 5000, 6000, 7000, 8000, 9000, 10000, 11000, 12000, 13000, 14000, 16000, 18000, 20000, 22000, 24000, 26000, 28000, 30000, 35000, 40000, 45000, 50000, 55000, 60000, 65000, 100000 }
-- Az adott vízhez tartozó képesség 0-5. szintjén melyik ritkaság hány százalék
Horgasz.esely = {
    [0] = { 88, 12, 0, 0, 0 },
    { 79, 16.5, 4.5, 0, 0 }, { 70, 21, 8, 1, 0 }, { 58, 27, 12.5, 2.3, 0.2 }, { 52, 30, 14.8, 2.9, 0.3 }, { 47, 31.5, 17.5, 3.5, 0.5 },
}
Horgasz.botHatas = 0.04                          -- a bot minden pontja ennyivel növeli a ritka és annál jobb halak esélyét
Horgasz.vedettEsely = 7                          -- a ritka vagy jobb kapások ennyi százaléka védett faj
Horgasz.kapas = { 10, 55 }                       -- másodperc, ennyi idő múlva harap. A csali rövidíti
Horgasz.bevagas = { 1.1, 1.8 }                   -- másodperc, ennyi idő van bevágni. A horog hosszabbítja
Horgasz.kepessegek = { 'tenger', 'folyo', 'to', 'mocsar', 'orr', 'alku' }
Horgasz.orrHatas, Horgasz.alkuHatas = 0.1, 0.02 -- szintenként: ennyivel több kincsesláda, ennyivel jobb ár a halpiacon
Horgasz.telites, Horgasz.felejt = 0.008, 0.02    -- minden eladott hal ennyivel viszi le a fajta árát, percenként ennyi jön vissza (legfeljebb 40%)

-- Mocsaras vidék: { nyugat, kelet, dél, észak }
Horgasz.mocsar = { { -4650, -2500, -4300, -900 } }

-- { azonosító, fajta, kelet, észak, név, környék }
Horgasz.helyek = {
    { 'horgasz_jojo', 'horgasz', -5773, 6705, 'Jojo\'s Bait Shop', 'Grayson' },
    { 'horgasz_vice_city', 'horgasz', -132, 154, 'Vice City Marina', 'Downtown' },
    { 'horgasz_vice_beach', 'horgasz', 1357, -112, 'Vice Beach Marina', 'Ocean Beach' },
    { 'horgasz_key_lento', 'horgasz', -2006, -5710, 'Island Dreams Boat Charters', 'Key Lento' },
    { 'horgasz_watson_bay', 'horgasz', -5237, -3447, 'Captain\'s Pier', 'Watson Bay' },
    { 'horgasz_millport', 'horgasz', -1174, 7620, 'Overkeel Boatyard & Marina', 'Millport' },
    { 'halpiac_rockridge', 'halpiac', -1923, 730, 'Docks', 'Rockridge' },
    { 'halpiac_watson_bay', 'halpiac', -4569, -3300, 'Royal Bay Marina', 'Watson Bay' },
    { 'halpiac_key_lento', 'halpiac', -2556, -5922, 'Brian\'s Marina', 'Key Lento' },
    { 'halpiac_southwind', 'halpiac', -6381, -6268, 'Shoreman Shipbuilding & Boatyard', 'Southwind' },
    { 'halpiac_lummox', 'halpiac', -2023, 7286, 'Tallaloko Lakeside Resort', 'Lummox County' },
}
Horgasz.csonak = { modell = 'dinghy', nev = 'Dinghy', ar = 120, perc = 60 }

-- Megbízások: a halakat egy valódi étterembe vagy boltba kell elvinni, a halpiaci árnál ennyiszer többért
Horgasz.megbizas = { legtobb = 8, perc = 3, szorzo = 1.7, plusz = 40, tav = 4500,
    -- { cím, { ritkaság, legkevesebb, legtöbb darab }, ... }
    fajtak = {
        { 'Halászlé délre', { 1, 4, 7 }, { 1, 2, 4 } }, { 'Sült hal a hétvégére', { 1, 3, 5 }, { 2, 1, 3 } }, { 'Füstölni való', { 2, 3, 5 } }, { 'Főzőtanfolyam', { 1, 3, 4 }, { 1, 3, 4 }, { 1, 2, 3 } },
        { 'Napi ajánlat', { 2, 2, 4 }, { 1, 2, 4 } }, { 'Sushirendelés', { 3, 1, 3 }, { 2, 1, 2 } }, { 'A séf különlegessége', { 3, 2, 3 }, { 2, 2, 3 } }, { 'Zártkörű vacsora', { 4, 1, 1 }, { 3, 1, 2 } },
        { 'Akváriumba, élve', { 3, 2, 4 } }, { 'Gyűjtő keresi', { 4, 1, 2 } }, { 'Aki mindent megfizet', { 5, 1, 1 } },
    } }

-- Merülés: búvárfelszereléssel egy elsüllyedt ládához
Horgasz.merules = { legtobb = 6, perc = 5, tav = { 130, 420 }, levego = 480.0,
    -- { cím, leírás, { pénz, pénz } vagy { tárgy, darab, darab }, láda esélye % }
    fajtak = {
        { 'Zátonymentés', 'Egy felfordult halászhajó felszerelése hever a fenéken.', { 260, 380 }, 6 },
        { 'Elsüllyedt jacht', 'A tulajdonos a széfjét keresi, a biztosító előtt.', { 320, 480 }, 8 },
        { 'Lezuhant kisgép', 'Papírok nélkül repült, a csomagtere még zárva van.', { 340, 500 }, 10 },
        { 'Gyöngyhalász', 'A régi kagylótelepen maradt egy teli láda.', { 'lelet_gyongy', 2, 4 }, 6 },
        { 'Spanyol gálya', 'Háromszáz éve keresik. Most te vagy a soros.', { 'lelet_korong', 1, 2 }, 16 },
        { 'Kereskedőhajó', 'Iránytűk és térképek egy viharban elveszett hajóról.', { 'lelet_irany', 1, 2 }, 10 },
        { 'Hidegháborús emlék', 'Valaki Kuba felé menet kidobott valamit.', { 'lelet_kemkutyu', 1, 2 }, 8 },
        { 'Becsapódás', 'A halászok szerint az égből esett.', { 'lelet_meteorit', 1, 3 }, 6 },
        { 'Kísértethajó', 'A radaron látszik, a térképen nem.', { 'lelet_amulett', 1, 1 }, 20 },
        { 'Ékszerészek hajója', 'Aranyláncok, órák, és egy név, amit senki sem mond ki.', { 'lelet_ekszer', 1, 2 }, 12 },
    } }

-- Verseny: a szerver órája szerint ezekben az időpontokban, minden nap
Horgasz.verseny = { be = true, orak = { { 12, 0 }, { 18, 0 }, { 21, 30 } }, perc = 15, dij = 100, legkevesebb = 2, sugar = 220,
    alap = 300,                                  -- ennyit tesz hozzá a város a nevezési díjakból összejött kasszához
    nyeremeny = { 0.5, 0.3, 0.2 }, xp = { 2000, 1500, 1000 }, pont = { 10, 12, 15, 20, 30 } }

-- Kincsesláda -------------------------------------------------------------------------------------------------
-- esely: százalék kapásonként. huzas: ennyi tárgy van benne.
-- tartalom: { tárgy, legkevesebb, legtöbb, súly, ritkaság 1-5 }. A súly az esély: ami kétszer akkora, kétszer gyakoribb.
Horgasz.ladak = {
    lada_hajos = { nev = 'Hajósláda', esely = 1.1, huzas = 1, tartalom = {
        { 'rozsdas_femdarab', 3, 8, 140, 1 }, { 'regi_erme', 5, 14, 160, 1 }, { 'ammo_pistol', 15, 40, 130, 1 }, { 'bandage', 2, 5, 90, 1 },
        { 'money', 200, 480, 130, 2 }, { 'black_money', 300, 700, 90, 2 }, { 'lockpick', 1, 2, 60, 2 }, { 'weed2', 4, 8, 55, 2 },
        { 'goldwatch', 1, 2, 42, 3 }, { 'kokain', 2, 4, 30, 3 }, { 'kristaly', 2, 4, 28, 3 }, { 'fegyver_markolat', 1, 1, 24, 3 }, { 'fegyver_tar', 1, 1, 22, 3 },
        { 'gemstone', 1, 2, 14, 4 }, { 'fegyver_cso', 1, 1, 12, 4 }, { 'fegyver_iranyzek', 1, 1, 9, 4 }, { 'money', 1200, 2000, 8, 4 },
        { 'goldbar', 1, 2, 3, 5 }, { 'pistol_1922', 1, 1, 2, 5 } } },
    lada_kincses = { nev = 'Kincsesláda', esely = 0.18, huzas = 3, tartalom = {
        { 'regi_erme', 20, 50, 100, 1 }, { 'money', 400, 1000, 150, 2 }, { 'black_money', 600, 1400, 120, 2 }, { 'goldwatch', 2, 4, 90, 2 },
        { 'kokain', 4, 9, 80, 3 }, { 'kristaly', 4, 9, 75, 3 }, { 'arany_karora', 2, 3, 70, 3 }, { 'fegyver_tar', 1, 2, 55, 3 }, { 'fegyver_markolat', 1, 2, 55, 3 }, { 'lelet_ora', 1, 1, 50, 3 },
        { 'gemstone', 2, 4, 45, 4 }, { 'fegyver_cso', 1, 1, 42, 4 }, { 'fegyver_iranyzek', 1, 1, 36, 4 }, { 'fegyver_hangtompito', 1, 1, 24, 4 }, { 'lelet_kristaly', 1, 1, 26, 4 }, { 'money', 1800, 3200, 24, 4 },
        { 'goldbar', 2, 4, 12, 5 }, { 'money', 6000, 9000, 4, 5 }, { 'pistol_kalinga', 1, 1, 4, 5 } } },
}

-- Tárgyak -----------------------------------------------------------------------------------------------------
local RIT = { nil, 'uncommon', 'rare', 'epic', 'legendary' }
for id, h in pairs(Horgasz.halak) do
    Targyak['hal_' .. id] = { nev = h.nev, suly = math.floor(math.max(150, math.min(3000, h.kg * 1000))), ritka = RIT[h.r], cimke = h.vedett and 'Védett hal' or 'Hal', illegal = h.vedett or nil }
    if h.vedett then Illegal.alvilag.vesz['hal_' .. id] = h.ar end
end
for i, c in ipairs(Horgasz.felszereles.csali) do Targyak['csali_' .. c[1]] = { nev = 'Csali: ' .. c[2]:lower(), suly = 10, ritka = i > 9 and 'rare' or i > 4 and 'uncommon' or nil, cimke = 'Horgászat' } end
for n, t in pairs({
    fishingrod = { nev = 'Horgászbot', suly = 1200, egyben = 1, fegyver = '0xccca787d', ritka = 'uncommon', cimke = 'Horgászat' },
    buvar = { nev = 'Búvárfelszerelés', suly = 7000, egyben = 1, ritka = 'uncommon', cimke = 'Horgászat' },
    lada_hajos = { nev = 'Hajósláda', suly = 3500, egyben = 1, ritka = 'rare', cimke = 'Kincsesláda' },
    lada_kincses = { nev = 'Kincsesláda', suly = 5000, egyben = 1, ritka = 'epic', cimke = 'Kincsesláda' },
    lelet_irany = { nev = 'Antik iránytű', suly = 300, ritka = 'rare', cimke = 'Lelet' }, lelet_korong = { nev = 'Ősi korong', suly = 600, ritka = 'rare', cimke = 'Lelet' },
    lelet_ekszer = { nev = 'Borostyán ékszer', suly = 100, ritka = 'rare', cimke = 'Lelet' }, lelet_meteorit = { nev = 'Meteoritdarab', suly = 900, ritka = 'rare', cimke = 'Lelet' },
    lelet_amulett = { nev = 'Kísérteties amulett', suly = 200, ritka = 'epic', cimke = 'Lelet' }, lelet_gyongy = { nev = 'Marék igazgyöngy', suly = 150, ritka = 'uncommon', cimke = 'Lelet' },
    lelet_kristaly = { nev = 'Mélytengeri kristály', suly = 400, ritka = 'epic', cimke = 'Lelet' }, lelet_kemkutyu = { nev = 'Kémfelszerelés', suly = 500, ritka = 'rare', cimke = 'Lelet' },
    lelet_ora = { nev = 'Kapitány órája', suly = 150, ritka = 'rare', cimke = 'Lelet' },
    fegyver_cso = { nev = 'Fegyvercső', suly = 700, illegal = true, ritka = 'epic', cimke = 'Fegyveralkatrész' }, fegyver_markolat = { nev = 'Markolat', suly = 300, illegal = true, ritka = 'rare', cimke = 'Fegyveralkatrész' },
    fegyver_tar = { nev = 'Nagy tár', suly = 350, illegal = true, ritka = 'rare', cimke = 'Fegyveralkatrész' }, fegyver_iranyzek = { nev = 'Holografikus irányzék', suly = 300, illegal = true, ritka = 'epic', cimke = 'Fegyveralkatrész' },
    fegyver_hangtompito = { nev = 'Hangtompító', suly = 400, illegal = true, ritka = 'epic', cimke = 'Fegyveralkatrész' },
    kokain = { nev = 'Tasak kokain', suly = 12, illegal = true, ritka = 'rare', cimke = 'Illegális' }, kristaly = { nev = 'Tasak kristály', suly = 12, illegal = true, ritka = 'rare', cimke = 'Illegális' },
}) do Targyak[n] = t end
-- Amit a halpiac a halakon kívül átvesz, dollárban
Horgasz.leletek = { regi_erme = 12, rozsdas_femdarab = 5, lelet_gyongy = 110, lelet_irany = 240, lelet_korong = 270, lelet_ekszer = 290, lelet_meteorit = 190, lelet_kemkutyu = 260, lelet_amulett = 520, lelet_kristaly = 600, lelet_ora = 340 }
-- És amit a feketepiac
for n, ar in pairs({ kokain = 75, kristaly = 70, fegyver_cso = 420, fegyver_markolat = 190, fegyver_tar = 210, fegyver_iranyzek = 380, fegyver_hangtompito = 620, goldbar = 900 }) do Illegal.alvilag.vesz[n] = ar end

function HorgaszSzint(xp)
    local sz = 0
    for i, k in ipairs(Horgasz.szintXp) do if (xp or 0) >= k then sz = i end end
    return sz, Horgasz.szintXp[sz] or 0, Horgasz.szintXp[sz + 1]
end
