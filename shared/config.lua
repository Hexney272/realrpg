-- RealRPG beállítások. Módosítás után a szerver ablakában: restart realrpg
Config = {
    kezdoPenz = 500,            -- készpénz az új játékosnak
    kezdoBank = 2500,
    kezdoTargyak = { { 'idcard', 1 }, { 'phone', 1 }, { 'water', 2 }, { 'sandwich', 2 } },

    -- Új játékos ide érkezik. x, y, z méterben, h: irány fokban
    -- Ocean Beach, a városháza előtt. z nélkül az utcaszintet a játék keresi meg.
    kezdohely = { x = 1685.0, y = 604.0, h = 90.0 },

    taska = { hely = 30, suly = 30000 },    -- helyek száma, legnagyobb súly (gramm)
    foldi = { tav = 2.5, perc = 20 },       -- a ledobott tárgy ennyi ideig marad a földön

    -- Ennyi másodpercenként fogy egy százalék
    ehseg = 100,
    szomj = 70,

    segely = { perc = 30, osszeg = 100 },   -- munkanélküli segély a bankszámlára, játékban töltött idő után

    halal = { mp = 20, ar = 200 },          -- ennyi mp-ig eszméletlen, ennyibe kerül a klinika

    chat = { kozel = 20.0, kialt = 45.0, suttog = 5.0 },  -- méter

    -- Az inventory gyorssávja: 1-5. A játék saját fegyverkereke ki van kapcsolva.
    -- noclip, admin menü, teleport a térképes jelölésre (csak adminnak). Az F2, F3, F5-F11 a játéké vagy a VI:MP-é.
    adminBillentyu = { menu = 'F1', noclip = 'PAGEUP', jeloles = 'PAGEDOWN' },

    billentyu = { taska = 'TAB', hasznal = 'E', ov = 'B', zar = 'L', motor = 'M', igen = 'Y', nem = 'X', szolgalat = 'F4', kezfel = 'U' },

    benzin = {
        liter = 3,              -- dollár
        fogyasztas = 0.55,      -- egység kilométerenként (100 a teli tank)
        alapjarat = 0.6,        -- egység tízpercenként
    },

    jarmu = { eladas = 0.55, vontatas = 200, legtobb = 6, javitokeszlet = 0.6 },   -- eladáskor az ár ekkora része jár vissza

    -- Helyek: a shared/leonida.lua valódi Leonida-pontjai. Itt csak az van, melyik fajta mit tud és hogyan látszik.
    -- mind = igaz: az egész térképen látszik, különben csak a közelében (hogy ne legyen tele a térkép).
    -- jel: a játék saját térképjelének stílusa, és ha annak nincs saját ikonja, akkor az ikon neve
    helyFajtak = {
        munka   = { fajta = 'munka',  cim = 'Munkaközvetítő', jel = { 'blip_style_jobs', 'blip_bag' }, mind = true },
        bank    = { fajta = 'bank',   cim = 'Bank',           jel = { 'blip_style_location', 'blip_location_bank' }, mind = true },
        fegyver = { { 'pistol', 900 }, { 'pistol_k17', 1100 }, { 'revolver_38', 750 }, { 'shotgun_moreland', 2400 }, { 'ammo_pistol', 2 }, { 'ammo_revolver', 3 }, { 'ammo_shotgun', 4 }, { 'knife', 120 }, { 'bat', 60 }, { 'flashlight', 45 }, { 'binoculars', 130 } },
        kut     = { fajta = 'kut',    cim = 'Benzinkút',      jel = { 'blip_style_store_gas_station' }, kinalat = 'kut', mind = true },
        klinika = { fajta = 'bolt',   cim = 'Klinika',        jel = { 'blip_style_location', 'blip_mission_ambulance' }, kinalat = 'klinika', mind = true },
        autok   = { fajta = 'autok',  cim = 'Autókereskedés', jel = { 'blip_style_store_vehicle' }, mind = true },
        garazs  = { fajta = 'garazs', cim = 'Garázs',         jel = { 'blip_style_garage' }, mind = true },
        kamion  = { fajta = 'kamion', cim = 'Fuvarközpont',   jel = { 'blip_style_location', 'blip_vehicle_cargo' }, mind = true, sugar = 45.0 },
        fegyver = { fajta = 'bolt',   cim = 'Fegyverbolt',    jel = { 'blip_style_store_gun' }, kinalat = 'fegyver', mind = true },
        ruha    = { fajta = 'stilus', cim = 'Ruhabolt',       jel = { 'blip_style_store_clothes' }, stilus = 'ruha', mind = true },
        fodrasz = { fajta = 'stilus', cim = 'Fodrász',        jel = { 'blip_style_store', 'blip_store_barber' }, stilus = 'fodrasz', mind = true },
        tetko   = { fajta = 'stilus', cim = 'Tetoválószalon', jel = { 'blip_style_store_tattoo' }, stilus = 'tetko', mind = true },
        kisbolt = { fajta = 'bolt',   cim = 'Élelmiszer',     jel = { 'blip_style_store_convenience' }, kinalat = 'kisbolt' },
        etterem = { fajta = 'bolt',   cim = 'Étterem',        jel = { 'blip_style_store_food' }, kinalat = 'etterem' },
        rendorseg = { fajta = 'szolgalat', cim = 'Rendőrség', jel = { 'blip_style_location', 'blip_location_police_station' }, mind = true },
        muhely  = { fajta = 'muhely', cim = 'Autószerelő',    jel = { 'blip_style_store_mod_vehicle' }, mind = true },
        borton  = { fajta = 'borton', cim = 'Börtön',         jel = { 'blip_style_location', 'blip_location_prison' }, mind = true },
        mosoda  = { fajta = 'mosoda', cim = 'Mosoda',         jel = { 'blip_style_store' }, mind = true },
        horgasz = { fajta = 'horgasz', cim = 'Horgászközpont', jel = { 'blip_style_location', 'blip_activity_fishing' }, mind = true, sugar = 30.0 },
        halpiac = { fajta = 'halpiac', cim = 'Halpiac',       jel = { 'blip_style_store', 'blip_activity_fishing' }, mind = true, sugar = 30.0 },
        gazda   = { fajta = 'bolt',   cim = 'Gazdabolt',      jel = { 'blip_style_store' }, kinalat = 'gazda', mind = true },
    },
    kozeliJel = 900.0,         -- ennyi méterről látszanak a térképen a boltok és éttermek
    -- Saját helyek a fentieken felül: { 'azonosító', 'fajta', kelet, észak, 'név', 'környék' }
    sajatHelyek = {},
    -- A térképes pontok az épületek közepén vannak, a magasságuk nem ismert: ezeket távolabbról is lehet használni.
    -- Játékban az ajtóhoz állva /hely <azonosító> (admin): attól fogva pontosan ott van, és elég közel kell állni.
    sugar = 5.0,
    sugarTerkep = 22.0,

    -- Ruhabolt, fodrász, tetováló: egy új darab ára
    stilus = {
        ruha    = { top = 60, jacket = 120, dress = 110, legs = 70, shoes = 80, hat = 35, glasses = 45, mask = 40, neck = 90, watch = 180 },
        fodrasz = { haircolor = 45, browscolor = 15, nails = 25, toenails = 25 },
        tetko   = { tattooneck = 180, tattooleft = 220, tattooright = 220, tattoohandl = 120, tattoohandr = 120, tattoochest = 300, tattooback = 350, tattoolegl = 200, tattoolegr = 200 },
    },

    fegyver = {
        -- Az első belépéskor a játékban nála lévő fegyverekből egy-egy darab a táskájába kerül, hogy ne vesszenek el.
        -- Nyilvános szerver indításakor tedd hamisra, különben mindenki a saját mentésének fegyvereivel érkezik.
        atvesz = false,
        atveszLoszer = 60,
    },

    lefoglalas = { dijak = { 250, 500, 1000, 2500 } },   -- ebből választ a rendőr, ennyiért váltható ki az autó

    -- Tárolók teherbírása grammban
    tarolo = {
        csomag = { nev = 'Csomagtartó', suly = 60000 },
        kesztyu = { nev = 'Kesztyűtartó', suly = 5000 },
        bizonyitek = { nev = 'Bizonyítékraktár', suly = 2000000 },
    },

    -- Nyomok a rendőröknek. perc: ennyi ideig maradnak meg; labor: ennyi mp az elemzés; verEsik: ekkora sérüléstől marad vér
    nyom = { perc = 40, legtobb = 150, kupac = 3.0, labor = 120, verEsik = 8, ujjEsely = 60 },

    boltok = {
        gazda   = { { 'grow_pot', 45 }, { 'grow_water', 35 }, { 'grow_fertiliser', 30 }, { 'paperbag', 2 }, { 'work_station', 320 }, { 'crowbar', 90 }, { 'water', 4 } },
        kisbolt = { { 'water', 4 }, { 'cola', 5 }, { 'sprunk', 5 }, { 'coffee', 6 }, { 'bread', 5 }, { 'sandwich', 14 }, { 'orange', 3 }, { 'donut', 4 }, { 'lighter', 8 }, { 'paperbag', 3 } },
        etterem = { { 'burger', 12 }, { 'fries', 5 }, { 'pizza_ham_slice', 7 }, { 'cola', 6 }, { 'beer', 7 }, { 'coffee', 5 } },
        klinika = { { 'bandage', 25 }, { 'medkit', 120 }, { 'water', 4 } },
        fegyver = { { 'pistol', 900 }, { 'pistol_k17', 1100 }, { 'revolver_38', 750 }, { 'shotgun_moreland', 2400 }, { 'ammo_pistol', 2 }, { 'ammo_revolver', 3 }, { 'ammo_shotgun', 4 }, { 'knife', 120 }, { 'bat', 60 }, { 'flashlight', 45 }, { 'binoculars', 130 } },
        kut     = { { 'jerrycan', 110 }, { 'repairkit', 120 }, { 'water', 5 }, { 'sprunk', 6 }, { 'donut', 5 } },
    },
}

-- Munkák. A címek a shared/cimek.lua valódi helyei; cimek: ilyen messze a közvetítőtől (méter, tól-ig). db: megállók száma. meg: fizetés megállónként + méterenként
Munkak = {
    futar = {
        nev = 'Csomagfutár',
        leiras = 'Hat csomag a környék címeire. Kapsz hozzá egy furgont.',
        auto = { nev = 'Speedo', modell = 'fbe64412fd712ce6' },
        cimek = { 150, 1600 }, db = 6, targy = 'parcel', tettek = 'Csomag átadása', varakozas = 3000,
        meg = 26, meter = 0.024, szint = 0,
    },
    etelfutar = {
        nev = 'Ételfutár',
        leiras = 'Négy rendelés a környéken. Saját autó vagy jó láb kell hozzá.',
        cimek = { 100, 1100 }, db = 4, targy = false, tettek = 'Rendelés átadása', varakozas = 2000,
        meg = 22, meter = 0.024, szint = 0,
    },
    fuvar = {
        nev = 'Fuvarozó',
        leiras = 'Három hosszabb út a megye túlsó felére. Több idő, több pénz.',
        auto = { nev = 'Burrito', modell = '6d2e53bdc0867be1' },
        cimek = { 1800, 4500 }, db = 3, targy = false, tettek = 'Rakomány átadása', varakozas = 5000,
        meg = 46, meter = 0.024, szint = 2,
    },
}
MunkaSzint = { tapasztalat = 10, lepes = 60, plusz = 0.03, plafon = 10 }  -- megállónkénti XP, szintenként ennyivel több XP kell, szintenkénti bértöbblet, eddig a szintig nő a bér

