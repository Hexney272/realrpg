-- Fuvarközpont: a truck_logistics rendszer RealRPG-re, a GTA VI kamionjaival és valódi leonidai helyekkel.
Kamion = {
    -- Telephelyek, a térképről. { azonosító, 'kamion', kelet, észak, név, környék }
    telephelyek = {
        { 'kamion_rockridge',     'kamion', -1420,   590, 'Vanaro Shipping Terminal',   'Rockridge' },
        { 'kamion_salton',        'kamion', -1214,  -483, 'SR International Warehouse', 'Salton' },
        { 'kamion_crosstown',     'kamion',  -671,  1372, 'Kirkwood Distribution',      'Crosstown' },
        { 'kamion_southside',     'kamion', -2022, -2055, 'Schlott Construction',       'Southside' },
        { 'kamion_millport',      'kamion',  -788,  6949, 'Millport kikötő',            'Millport' },
        { 'kamion_port_gellhorn', 'kamion', -7517,  5227, 'Finomító',                   'Port Gellhorn' },
    },

    szerzodes = {
        perc = 1,                       -- ennyi percenként jön egy új
        legtobb = 60,                   -- ennyi lehet egyszerre, utána a legrégebbi lejár
        alap = 90,                      -- dollár fuvaronként, erre jön a kilométerdíj (légvonalban)
        kmMin = 34, kmMax = 44,
        sajatSzorzo = 1.5,              -- saját kamionnal ennyivel több jár
        surgos = 12,                    -- ennyi százalék sürgős
        surgosDij = 0.35,               -- időben odaérve ennyivel több; késve ennyivel kevesebb
        legkozelebb = 700,              -- méternél közelebbi célra nem ad fuvart
    },

    -- Milyen messzire vihet fuvart (km, légvonalban), a Távolság képesség szintje szerint
    tavolsag = { [0] = 4, 5.5, 7, 9, 11, 13, 99 },
    -- Képességszintenként ennyi százalék plusz jár, ha a rakomány olyan
    bonusz = 2,
    -- n. szinthez összesen ennyi tapasztalat kell: szint * (szint + 1) / 2 * ez. Szintenként egy képességpont.
    szintXp = 60, legfobbSzint = 30,

    -- Egy százalék javítása
    javitas = { motor = 12, kaszni = 8, valto = 10, kerek = 6 },
    kopasKm = 0.7,                      -- ennyi százalék gumi kilométerenként
    eladas = 0.7,
    legtobbKamion = 8,

    sofor = {
        perc = 30,                      -- ennyi percenként fordulnak, amíg a tulaj a szerveren van
        piacPerc = 20, piac = 10,       -- új jelentkező, és legfeljebb ennyien várnak
        legtobb = 5,
        berMin = 60, berMax = 85, berSzazalek = 5,
        hozMin = 220, hozMax = 300, hozSzazalek = 7,
        kopas = 1,                      -- ennyi százalékot kopik a kamionjuk fordulónként
    },

    -- { felvehető összeg, napi részlet, ebből kamat }
    hitelek = { { 5000, 350, 100 }, { 12000, 800, 200 }, { 30000, 1900, 400 }, { 75000, 4500, 900 } },
    hitelkeret = { { 0, 10000 }, { 10, 30000 }, { 20, 80000 }, { 30, 150000 } },   -- szint, ennyi tartozás lehet

    -- A nyerges vontatók. modell: a GTA VI azonosítója
    kocsik = {
        packer   = { nev = 'MTL Packer',             ar = 42000, modell = 'd9dfb2a33dcc6cd0', ev = 2008 },
        hauler   = { nev = 'Cartright Hauler',       ar = 49000, modell = 'a2d98d0bff75babb', ev = 2004 },
        phantom  = { nev = 'JoBuilt Phantom Custom', ar = 60000, modell = 'efa16c1fc306c197', ev = 1981 },
    },

    -- A pótkocsik. alak: a játék "trailers" alvázára többféle felépítmény kerülhet, ezt keresi hozzá.
    -- hova: milyen helyekre visz ilyet
    potkocsik = {
        doboz    = { nev = 'Dobozos',    modell = 'fe29572e616c25ad', alak = 'doboz',   hova = { 'raktar', 'bolt', 'elelmiszer', 'szerelo' } },
        ponyvas  = { nev = 'Ponyvás',    modell = 'fe29572e616c25ad', alak = 'ponyvas', hova = { 'raktar', 'ipari', 'bolt' } },
        platos   = { nev = 'Platós',     modell = 'fe29572e616c25ad', alak = 'platos',  hova = { 'ipari', 'raktar', 'farm' } },
        tartaly  = { nev = 'Tartályos',  modell = 'fe29572e616c25ad', alak = 'tartaly', hova = { 'benzinkut', 'ipari', 'farm' } },
        kontener = { nev = 'Konténeres', modell = '1d8b67fc5923e749', hova = { 'raktar', 'ipari', 'bolt', 'autokereskedes' } },  -- freighttrailer
        billencs = { nev = 'Billenős',   modell = '8fff5e427eb5b1ce', hova = { 'ipari', 'farm' } },                              -- trailertip
        fustolo  = { nev = 'Grillkocsi', modell = 'fd51227d82adb62f', hova = { 'elelmiszer', 'farm' } },                        -- trailersmoker
    },
    -- Miről ismerni fel a felépítményt: a játék saját alkatrésznevei
    alakok = {
        tartaly = { 'trlr_tnkr' },
        platos  = { 'trlr_flatbed1', 'trlr_flatbed2' },
        ponyvas = { 'trlr_box_curtains1', 'trlr_box_curtains2', 'trlr_box_curt_ext1' },
        doboz   = { 'trlr_box_pnl_ext1', 'trlr_box_pnl_ext2', 'trlr_box_doortype1', 'trlr_box_doortype2', 'trlr_box_doortype3' },
    },

    -- { név, pótkocsi, veszélyes (0 nem, 1 robbanó, 2 gáz, 3 folyadék, 4 szilárd, 5 mérgező, 6 maró), törékeny, értékes }
    rakomanyok = {
        { 'Bútor', 'ponyvas', 0, 0, 0 },
        { 'Hűtőszekrények', 'doboz', 0, 1, 0 },
        { 'Importáru', 'kontener', 0, 0, 1 },
        { 'Műanyag áru', 'ponyvas', 0, 0, 0 },
        { 'Ruhaszállítmány', 'doboz', 0, 0, 0 },
        { 'Tisztítószerek', 'doboz', 6, 0, 0 },
        { 'Ékszerek', 'doboz', 0, 1, 1 },
        { 'Síküveg', 'platos', 0, 1, 0 },
        { 'Lőszer', 'kontener', 1, 0, 1 },
        { 'Tűzijáték', 'doboz', 1, 1, 0 },
        { 'Dinamit', 'kontener', 1, 1, 0 },
        { 'Fehérfoszfor', 'kontener', 4, 1, 0 },
        { 'Oltóanyag', 'doboz', 0, 1, 1 },
        { 'Gázpalackok', 'platos', 2, 0, 0 },
        { 'Cseppfolyós gáz', 'tartaly', 2, 0, 0 },
        { 'Benzin', 'tartaly', 3, 0, 0 },
        { 'Gázolaj', 'tartaly', 3, 0, 0 },
        { 'Kerozin', 'tartaly', 3, 0, 0 },
        { 'Fáradt olaj', 'tartaly', 3, 0, 0 },
        { 'Sósav', 'tartaly', 6, 0, 0 },
        { 'Növényvédő szer', 'tartaly', 5, 0, 0 },
        { 'Tej', 'tartaly', 0, 0, 0 },
        { 'Narancslé', 'tartaly', 0, 0, 0 },
        { 'Ivóvíz', 'tartaly', 0, 0, 0 },
        { 'Kálium-hidroxid', 'doboz', 6, 0, 0 },
        { 'Rönkfa', 'platos', 0, 0, 0 },
        { 'Gyalult fa', 'platos', 0, 0, 0 },
        { 'Acélgerendák', 'platos', 0, 0, 0 },
        { 'Vasúti sín', 'platos', 0, 0, 0 },
        { 'Kábeldobok', 'platos', 0, 0, 0 },
        { 'Betonelemek', 'platos', 0, 0, 0 },
        { 'Munkagép alkatrészei', 'platos', 0, 1, 1 },
        { 'Színpadtechnika', 'ponyvas', 0, 1, 1 },
        { 'Fagyasztott hús', 'doboz', 0, 0, 0 },
        { 'Csempe', 'ponyvas', 0, 1, 0 },
        { 'Palackozott víz', 'ponyvas', 0, 0, 0 },
        { 'Konzervek', 'doboz', 0, 0, 0 },
        { 'Háztartási gépek', 'kontener', 0, 1, 0 },
        { 'Elektronika', 'kontener', 0, 1, 1 },
        { 'Autóalkatrészek', 'kontener', 0, 0, 0 },
        { 'Kávé és kakaó', 'kontener', 0, 0, 0 },
        { 'Festék', 'doboz', 3, 0, 0 },
        { 'Gyógyszer', 'doboz', 0, 0, 1 },
        { 'Műtárgyak', 'doboz', 0, 1, 1 },
        { 'Sóder', 'billencs', 0, 0, 0 },
        { 'Homok', 'billencs', 0, 0, 0 },
        { 'Fűrészpor', 'billencs', 0, 0, 0 },
        { 'Ócskavas', 'billencs', 0, 0, 0 },
        { 'Műtrágya', 'billencs', 5, 0, 0 },
        { 'Zúzott kő', 'billencs', 0, 0, 0 },
        { 'Cukornád', 'billencs', 0, 0, 0 },
        { 'Grillfesztivál felszerelése', 'fustolo', 0, 0, 0 },
        { 'Vendéglátó felszerelés', 'fustolo', 0, 1, 0 },
    },

    vezetek = { 'Aguirre', 'Barnes', 'Castillo', 'Dorsey', 'Espinoza', 'Fuentes', 'Granger', 'Hollis', 'Ibarra', 'Jennings', 'Keller', 'Lowery', 'Mercado', 'Novak', 'Ortega', 'Pruitt', 'Quintero', 'Radley', 'Salazar', 'Tillman', 'Urban', 'Varga', 'Whitlock', 'Zamora' },
    kereszt = { 'Alma', 'Boyd', 'Carmen', 'Dale', 'Elena', 'Frank', 'Gina', 'Hector', 'Irma', 'Jorge', 'Kitty', 'Luis', 'Marta', 'Nolan', 'Olga', 'Pedro', 'Rosa', 'Sam', 'Tina', 'Vince' },
}

function KamionSzint(xp)
    local sz = 0
    while sz < Kamion.legfobbSzint and xp >= (sz + 1) * (sz + 2) / 2 * Kamion.szintXp do sz = sz + 1 end
    return sz
end

-- Ide mennek a fuvarok: valódi üzemek, raktárak, farmok, boltok és kutak. { kelet, észak, név, fajta }
-- Forrás: GTA VI Landmarks Data (CC BY 4.0), gtadb.org
KamionCelok = {
    { -2694, 3880, 'Silo, Ambrosia', 'ipari' },
    { -3016, 3347, 'Sugar Mill, Ambrosia', 'ipari' },
    { -2741, 4272, 'W. Blanco\'s Cuban Foods, Ambrosia', 'ipari' },
    { -2352, 2634, 'Waste Transfer Services, Ambrosia', 'ipari' },
    { -6777, 485, 'Madewell Lumber, Capri', 'ipari' },
    { -671, 1372, 'Kirkwood Distribution, Crosstown', 'ipari' },
    { -3154, -2773, 'Sewage Treatment Plant, Hamlet', 'ipari' },
    { -3893, 8590, 'Carter Mining Co., Lummox County', 'ipari' },
    { -764, 6512, 'Rushwood Logging, Millport', 'ipari' },
    { -1837, -2876, 'Apollo Aggregates, Peregrine Bay', 'ipari' },
    { -7152, 4980, 'Factory, Port Gellhorn', 'ipari' },
    { -7517, 5227, 'Refinery, Port Gellhorn', 'ipari' },
    { -1511, 155, 'DJB Shipyard, Salton', 'ipari' },
    { -2022, -2055, 'Schlott Construction, Southside', 'ipari' },
    { -1937, 5605, 'Containers', 'raktar' },
    { -1014, 2946, 'Paper Boys Paper Company Warehouse, Belville', 'raktar' },
    { -879, 1679, 'Junior\'s Storage & Shipping, La Perle', 'raktar' },
    { -1420, 590, 'Vanaro Shipping Terminal, Rockridge', 'raktar' },
    { -1214, -483, 'SR International Warehouse, Salton', 'raktar' },
    { -3728, 2393, 'Emerald Springs Ranch', 'farm' },
    { -3985, 4024, 'McKittrick Farm, Kelly County', 'farm' },
    { -5831, 5269, 'Red Apple Orchard, Kelly County', 'farm' },
    { -3760, 2952, 'Tucker\'s Farmshop, Kelly County', 'farm' },
    { -347, 2584, 'August Hill Farm, Leonard County', 'farm' },
    { -2439, 6484, 'Land of Plenty Farms, Lummox County', 'farm' },
    { -1465, 6522, 'Ranchers, Millport', 'farm' },
    { 1769, 912, 'Secret Stash Cigar & Smoke Shop', 'elelmiszer' },
    { -284, 159, 'Shoreline Market', 'elelmiszer' },
    { -1216, 82, 'Vape & Smoke Shop', 'elelmiszer' },
    { -400, 1255, 'Uncle Jack\'s Liquor, Bayside', 'elelmiszer' },
    { -6887, 172, 'Vivi\'s Vegan Deli, Capri', 'elelmiszer' },
    { -428, 1636, '247 Supermarket, Crosstown', 'elelmiszer' },
    { -659, 1210, 'Liquor Store, Crosstown', 'elelmiszer' },
    { -370, 1549, 'Perkins Deli, Crosstown', 'elelmiszer' },
    { -320, 2169, 'Creative Market, Decor District', 'elelmiszer' },
    { -3998, 2124, 'Emerald Springs Country Store', 'elelmiszer' },
    { -2594, -3152, 'Al\'s Food Store, Hamlet', 'elelmiszer' },
    { -1993, -5345, '24/7 Supermarket, Key Lento', 'elelmiszer' },
    { -1098, 1203, 'Blessed Food Market, La Perle', 'elelmiszer' },
    { -942, 1545, 'Jeudy\'s Food Depot, La Perle', 'elelmiszer' },
    { -1061, 1421, 'Lokal Market, La Perle', 'elelmiszer' },
    { -1079, 1264, 'Palmis Liquor, La Perle', 'elelmiszer' },
    { -1011, 1356, 'Prince Mini Market, La Perle', 'elelmiszer' },
    { -617, 1916, 'Ruth & Tamar\'s Market-Ewo A, La Perle', 'elelmiszer' },
    { -1007, 1497, 'Vetiver Minimarket, La Perle', 'elelmiszer' },
    { -1208, -42, 'Farmacia, Little Cuba', 'elelmiszer' },
    { -3611, 8027, 'Grady\'s Store, Lummox County', 'elelmiszer' },
    { -3713, 6971, 'Woodlands Store, Lummox County', 'elelmiszer' },
    { -1122, 6446, 'Groceries Lotto Beer, Millport', 'elelmiszer' },
    { 1781, 658, 'Cart Blanche 24 Hour Convenience, Ocean Beach', 'elelmiszer' },
    { 1761, 1217, 'City Picnic Market, Ocean Beach', 'elelmiszer' },
    { 1612, 114, 'Food Mart, Ocean Beach', 'elelmiszer' },
    { 1598, 605, 'Holden Food Store, Ocean Beach', 'elelmiszer' },
    { 1603, 1356, 'McNeil\'s Cafe & Deli, Ocean Beach', 'elelmiszer' },
    { 1737, 529, 'Miasma Vape & Smoke Shop, Ocean Beach', 'elelmiszer' },
    { 1730, 956, 'Ocean Beach Convenience Store', 'elelmiszer' },
    { 1684, 393, 'Ocean Beach Liquor', 'elelmiszer' },
    { 1781, 1392, 'One Stop Liquor, Ocean Beach', 'elelmiszer' },
    { 1690, 473, 'Quick Stop Convenience Store, Ocean Beach', 'elelmiszer' },
    { -1390, 836, 'Diaz Dollar Store-J&M Multi, Rockridge', 'elelmiszer' },
    { -1115, 1081, 'Smoke Records, Rockridge', 'elelmiszer' },
    { -1565, -91, 'Food Mart, Salton', 'elelmiszer' },
    { -1275, -713, 'Vice City Megamart, Salton', 'elelmiszer' },
    { -1685, -2100, 'Mami\'s Grocery Market, Southside', 'elelmiszer' },
    { -6360, -6458, 'Fanny\'s Liquor Barn, Southwind', 'elelmiszer' },
    { -5213, -3125, 'Bassrivers Seafood Market, Watson Bay', 'elelmiszer' },
    { -5154, -3198, 'Mini Mart, Watson Bay', 'elelmiszer' },
    { -4990, -3436, 'Ol\' Smokey\'s Seafood Market, Watson Bay', 'elelmiszer' },
    { -4930, -3430, 'Poppers Convenience Store, Watson Bay', 'elelmiszer' },
    { -2698, 4179, 'Xero Gas Station, Ambrosia', 'benzinkut' },
    { -772, 2841, 'Arrow Gas Station, Belville', 'benzinkut' },
    { -3634, 746, 'Xero Gas Station, Buckskin', 'benzinkut' },
    { -6234, -763, 'Xero Gas Station, Capri', 'benzinkut' },
    { -699, 1143, 'Xero Gas Station, Crosstown', 'benzinkut' },
    { -5756, 6618, 'Benzinkút, Grayson', 'benzinkut' },
    { -2568, -3617, 'LTD Gas Station, Hamlet', 'benzinkut' },
    { -3280, -2994, 'Xero Gas Station, Hamlet', 'benzinkut' },
    { -2152, -5219, 'Arrow Gas Station, Key Lento', 'benzinkut' },
    { -3162, 6973, 'Redshaw\'s Gas & General Store, Lummox County', 'benzinkut' },
    { -1305, 994, 'Xero Gas Station, Rockridge', 'benzinkut' },
    { -6378, -6400, 'Xero Gas Station, Southwind', 'benzinkut' },
    { -304, 4202, 'Arrow Gas Station, Waning Sands', 'benzinkut' },
    { 171, 4021, 'Xero Gas Station, Waning Sands', 'benzinkut' },
    { -4836, -3389, 'Randy\'s Big Gas Mart, Watson Bay', 'benzinkut' },
    { -2244, 288, 'Lowballers Customs, Balsero', 'szerelo' },
    { -870, 972, 'Rideout Customs, Crosstown', 'szerelo' },
    { -384, 2127, 'Immaginazione Customized Italian, Decor District', 'szerelo' },
    { -2976, -6462, 'Chip\'s Body Shop, Key Lento', 'szerelo' },
    { -1054, 1166, 'Simon\'s Tires, La Perle', 'szerelo' },
    { -1021, 1273, 'Ziggy\'s Auto Body Shop, La Perle', 'szerelo' },
    { -1203, 1120, 'Andre\'s Auto Repairs, Rockridge', 'szerelo' },
    { -1257, 627, 'Drift Auto Parts, Rockridge', 'szerelo' },
    { -1134, 737, 'Superior Auto Parts, Rockridge', 'szerelo' },
    { -2064, -2110, 'Motorcycle Customs Shop, Southside', 'szerelo' },
    { -6320, 276, 'Fontana Motorsports, Capri', 'autokereskedes' },
    { -562, 1467, 'Status Auto Imports, Crosstown', 'autokereskedes' },
    { -1632, -1751, 'Marlin Motors, Southside', 'autokereskedes' },
    { -1606, -1874, 'Ubermacht Dealership, Southside', 'autokereskedes' },
    { -1988, -2339, 'Vapid Dealership, Southside', 'autokereskedes' },
    { -136, 2202, 'Kanu Kanu Furniture, Decor District', 'bolt' },
    { -649, -112, 'Sun International Mall, Downtown', 'bolt' },
    { -3106, -6520, 'Strip Mall, Key Lento', 'bolt' },
    { 1789, 1306, 'Beta Audio and Electronics, Ocean Beach', 'bolt' },
    { 1837, 1200, 'Easy Electronics, Ocean Beach', 'bolt' },
    { 1790, 1074, 'Mart Nouveau, Ocean Beach', 'bolt' },
    { -1357, 784, 'Cipher Mall, Rockridge', 'bolt' },
    { -1713, -105, 'Superior Rent-A-Car, Salton', 'bolt' },
    { -1558, -1631, 'Wholesale Furniture Outlet, Southside', 'bolt' },
    { -6426, -6308, 'Strip Mall, Southwind', 'bolt' },
    { -6455, -6397, 'The Chow Mart, Southwind', 'bolt' },
    { -334, 4052, 'Evergreen Mall, Waning Sands', 'bolt' },
    { -462, 4790, 'Galaxy Mall, Waning Sands', 'bolt' },
    { -5070, -3344, 'Hardware Store, Watson Bay', 'bolt' },
}
