-- Fuvarközpont: cég, szerződések, kamionok, sofőrök, hitel. Minden árat, távolságot és jutalmat a szerver számol.
Fuvar = {}

VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_kamion_ceg (
    licenc TEXT PRIMARY KEY, penz INTEGER NOT NULL DEFAULT 0, xp INTEGER NOT NULL DEFAULT 0, pont INTEGER NOT NULL DEFAULT 0,
    fuvar INTEGER NOT NULL DEFAULT 0, km REAL NOT NULL DEFAULT 0, ossz INTEGER NOT NULL DEFAULT 0,
    veszelyes INTEGER NOT NULL DEFAULT 0, tavolsag INTEGER NOT NULL DEFAULT 0, torekeny INTEGER NOT NULL DEFAULT 0,
    ertekes INTEGER NOT NULL DEFAULT 0, surgos INTEGER NOT NULL DEFAULT 0, aktiv INTEGER NOT NULL DEFAULT 0)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_kamion (
    id INTEGER PRIMARY KEY AUTOINCREMENT, tulaj TEXT NOT NULL, tipus TEXT NOT NULL, motor REAL NOT NULL DEFAULT 100,
    kaszni REAL NOT NULL DEFAULT 100, valto REAL NOT NULL DEFAULT 100, kerek REAL NOT NULL DEFAULT 100, tank REAL NOT NULL DEFAULT 100,
    sofor INTEGER NOT NULL DEFAULT 0)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_kamion_sofor (
    id INTEGER PRIMARY KEY AUTOINCREMENT, tulaj TEXT, nev TEXT NOT NULL, veszelyes INTEGER NOT NULL, tavolsag INTEGER NOT NULL,
    torekeny INTEGER NOT NULL, ertekes INTEGER NOT NULL, surgos INTEGER NOT NULL, ber INTEGER NOT NULL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_kamion_hitel (
    id INTEGER PRIMARY KEY AUTOINCREMENT, tulaj TEXT NOT NULL, osszeg INTEGER NOT NULL, hatra INTEGER NOT NULL,
    napi INTEGER NOT NULL, kamat INTEGER NOT NULL, mikor INTEGER NOT NULL)]])

-- Aki korábban dobozost vagy billencset vett, az Packert kap helyette
VimpDbQuery("UPDATE rr_kamion SET tipus = 'packer' WHERE tipus NOT IN ('packer', 'hauler', 'phantom')")

local KEPESSEG = { 'tavolsag', 'veszelyes', 'ertekes', 'torekeny', 'surgos' }
local ALKATRESZ = { 'motor', 'kaszni', 'valto', 'kerek' }
local NAP = 86400
local szerzodesek, kovetkezo = {}, 1
local nezi = {}            -- játékos id -> melyik telephelyen van nyitva a lap

-- Cég ---------------------------------------------------------------------------------------------------------
local function ceg(p)
    local c = Db.sor('SELECT * FROM rr_kamion_ceg WHERE licenc = ?', { p.licenc })
    if not c then
        VimpDbQuery('INSERT INTO rr_kamion_ceg (licenc) VALUES (?)', { p.licenc })
        c = Db.sor('SELECT * FROM rr_kamion_ceg WHERE licenc = ?', { p.licenc })
    end
    return c
end

local function cegAd(licenc, db, forras) if forras then Gazdasag.konyvel(forras, math.floor(db)) end VimpDbQuery('UPDATE rr_kamion_ceg SET penz = penz + ? WHERE licenc = ?', { math.floor(db), licenc }) end
local function cegEl(licenc, db, forras)
    db = math.floor(db)
    local c = Db.sor('SELECT penz FROM rr_kamion_ceg WHERE licenc = ?', { licenc })
    if not c or c.penz < db then return false end
    VimpDbQuery('UPDATE rr_kamion_ceg SET penz = penz - ? WHERE licenc = ?', { db, licenc })
    if forras and db > 0 then Gazdasag.konyvel(forras, -db) end
    return true
end

local function keret(szint)
    local k = 0
    for _, h in ipairs(Kamion.hitelkeret) do if szint >= h[1] then k = h[2] end end
    return k
end

local function soforOssz(s) return s.veszelyes + s.tavolsag + s.torekeny + s.ertekes + s.surgos end

-- Szerződések ---------------------------------------------------------------------------------------------------
local TIPUSOK, CELOK = {}, {}
for id in pairs(Kamion.kocsik) do TIPUSOK[#TIPUSOK + 1] = id end
table.sort(TIPUSOK)
for pot, d in pairs(Kamion.potkocsik) do
    local l, kell = {}, {}
    for _, f in ipairs(d.hova) do kell[f] = true end
    for i, c in ipairs(KamionCelok) do if kell[c[4]] then l[#l + 1] = i end end
    CELOK[pot] = l
end

local function ujSzerzodes(sajat)
    local r = Kamion.rakomanyok[math.random(#Kamion.rakomanyok)]
    local cel = CELOK[r[2]][math.random(#CELOK[r[2]])]
    szerzodesek[#szerzodesek + 1] = {
        id = kovetkezo, sajat = sajat, nev = r[1], pot = r[2], cel = cel, km = math.random(Kamion.szerzodes.kmMin, Kamion.szerzodes.kmMax),
        veszelyes = r[3], torekeny = r[4], ertekes = r[5], surgos = math.random(100) <= Kamion.szerzodes.surgos and 1 or 0,
        kocsi = not sajat and TIPUSOK[math.random(#TIPUSOK)] or nil,
    }
    kovetkezo = kovetkezo + 1
    if #szerzodesek > Kamion.szerzodes.legtobb then table.remove(szerzodesek, 1) end
end

-- Távolság és díj egy telephelyről
local function ajanlat(sz, h)
    local c = KamionCelok[sz.cel]
    local m = tav2(h.x, h.y, c[1], c[2])
    if m < Kamion.szerzodes.legkozelebb then return nil end
    local dij = (Kamion.szerzodes.alap + m / 1000 * sz.km) * (sz.sajat and Kamion.szerzodes.sajatSzorzo or 1)
    return m, math.floor(dij)
end

local function hatarido(m) return math.floor(150 + m * 1.35 / 17) end  -- mp: kerülő úton, kb. 60 km/h átlaggal

-- Mi hiányzik a fuvarhoz: nil, ha elvállalható
local function akadaly(c, sz, m)
    if m / 1000 > Kamion.tavolsag[c.tavolsag] then return 'Ehhez a távolsághoz magasabb Távolság képesség kell.' end
    if c.veszelyes < sz.veszelyes then return ('Ehhez a veszélyes áruhoz %d. szintű képesség kell.'):format(sz.veszelyes) end
    if c.torekeny < sz.torekeny then return 'Törékeny áruhoz képesség kell.' end
    if c.ertekes < sz.ertekes then return 'Értékes áruhoz képesség kell.' end
    if c.surgos < sz.surgos then return 'Sürgős fuvarhoz képesség kell.' end
end

-- A lap ------------------------------------------------------------------------------------------------------------
local function lap(p, h, friss)
    local c = ceg(p)
    local d = { friss = friss, hely = h.id, nev = h.nev, bank = p.bank, ceg = c, szint = KamionSzint(c.xp), fuvarok = {} }
    d.keret, d.hataron = keret(d.szint), Kamion.tavolsag[c.tavolsag]
    local kell = function(n) return n * (n + 1) / 2 * Kamion.szintXp end
    d.xpTol, d.xpIg = kell(d.szint), kell(math.min(d.szint + 1, Kamion.legfobbSzint))
    for _, sz in ipairs(szerzodesek) do
        local m, dij = ajanlat(sz, h)
        if m then
            d.fuvarok[#d.fuvarok + 1] = { id = sz.id, sajat = sz.sajat, nev = sz.nev, pot = sz.pot, cel = KamionCelok[sz.cel][3], m = math.floor(m), dij = dij,
                veszelyes = sz.veszelyes, torekeny = sz.torekeny, ertekes = sz.ertekes, surgos = sz.surgos, kocsi = sz.kocsi, akadaly = akadaly(c, sz, m) }
        end
    end
    d.kamionok = Db.sorok('SELECT * FROM rr_kamion WHERE tulaj = ? ORDER BY id', { p.licenc })
    d.soforok = Db.sorok('SELECT * FROM rr_kamion_sofor WHERE tulaj = ? ORDER BY id', { p.licenc })
    d.piac = Db.sorok('SELECT * FROM rr_kamion_sofor WHERE tulaj IS NULL ORDER BY id DESC', {})
    d.hitelek = Db.sorok('SELECT * FROM rr_kamion_hitel WHERE tulaj = ? ORDER BY id', { p.licenc })
    d.kint = p.kamion and { id = p.kamion.id or 0 } or nil
    d.most = p.fuvar and { nev = p.fuvar.sz.nev, cel = p.fuvar.cel[3] } or nil
    nezi[p.id] = h.id
    TriggerClientEvent('rr:lap', p.id, 'kamion', d)
end

local function frissit(p) local h = nezi[p.id] and HelyId[nezi[p.id]] if h then lap(p, h, true) end end
local function mindenkinel() for id in pairs(nezi) do if Jatekos[id] then frissit(Jatekos[id]) else nezi[id] = nil end end end

-- Telephelyen kért művelet: hely, cég. Hamisat ad, ha nincs ott.
local function Ott(nev, szunet, fn)
    Kapu(nev, szunet, function(p, helyId, ...)
        local h = Ottvan(p, helyId, 'kamion')
        if h then fn(p, h, ...) end
    end)
end

Ott('rr:kamion', 300, function(p, h) lap(p, h) end)
Kapu('rr:kamionZar', 0, function(p) nezi[p.id] = nil end)

-- Kamion ki és be --------------------------------------------------------------------------------------------------
local function rendszam()
    for _ = 1, 20 do
        local r = ('TRK%04d'):format(math.random(0, 9999))
        local van = false
        for _, q in pairs(Jatekos) do van = van or (q.kamion and q.kamion.rendszam == r) end
        if not van then return r end
    end
end

local function kocsiTorol(k)
    if not k then return end
    Auto.nyitott[k.rendszam], Auto.tank[k.rendszam] = nil, nil
    local v = Auto.keres(k.rendszam)
    if v then DeleteEntity(v) end
end

-- sor: a játékos saját kamionja az adatbázisból, vagy nil (bérelt)
local function kiallit(p, h, tipus, sor)
    kocsiTorol(p.kamion)
    local r = rendszam()
    p.kamion = { rendszam = r, tipus = tipus, id = sor and sor.id, motor = sor and sor.motor or 100, kaszni = sor and sor.kaszni or 100 }
    Auto.tank[r], Auto.nyitott[r] = sor and sor.tank or 100, true
    TriggerClientEvent('rr:zar', -1, r, false)
    return { rendszam = r, modell = '0x' .. Kamion.kocsik[tipus].modell:upper(), nev = Kamion.kocsik[tipus].nev, tank = Auto.tank[r], motor = p.kamion.motor, kaszni = p.kamion.kaszni,
        sajat = sor ~= nil, x = h.x, y = h.y, z = h.z }
end

-- Az állapot a játékos gépéről jön, ezért csak romolhat
local function allapot(p, motor, kaszni)
    local k = p.kamion
    motor, kaszni = tonumber(motor), tonumber(kaszni)
    if not k or not motor or not kaszni or motor ~= motor or kaszni ~= kaszni then return end
    local romlas = math.max(0, k.motor - kozt(motor, 0, k.motor))
    k.motor, k.kaszni = kozt(motor, 0, k.motor), kozt(kaszni, 0, k.kaszni)
    if k.id then
        VimpDbQuery('UPDATE rr_kamion SET motor = ?, kaszni = ?, valto = MAX(0, valto - ?), tank = ? WHERE id = ? AND tulaj = ?',
            { k.motor, k.kaszni, romlas * 0.6, Auto.tank[k.rendszam] or 50, k.id, p.licenc })
    end
end
Kapu('rr:kamionAllapot', 8000, function(p, motor, kaszni) allapot(p, motor, kaszni) end)

local function aktiv(p, c)
    return c.aktiv ~= 0 and Db.sor('SELECT * FROM rr_kamion WHERE id = ? AND tulaj = ? AND sofor = 0', { c.aktiv, p.licenc }) or nil
end

local function jarhato(p, k)
    for _, a in ipairs(ALKATRESZ) do
        if k[a] < 15 then Uzen(p, 'A kamion ilyen állapotban nem mehet ki. Előbb javíttasd meg.', 'hiba') return false end
    end
    return true
end

Ott('rr:kamionKi', 1500, function(p, h)
    if p.fuvar then return Uzen(p, 'Már fuvarozol.', 'hiba') end
    local k = aktiv(p, ceg(p))
    if not k then return Uzen(p, 'Előbb válassz ki egy kamiont.', 'hiba') end
    if p.kamion and p.kamion.id == k.id and Auto.keres(p.kamion.rendszam) then return Uzen(p, 'Ez a kamion már kint van.', 'hiba') end
    if not jarhato(p, k) then return end
    TriggerClientEvent('rr:kamionKi', p.id, kiallit(p, h, k.tipus, k))
end)

Ott('rr:kamionLe', 1500, function(p, h, motor, kaszni)
    if not p.kamion then return end
    if p.fuvar then return Uzen(p, 'Előbb vidd el a rakományt, vagy add le a fuvart: /fuvarvege', 'hiba') end
    allapot(p, motor, kaszni)
    local k = p.kamion
    p.kamion = nil
    TriggerClientEvent('rr:kamionBe', p.id)
    SetTimeout(1300, function() kocsiTorol(k) end)
    Uzen(p, k.id and 'A kamion a telephelyen van.' or 'Leadtad a bérelt kamiont.')
end)

-- Fuvar --------------------------------------------------------------------------------------------------------------
Ott('rr:kamionKezd', 1500, function(p, h, id)
    if p.fuvar then return Uzen(p, 'Egyszerre egy fuvarod lehet.', 'hiba') end
    if p.munka then return Uzen(p, 'Előbb add le a másik munkát.', 'hiba') end
    local hol, sz
    for i, s in ipairs(szerzodesek) do if s.id == id then hol, sz = i, s end end
    if not sz then frissit(p) return Uzen(p, 'Ezt a fuvart közben elvitték.', 'hiba') end
    local m, dij = ajanlat(sz, h)
    local c = ceg(p)
    if not m then return end
    local baj = akadaly(c, sz, m)
    if baj then return Uzen(p, baj, 'hiba') end
    local adat
    if sz.sajat then
        local k = aktiv(p, c)
        if not k then return Uzen(p, 'Ehhez saját kamion kell. Válassz ki egyet a Kamionok lapon.', 'hiba') end
        if not jarhato(p, k) then return end
        local v = p.kamion and p.kamion.id == k.id and Auto.keres(p.kamion.rendszam)
        if v and tav2(GetEntityCoords(v).x, GetEntityCoords(v).y, h.x, h.y) < 120 then
            adat = { rendszam = p.kamion.rendszam, kint = true, sajat = true, x = h.x, y = h.y, z = h.z }
        else
            adat = kiallit(p, h, k.tipus, k)
        end
    else
        if p.kamion and p.kamion.id then return Uzen(p, 'Előbb add le a saját kamionodat.', 'hiba') end
        adat = kiallit(p, h, sz.kocsi)
    end
    table.remove(szerzodesek, hol)
    nezi[p.id] = nil
    local cel = KamionCelok[sz.cel]
    p.fuvar = { sz = sz, cel = cel, m = m, dij = dij, mikor = os.time(), ido = sz.surgos == 1 and hatarido(m) or nil }
    adat.fuvar = { nev = sz.nev, cel = cel[3], cx = cel[1], cy = cel[2], pot = '0x' .. Kamion.potkocsik[sz.pot].modell:upper(), alak = Kamion.potkocsik[sz.pot].alak, potnev = Kamion.potkocsik[sz.pot].nev, dij = dij, ido = p.fuvar.ido }
    TriggerClientEvent('rr:kamionKi', p.id, adat)
    mindenkinel()
end)

local function lezar(p)
    p.fuvar = nil
    TriggerClientEvent('rr:fuvarVege', p.id)
end

-- rakomany: a pótkocsi vagy a raktér állapota 0-1, a játékos gépe méri; csak csökkenteni tudja a díjat
Kapu('rr:kamionKesz', 1500, function(p, rakomany, motor, kaszni)
    local f = p.fuvar
    if not f or p.halott or not p.kamion then return end
    local hol = GetEntityCoords(GetPlayerPed(p.id))
    if tav2(hol.x, hol.y, f.cel[1], f.cel[2]) > 85.0 then return Uzen(p, 'Nem a célnál vagy.', 'hiba') end
    local v = Auto.keres(p.kamion.rendszam)
    if not v or #(GetEntityCoords(v) - hol) > 25.0 then return Uzen(p, 'Hol a kamion?', 'hiba') end
    local eltelt = os.time() - f.mikor
    if eltelt < f.m / 50.0 then return Uzen(p, 'Ez túl gyors volt. Várj egy kicsit.', 'hiba') end
    rakomany = tonumber(rakomany) or 0
    rakomany = rakomany == rakomany and kozt(rakomany, 0, 1) or 0
    local c, sz = ceg(p), f.sz
    local plusz = c.tavolsag * (f.m / 1000 > Kamion.tavolsag[0] and 1 or 0)
    for _, k in ipairs({ 'veszelyes', 'torekeny', 'ertekes', 'surgos' }) do if sz[k] > 0 then plusz = plusz + c[k] end end
    local szorzo = 1 + plusz * Kamion.bonusz / 100
    local keses = f.ido and eltelt > f.ido
    if f.ido then szorzo = szorzo * (1 + (keses and -1 or 1) * Kamion.szerzodes.surgosDij) end
    local kap = Gazdasag.ber(f.dij * szorzo * rakomany)
    if kap > 0 then Gazdasag.konyvel('Kamionos fuvar', kap) end
    local xp = math.floor((10 + f.m / 1000 * 8) * (1 + plusz * 0.05) * rakomany)
    allapot(p, motor, kaszni)
    if p.kamion.id then VimpDbQuery('UPDATE rr_kamion SET kerek = MAX(0, kerek - ?) WHERE id = ?', { f.m / 1000 * Kamion.kopasKm, p.kamion.id }) end
    local elott, utan = KamionSzint(c.xp), KamionSzint(c.xp + xp)
    VimpDbQuery('UPDATE rr_kamion_ceg SET penz = penz + ?, ossz = ossz + ?, xp = xp + ?, pont = pont + ?, fuvar = fuvar + 1, km = km + ? WHERE licenc = ?',
        { kap, kap, xp, utan - elott, f.m / 1000, p.licenc })
    lezar(p)
    Uzen(p, ('Leszállítva: %s. A cég kapott %s-t, a rakomány állapota %d%%.'):format(sz.nev, penz(kap), math.floor(rakomany * 100 + 0.5)))
    if keses then Uzen(p, 'Késve értél oda, ezért kevesebbet fizettek.', 'hiba') end
    if utan > elott then Uzen(p, ('Elérted a %d. szintet, kaptál egy képességpontot.'):format(utan)) end
    if not p.kamion.id then Uzen(p, 'A bérelt kamiont bármelyik fuvarközpontban leadhatod.') end
end)

function Fuvar.bukik(p, szoveg)
    if not p.fuvar then return end
    lezar(p)
    Uzen(p, szoveg, 'hiba')
end
Kapu('rr:kamionBukik', 1500, function(p) Fuvar.bukik(p, 'Odalett a rakomány, a fuvart elvesztetted.') end)

RegisterCommand('fuvarvege', function(id)
    local p = Jatekos[id]
    if not p then return end
    if p.fuvar then
        lezar(p)
        return Uzen(p, 'Leadtad a fuvart. A kamiont a telephelyen adhatod le.')
    end
    if p.kamion and not p.kamion.id then
        local k = p.kamion
        p.kamion = nil
        TriggerClientEvent('rr:kamionBe', id)
        SetTimeout(1300, function() kocsiTorol(k) end)
        return Uzen(p, 'A bérelt kamiont elviszik.')
    end
    Uzen(p, 'Nincs fuvarod.')
end, false)

-- A játék nem tudta kirakni a kamiont vagy a pótkocsit: mintha el sem indult volna
Kapu('rr:kamionNemMent', 1000, function(p)
    if not p.kamion or (p.fuvar and os.time() - p.fuvar.mikor > 60) then return end
    local k = p.kamion
    p.kamion, p.fuvar = nil, nil
    TriggerClientEvent('rr:kamionBe', p.id)
    SetTimeout(1300, function() kocsiTorol(k) end)
end)

function Fuvar.kilep(p)
    nezi[p.id] = nil
    if p.kamion and p.kamion.id then VimpDbQuery('UPDATE rr_kamion SET tank = ? WHERE id = ?', { Auto.tank[p.kamion.rendszam] or 50, p.kamion.id }) end
    kocsiTorol(p.kamion)
    p.kamion, p.fuvar = nil, nil
end

-- Kamionok ------------------------------------------------------------------------------------------------------------
local function sajat(p, id)
    id = egesz(id, 1, 1000000000)
    return id and Db.sor('SELECT * FROM rr_kamion WHERE id = ? AND tulaj = ?', { id, p.licenc })
end
local function kintVan(p, k)
    if p.kamion and p.kamion.id == k.id then Uzen(p, 'Előbb add le a kamiont a telephelyen.', 'hiba') return true end
end

Ott('rr:kamionVesz', 1000, function(p, _, tipus)
    local k = type(tipus) == 'string' and Kamion.kocsik[tipus]
    if not k then return end
    ceg(p)
    if Db.sor('SELECT COUNT(*) AS db FROM rr_kamion WHERE tulaj = ?', { p.licenc }).db >= Kamion.legtobbKamion then return Uzen(p, ('Legfeljebb %d kamionod lehet.'):format(Kamion.legtobbKamion), 'hiba') end
    if not cegEl(p.licenc, k.ar, 'Kamionvásárlás') then return Uzen(p, 'Nincs ennyi pénz a cég számláján.', 'hiba') end
    VimpDbQuery('INSERT INTO rr_kamion (tulaj, tipus) VALUES (?, ?)', { p.licenc, tipus })
    -- Az első kamion rögtön a sajátod
    VimpDbQuery('UPDATE rr_kamion_ceg SET aktiv = (SELECT MAX(id) FROM rr_kamion WHERE tulaj = ?) WHERE licenc = ? AND aktiv = 0', { p.licenc, p.licenc })
    Uzen(p, ('Megvetted: %s'):format(k.nev))
    frissit(p)
end)

Ott('rr:kamionElad', 1000, function(p, _, id)
    local k = sajat(p, id)
    if not k or kintVan(p, k) then return end
    VimpDbQuery('DELETE FROM rr_kamion WHERE id = ?', { k.id })
    VimpDbQuery('UPDATE rr_kamion_ceg SET aktiv = 0 WHERE licenc = ? AND aktiv = ?', { p.licenc, k.id })
    local atlag = (k.motor + k.kaszni + k.valto + k.kerek) / 400
    local kap = math.floor(Kamion.kocsik[k.tipus].ar * Kamion.eladas * (0.5 + atlag / 2))
    cegAd(p.licenc, kap, 'Kamioneladás')
    Uzen(p, ('Eladtad: %s, %s a cég számláján.'):format(Kamion.kocsik[k.tipus].nev, penz(kap)))
    frissit(p)
end)

Ott('rr:kamionAktiv', 400, function(p, _, id)
    local k = sajat(p, id)
    if not k or p.fuvar or (p.kamion and p.kamion.id and p.kamion.id ~= k.id and kintVan(p, { id = p.kamion.id })) then return end
    ceg(p)
    VimpDbQuery('UPDATE rr_kamion SET sofor = 0 WHERE id = ?', { k.id })
    VimpDbQuery('UPDATE rr_kamion_ceg SET aktiv = ? WHERE licenc = ?', { k.id, p.licenc })
    frissit(p)
end)

Ott('rr:kamionJavit', 400, function(p, _, id, resz)
    local k = sajat(p, id)
    if not k or type(resz) ~= 'string' or not Kamion.javitas[resz] or kintVan(p, k) then return end
    local ar = math.ceil((100 - k[resz]) * Kamion.javitas[resz])
    if ar < 1 then return Uzen(p, 'Ezt nem kell javítani.') end
    if not cegEl(p.licenc, ar, 'Kamionjavítás') then return Uzen(p, 'Nincs ennyi pénz a cég számláján.', 'hiba') end
    VimpDbQuery(('UPDATE rr_kamion SET %s = 100 WHERE id = ?'):format(resz), { k.id })  -- resz: csak a Kamion.javitas kulcsai
    frissit(p)
end)

-- Képességek --------------------------------------------------------------------------------------------------------------
Ott('rr:kamionKepesseg', 300, function(p, _, mi)
    for _, k in ipairs(KEPESSEG) do
        if k == mi then
            local c = ceg(p)
            if c.pont < 1 then return Uzen(p, 'Nincs képességpontod.', 'hiba') end
            if c[k] >= 6 then return end
            VimpDbQuery(('UPDATE rr_kamion_ceg SET %s = %s + 1, pont = pont - 1 WHERE licenc = ?'):format(k, k), { p.licenc })
            return frissit(p)
        end
    end
end)

-- Sofőrök -------------------------------------------------------------------------------------------------------------------
Ott('rr:soforFelvesz', 600, function(p, _, id)
    id = egesz(id, 1, 1000000000)
    local s = id and Db.sor('SELECT * FROM rr_kamion_sofor WHERE id = ? AND tulaj IS NULL', { id })
    if not s then frissit(p) return Uzen(p, 'Őt közben felvették.', 'hiba') end
    ceg(p)
    if Db.sor('SELECT COUNT(*) AS db FROM rr_kamion_sofor WHERE tulaj = ?', { p.licenc }).db >= Kamion.sofor.legtobb then return Uzen(p, ('Legfeljebb %d sofőröd lehet.'):format(Kamion.sofor.legtobb), 'hiba') end
    if not cegEl(p.licenc, s.ber, 'Sofőrök') then return Uzen(p, 'Az első bérére sincs pénz a cég számláján.', 'hiba') end
    VimpDbQuery('UPDATE rr_kamion_sofor SET tulaj = ? WHERE id = ?', { p.licenc, s.id })
    Uzen(p, ('Felvetted: %s. Adj neki kamiont.'):format(s.nev))
    mindenkinel()
end)

local function sofore(p, id)
    id = egesz(id, 1, 1000000000)
    return id and Db.sor('SELECT * FROM rr_kamion_sofor WHERE id = ? AND tulaj = ?', { id, p.licenc })
end

Ott('rr:soforElkuld', 600, function(p, _, id)
    local s = sofore(p, id)
    if not s then return end
    VimpDbQuery('UPDATE rr_kamion SET sofor = 0 WHERE sofor = ?', { s.id })
    VimpDbQuery('DELETE FROM rr_kamion_sofor WHERE id = ?', { s.id })
    Uzen(p, ('Elküldted: %s'):format(s.nev))
    frissit(p)
end)

Ott('rr:soforKamion', 400, function(p, _, id, kamionId)
    local s = sofore(p, id)
    if not s then return end
    local k = sajat(p, kamionId)
    if k and kintVan(p, k) then return end
    VimpDbQuery('UPDATE rr_kamion SET sofor = 0 WHERE sofor = ?', { s.id })
    if k then
        VimpDbQuery('UPDATE rr_kamion SET sofor = ? WHERE id = ?', { s.id, k.id })
        VimpDbQuery('UPDATE rr_kamion_ceg SET aktiv = 0 WHERE licenc = ? AND aktiv = ?', { p.licenc, k.id })
    end
    frissit(p)
end)

local function ujSofor()
    local s = {}
    for i = 1, 5 do s[i] = math.random(0, 6) end
    -- A nagyon jó ember ritka: aki túl sokat tud, azt újrahúzza
    if s[1] + s[2] + s[3] + s[4] + s[5] > 15 then for i = 1, 5 do s[i] = math.random(0, 6) end end
    local ossz = s[1] + s[2] + s[3] + s[4] + s[5]
    local ber = math.floor(math.random(Kamion.sofor.berMin, Kamion.sofor.berMax) * (1 + ossz * Kamion.sofor.berSzazalek / 100))
    local nev = Kamion.kereszt[math.random(#Kamion.kereszt)] .. ' ' .. Kamion.vezetek[math.random(#Kamion.vezetek)]
    VimpDbQuery('INSERT INTO rr_kamion_sofor (tulaj, nev, veszelyes, tavolsag, torekeny, ertekes, surgos, ber) VALUES (NULL, ?, ?, ?, ?, ?, ?, ?)', { nev, s[1], s[2], s[3], s[4], s[5], ber })
    VimpDbQuery('DELETE FROM rr_kamion_sofor WHERE tulaj IS NULL AND id NOT IN (SELECT id FROM rr_kamion_sofor WHERE tulaj IS NULL ORDER BY id DESC LIMIT ?)', { Kamion.sofor.piac })
end

-- Egy forduló: bér, bevétel, kopás
function Fuvar.fordulo(p)
    local kapott, dolgozott = 0, 0
    for _, s in ipairs(Db.sorok('SELECT * FROM rr_kamion_sofor WHERE tulaj = ?', { p.licenc })) do
        if not cegEl(p.licenc, s.ber, 'Sofőrök') then
            VimpDbQuery('UPDATE rr_kamion SET sofor = 0 WHERE sofor = ?', { s.id })
            VimpDbQuery('DELETE FROM rr_kamion_sofor WHERE id = ?', { s.id })
            Uzen(p, ('Nem volt pénz %s bérére, ezért felmondott.'):format(s.nev), 'hiba')
        else
            kapott = kapott - s.ber
            local k = Db.sor('SELECT * FROM rr_kamion WHERE sofor = ? AND tulaj = ?', { s.id, p.licenc })
            if k and math.min(k.motor, k.kaszni, k.valto, k.kerek) >= 20 then
                local hoz = math.floor(math.random(Kamion.sofor.hozMin, Kamion.sofor.hozMax) * (1 + soforOssz(s) * Kamion.sofor.hozSzazalek / 100))
                cegAd(p.licenc, hoz, 'Sofőrök')
                kapott, dolgozott = kapott + hoz, dolgozott + 1
                VimpDbQuery('UPDATE rr_kamion SET motor = motor - ?, kaszni = kaszni - ?, valto = valto - ?, kerek = kerek - ? WHERE id = ?',
                    { Kamion.sofor.kopas, Kamion.sofor.kopas, Kamion.sofor.kopas, Kamion.sofor.kopas, k.id })
            else
                Uzen(p, ('%s nem tudott dolgozni: %s'):format(s.nev, k and 'a kamionja szervizre szorul.' or 'nincs kamionja.'), 'hiba')
            end
        end
    end
    if dolgozott > 0 then Uzen(p, ('A sofőreid megjöttek. A cég eredménye: %s'):format(penz(kapott))) end
end

-- Bank ---------------------------------------------------------------------------------------------------------------------------
Ott('rr:kamionBank', 500, function(p, _, mit, db)
    db = egesz(db, 1, 100000000)
    if not db then return end
    local c = ceg(p)
    if mit == 'be' then
        if not Penz.el(p, 'bank', db, false) then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
        cegAd(p.licenc, db)
    elseif mit == 'ki' then
        if Db.sor('SELECT 1 AS van FROM rr_kamion_hitel WHERE tulaj = ?', { p.licenc }) then return Uzen(p, 'Amíg hitele van a cégnek, nem vehetsz ki pénzt.', 'hiba') end
        if c.penz < db or not cegEl(p.licenc, db) then return Uzen(p, 'Nincs ennyi pénz a cég számláján.', 'hiba') end
        Penz.ad(p, 'bank', db, false)
    else
        return
    end
    Ment(p)
    frissit(p)
end)

Ott('rr:kamionHitel', 800, function(p, _, i)
    local h = Kamion.hitelek[egesz(i, 1, #Kamion.hitelek) or 0]
    if not h then return end
    local c = ceg(p)
    local van = Db.sor('SELECT COALESCE(SUM(osszeg), 0) AS db FROM rr_kamion_hitel WHERE tulaj = ?', { p.licenc }).db
    if van + h[1] > keret(KamionSzint(c.xp)) then return Uzen(p, 'Ezen a szinten nem kaphatsz ekkora hitelt.', 'hiba') end
    VimpDbQuery('INSERT INTO rr_kamion_hitel (tulaj, osszeg, hatra, napi, kamat, mikor) VALUES (?, ?, ?, ?, ?, ?)', { p.licenc, h[1], h[1], h[2], h[3], os.time() })
    cegAd(p.licenc, h[1], 'Céges hitel')
    frissit(p)
end)

Ott('rr:kamionTorleszt', 500, function(p, _, id)
    id = egesz(id, 1, 1000000000)
    local h = id and Db.sor('SELECT * FROM rr_kamion_hitel WHERE id = ? AND tulaj = ?', { id, p.licenc })
    if not h then return end
    if not cegEl(p.licenc, h.hatra, 'Céges hitel') then return Uzen(p, 'Nincs ennyi pénz a cég számláján.', 'hiba') end
    VimpDbQuery('DELETE FROM rr_kamion_hitel WHERE id = ?', { h.id })
    Uzen(p, 'Visszafizetted a hitelt.')
    frissit(p)
end)

function Fuvar.torlesztes()
    for _, h in ipairs(Db.sorok('SELECT * FROM rr_kamion_hitel WHERE mikor <= ?', { os.time() - NAP })) do
        local p
        for _, q in pairs(Jatekos) do if q.licenc == h.tulaj then p = q end end
        local reszlet = math.min(h.napi, h.hatra + h.kamat)
        if cegEl(h.tulaj, reszlet, 'Céges hitel') then
            local hatra = h.hatra - (reszlet - h.kamat)
            if hatra > 0 then VimpDbQuery('UPDATE rr_kamion_hitel SET hatra = ?, mikor = mikor + ? WHERE id = ?', { hatra, NAP, h.id })
            else
                VimpDbQuery('DELETE FROM rr_kamion_hitel WHERE id = ?', { h.id })
                if p then Uzen(p, 'A cég visszafizette az egyik hitelét.') end
            end
        else
            -- Nincs miből: a kamat hozzáíródik
            VimpDbQuery('UPDATE rr_kamion_hitel SET hatra = hatra + kamat, mikor = mikor + ? WHERE id = ?', { NAP, h.id })
            if p then Uzen(p, 'Nem volt pénz a hitel részletére, nőtt a tartozás.', 'hiba') end
        end
    end
end

-- Idő ------------------------------------------------------------------------------------------------------------------------------
-- 1.9: a régi, magasabb bérért szerződött sofőrök egyszer átállnak az új bérekre
if not Db.sor("SELECT mi FROM rr_verzio WHERE mi = 'berek19'") then
    VimpDbQuery('UPDATE rr_kamion_sofor SET ber = CAST(ber * 0.7 AS INTEGER)')
    VimpDbQuery("INSERT INTO rr_verzio (mi, mikor) VALUES ('berek19', ?)", { os.time() })
end
for i = 1, 36 do ujSzerzodes(i % 2 == 0) end
for _ = Db.sor('SELECT COUNT(*) AS db FROM rr_kamion_sofor WHERE tulaj IS NULL').db + 1, 6 do ujSofor() end

CreateThread(function()
    local perc = 0
    while true do
        Wait(60000)
        perc = perc + 1
        if perc % Kamion.szerzodes.perc == 0 then ujSzerzodes(perc // Kamion.szerzodes.perc % 2 == 0) end
        if perc % Kamion.sofor.piacPerc == 0 then ujSofor() end
        if perc % 10 == 0 then Fuvar.torlesztes() end
        for _, p in pairs(Jatekos) do
            if p.bent and not Gazdasag.afk(p) then
                p.kamionPerc = (p.kamionPerc or 0) + 1
                if p.kamionPerc % Kamion.sofor.perc == 0 then Fuvar.fordulo(p) end
            end
        end
        mindenkinel()
    end
end)
