-- Az alvilág beállításai. Minden rendszernek saját blokkja van; be = false kikapcsolja.
Illegal = {
    -- Boltrablás ------------------------------------------------------------------------------------------------
    rablas = {
        be = true,
        helyek = { kisbolt = true },         -- melyik fajta helyen van pult és eladó, akit ki lehet rabolni
        minRendor = 0,                       -- ennyi rendőr legyen szolgálatban. Ha már többen játszotok, tedd 2-re.
        szunetBolt = 60, szunetVaros = 12, szunetJatekos = 40,    -- perc: ugyanabban a boltban, bárhol a városban, illetve ugyanannak a játékosnak
        ido = 8,                             -- perc: eddig tart legfeljebb
        riasztas = { 20, 55 },               -- mp: az eladó ennyi idő után éri el a riasztót
        riasztasEsely = 90,                  -- százalék, hogy egyáltalán eléri
        nemFegyver = { flashlight = true, binoculars = true, golfclub = true },
        marek = 4, marekPenz = { 60, 130 },  -- a kasszából ennyiszer markol, alkalmanként ennyi fekete pénz
        szef = { probak = 7, szamok = 20, marek = 3, marekPenz = { 260, 560 },
            targyak = { { 'goldwatch', 35 }, { 'usb_black', 20 }, { 'gemstone', 15 }, { 'ekszeres_ladika', 12 }, { 'lockpick', 25 } } },  -- { tárgy, esély % }
    },
    -- Termesztés ------------------------------------------------------------------------------------------------
    termesztes = {
        be = true,
        legtobb = 6,                         -- növény játékosonként
        koz = 1.4,                           -- méter két cserép között
        perc = 70,                           -- ennyi perc alatt érik be, ha végig van vize. Csak futó szerveren nő.
        viz = 45, tap = 80,                  -- ennyi perc alatt fogy el a teli víz, illetve tápanyag
        szomjan = 50,                        -- ennyi percet bír ki víz nélkül
        metszesPerc = 12,                    -- ennyi percenként lehet metszeni
        hozam = { 4, 9 },                    -- ennyi nyers adag egy növényről, a gondozástól függően
        eretten = 240,                       -- ennyi percig marad betakarítható, utána elszárad
        fazisok = { { 0, '0x78dfdc93e45edef1' }, { 0.15, '0x8d447cdc266049c5' }, { 0.5, '0x48e87822aba27a82' }, { 0.97, '0x290fe13d5d3a90a4' } },
        elszaradt = '0x038649e16d674e41',
    },
    asztal = { legtobb = 2, modell = 'prop_am_workbench_wood_01a' },
    -- Mit lehet a munkaasztalnál csinálni. A tárgynév végén a # a minőség (1-3): amiből készül, olyan lesz.
    receptek = {
        tasak = { nev = 'Tasakolás', leiras = 'Szárítás, adagolás mérlegen, lezárás', kell = { { 'weed_bud#', 1 }, { 'paperbag', 1 } }, lesz = { 'weed#', 2 }, legtobb = 10,
            lepesek = { { 'Száradó rügyek leszedése', 4000, 'asztal' }, { 'Adagolás a mérlegen', 4500, 'asztalnal' }, { 'Tasakok lezárása', 3500, 'asztal' } }, darabonkent = 900 },
    },
    -- Feketepiac ------------------------------------------------------------------------------------------------
    alvilag = {
        be = true,
        vevok = 3, csempeszek = 1,           -- ennyi van egyszerre a városban
        forgas = 45,                         -- perc: ennyi ideig marad egy helyen
        kerdezes = 150,                      -- ennyibe kerül a mosodában megtudni, hol találod őket
        csempesz = { { 'weed_seed', 60 }, { 'lockpick', 260 }, { 'crowbar', 180 }, { 'ziptie', 40 }, { 'grow_pot', 70 }, { 'grow_fertiliser', 55 } },
        keszlet = 25,                        -- ennyi van nála összesen egy fajtából, amíg odébb nem áll
        -- Amit a vevők megvesznek, alapár fekete pénzben
        vesz = { weed1 = 18, weed2 = 28, weed3 = 42, goldwatch = 170, gemstone = 280, ekszeres_ladika = 450, usb_black = 130, antik_szobor = 230, arany_karora = 160, gyemant_toredek = 250 },
        ingadozas = { 0.8, 1.3 },            -- az alapár szorzója, vevőnként más
        telites = 0.006, felejt = 0.02,      -- minden eladott darab ennyivel viszi le az árat a városban, percenként ennyi jön vissza
        egyszerre = 10,
        bukas = 7,                           -- százalék eladásonként: valaki szól a rendőröknek
    },
    -- Pénzmosás -------------------------------------------------------------------------------------------------
    mosas = {
        be = true,
        egyszerre = { 200, 8000 },
        reszesedes = { 0.18, 0.32 },         -- a mosoda része, mosodánként más, naponta változik
        percEzerenkent = 1.5,                -- ezer dolláronként ennyi perc
        gyanu = 4000, esely = 15,            -- ekkora összeg fölött ennyi százalék, hogy feltűnik a rendőröknek
    },
}
