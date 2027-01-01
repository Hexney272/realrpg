-- Szolgálatok: rendőrség és mentők. Rangok alulról felfelé, a fizetés tízpercenként jár a bankszámlára, szolgálatban.
Frakciok = {
    rendor = {
        nev = 'Rendőrség', hely = 'rendorseg', hivo = 'Rendőr',
        rangok = { { 'Kadét', 270 }, { 'Járőr', 310 }, { 'Főtörzsőrmester', 350 }, { 'Nyomozó', 400 }, { 'Hadnagy', 450 }, { 'Rendőrfőnök', 520 } },
        fonok = 5,          -- ettől a rangtól vehet fel, léptethet elő és küldhet el embereket, nála alacsonyabb rangban
        felszereles = { { 'handcuffs', 2 }, { 'radio', 1 }, { 'flashlight', 1 }, { 'pistol_es18', 1 }, { 'ammo_pistol', 48 }, { 'bandage', 2 }, { 'empty_evidence_bag', 8 } },
        -- { modell, név, ettől a rangtól }
        autok = { { 'granger', 'Granger járőrautó', 1 }, { 'riot', 'Riot páncélozott', 4 }, { 'polmav', 'Rendőrségi helikopter', 5 } },
    },
    mento = {
        nev = 'Mentőszolgálat', hely = 'klinika', hivo = 'Mentős',
        rangok = { { 'Gyakornok', 270 }, { 'Mentőápoló', 315 }, { 'Mentőtiszt', 365 }, { 'Orvos', 430 }, { 'Főorvos', 510 } },
        fonok = 4,
        felszereles = { { 'medkit', 3 }, { 'bandage', 10 }, { 'radio', 1 }, { 'flashlight', 1 } },
        autok = { { 'ambulance', 'Mentőautó', 1 }, { 'ambulance2', 'Nagy mentőautó', 2 } },
    },
}
Szolgalat = {
    fizetesPerc = 10,
    hivasPerc = 20,             -- ennyi idő után lekerül a listáról egy hívás
    hivasSzunet = 45,           -- másodperc két hívás között
    -- Ha van mentős szolgálatban, az eszméletlen játékos eddig vár rá; ennyi mp után ő is feladhatja és mehet a klinikára
    varas = 300, feladas = 60,
    ujraeleszt = { segely = 120, ar = 120, elet = 45 },   -- a mentős ennyit kap, a beteg ennyit fizet, ennyi százalékon ébred
    korhazba = 170,             -- ha be is viszi
    ellatas = { segely = 50, ar = 40, elet = 60 },
    birsagResz = 0.2,           -- a bírság ekkora részét kapja a rendőr
    fogdaSugar = 70.0,          -- ilyen messze mehet a rab a börtön pontjától
    bortonMunka = 25,           -- ennyi mp-et enged el egy takarítás
}
-- Büntető törvénykönyv. birsag dollárban, perc: börtön játékban töltött percben
Btk = {
    { id = 'gyors',    nev = 'Gyorshajtás',                          birsag = 200,   perc = 0 },
    { id = 'veszely',  nev = 'Veszélyes vezetés',                    birsag = 500,   perc = 0 },
    { id = 'ittas',    nev = 'Ittas vezetés',                        birsag = 900,  perc = 4 },
    { id = 'cserben',  nev = 'Cserbenhagyás',                        birsag = 1200,  perc = 6 },
    { id = 'rend',     nev = 'Garázdaság',                           birsag = 300,   perc = 2 },
    { id = 'ellenall', nev = 'Intézkedés akadályozása, menekülés',   birsag = 900,  perc = 5 },
    { id = 'lopas',    nev = 'Lopás',                                birsag = 700,  perc = 5 },
    { id = 'jarmulop', nev = 'Járműlopás',                           birsag = 1500,  perc = 8 },
    { id = 'rablas',   nev = 'Fegyveres rablás',                     birsag = 3200,  perc = 15 },
    { id = 'fegyver',  nev = 'Engedély nélküli fegyvertartás',       birsag = 1800,  perc = 8 },
    { id = 'drogbir',  nev = 'Kábítószer birtoklása',                birsag = 800,  perc = 5 },
    { id = 'drogter',  nev = 'Kábítószer termesztése',               birsag = 2200,  perc = 12 },
    { id = 'drogker',  nev = 'Kábítószer-kereskedelem',              birsag = 3500,  perc = 18 },
    { id = 'penzmos',  nev = 'Pénzmosás',                            birsag = 3000,  perc = 12 },
    { id = 'testi',    nev = 'Testi sértés',                         birsag = 1200,  perc = 7 },
    { id = 'emberr',   nev = 'Emberrablás',                          birsag = 4500,  perc = 20 },
    { id = 'oles',     nev = 'Emberölés',                            birsag = 7000, perc = 30 },
}
