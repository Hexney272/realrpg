-- Rendőrség és mentők: tagok, rangok, szolgálat, segélyhívás, intézkedés, bírság, börtön, körözés, ellátás.
Frakcio = {}
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_tag (licenc TEXT PRIMARY KEY, nev TEXT NOT NULL, frakcio TEXT NOT NULL, rang INTEGER NOT NULL, mikor INTEGER NOT NULL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_korozes (licenc TEXT PRIMARY KEY, nev TEXT NOT NULL, ok TEXT NOT NULL, ki TEXT NOT NULL, mikor INTEGER NOT NULL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_birsag (id INTEGER PRIMARY KEY AUTOINCREMENT, licenc TEXT NOT NULL, nev TEXT NOT NULL, mit TEXT NOT NULL, osszeg INTEGER NOT NULL, fizetve INTEGER NOT NULL, ki TEXT NOT NULL, mikor INTEGER NOT NULL)]])

local leszerel
local BtkId = {}
for _, b in ipairs(Btk) do BtkId[b.id] = b end
local hivasok, hivasSzam = {}, 0     -- azonosító -> hívás

local function F(p) return p.frakcio and Frakciok[p.frakcio] end
local function rangnev(p) return F(p).rangok[p.rang][1] end
-- Szolgálatban van az adott szolgálatnál
local function szolgal(p, fr) return p.szolgalat == true and (not fr or p.frakcio == fr) end
Frakcio.szolgal = szolgal

function Frakcio.letszam(fr)
    local n = 0
    for _, q in pairs(Jatekos) do if szolgal(q, fr) then n = n + 1 end end
    return n
end

local function allapot(p)
    local f = F(p)
    if not f then p.frakcio, p.rang, p.szolgalat = nil, nil, nil end
    TriggerClientEvent('rr:frakcio', p.id, f and { frakcio = p.frakcio, nev = f.nev, rang = rangnev(p), rangszam = p.rang, szolgalat = p.szolgalat == true } or false)
    -- Mindenki látja, ki van szolgálatban: így a mozdulatokhoz a játékok tudják, ki rendőr
    Player(p.id).state:set('rrSzolgalat', p.szolgalat and p.frakcio or false, true)
end

function Frakcio.belep(p)
    local t = Db.sor('SELECT * FROM rr_tag WHERE licenc = ?', { p.licenc })
    if t and Frakciok[t.frakcio] then p.frakcio, p.rang = t.frakcio, kozt(t.rang, 1, #Frakciok[t.frakcio].rangok) end
    leszerel(p)  -- ha a szerver leállása közben volt szolgálatban
    allapot(p)
    Player(p.id).state:set('rrHalott', false, true)
    Player(p.id).state:set('rrBilincs', false, true)
end

-- fr = nil: elbocsátás
function Frakcio.beallit(licenc, nev, fr, rang)
    if fr then
        if not Frakciok[fr] then return false end
        rang = kozt(egesz(rang, 1, 20) or 1, 1, #Frakciok[fr].rangok)
        VimpDbQuery('INSERT OR REPLACE INTO rr_tag (licenc, nev, frakcio, rang, mikor) VALUES (?, ?, ?, ?, ?)', { licenc, nev, fr, rang, os.time() })
    else
        VimpDbQuery('DELETE FROM rr_tag WHERE licenc = ?', { licenc })
    end
    for _, q in pairs(Jatekos) do
        if q.licenc == licenc then
            if q.frakcio ~= fr then
                leszerel(q)
                Frakcio.elenged(q)
                q.szolgalat, q.egyeb.leadott = nil, nil
            end
            q.frakcio, q.rang = fr, fr and rang
            allapot(q)
            Uzen(q, fr and ('Mostantól: %s, %s'):format(F(q).nev, rangnev(q)) or 'Már nem vagy tagja a szolgálatnak.')
        end
    end
    return true
end

-- Segélyhívás ------------------------------------------------------------------------------------------------------
Hivas = {}
local function hivasLista(fr)
    local l = {}
    for _, h in pairs(hivasok) do if h.fr == fr then l[#l + 1] = { id = h.id, szoveg = h.szoveg, ki = h.ki, hol = h.hol, mikor = h.mikor, x = h.x, y = h.y, megy = h.megy } end end
    table.sort(l, function(a, b) return a.id > b.id end)
    return l
end
local tablet

-- d: { fr, szoveg, x, y, ki }. Mindenkit értesít, aki ott szolgálatban van.
function Hivas.uj(d)
    hivasSzam = hivasSzam + 1
    local leg, d0 = nil, 1e12
    for _, h in ipairs(Helyek) do
        local t = tav2(h.x, h.y, d.x, d.y)
        if t < d0 and h.kornyek and h.kornyek ~= '' then leg, d0 = h.kornyek, t end
    end
    local h = { id = hivasSzam, fr = d.fr, szoveg = d.szoveg, ki = d.ki or 'Ismeretlen bejelentő', x = d.x, y = d.y, hol = leg or 'Leonida', mikor = os.time(), megy = {}, licenc = d.licenc }
    hivasok[h.id] = h
    for _, q in pairs(Jatekos) do
        if szolgal(q, d.fr) then TriggerClientEvent('rr:hivas', q.id, { id = h.id, fr = h.fr, szoveg = h.szoveg, hol = h.hol, x = h.x, y = h.y }) end
    end
    return h.id
end

function Hivas.vege(id)
    local h = hivasok[id]
    if not h then return end
    hivasok[id] = nil
    for _, q in pairs(Jatekos) do if szolgal(q, h.fr) then TriggerClientEvent('rr:hivasVege', q.id, id) end end
end

-- Menekülés közben: a rendőrök kapnak egy új irányt
function Hivas.hir(fr, szoveg)
    for _, q in pairs(Jatekos) do if szolgal(q, fr) then Uzen(q, szoveg) end end
end

local function tiszta(s, hossz)
    s = tostring(s or ''):gsub('[%c]', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    if s == '' or not utf8.len(s) then return nil end
    local v = utf8.offset(s, hossz + 1)
    return v and s:sub(1, v - 1) or s
end

Kapu('rr:segelyhivas', 1000, function(p, fr, szoveg)
    if not Frakciok[fr or ''] or (p.bilincs) then return end
    if p.hivott and os.time() - p.hivott < Szolgalat.hivasSzunet then return Uzen(p, ('Most hívtad őket, várj még %d másodpercet.'):format(Szolgalat.hivasSzunet - (os.time() - p.hivott)), 'hiba') end
    p.hivott = os.time()
    local c = GetEntityCoords(GetPlayerPed(p.id))
    Hivas.uj({ fr = fr, szoveg = tiszta(szoveg, 120) or (fr == 'mento' and 'Mentőt kérek!' or 'Rendőrt kérek!'), ki = p.nev, x = c.x, y = c.y, licenc = p.licenc })
    local n = Frakcio.letszam(fr)
    Uzen(p, n > 0 and ('A hívásod megérkezett, szolgálatban: %d fő.'):format(n) or 'A hívásod megérkezett, de most senki sincs szolgálatban.')
end)

Kapu('rr:hivasElfogad', 400, function(p, id)
    local h = hivasok[egesz(id, 1, 1000000000) or 0]
    if not h or not szolgal(p, h.fr) then return Uzen(p, 'Ez a hívás már lezárult.', 'hiba') end
    for i, n in ipairs(h.megy) do if n == p.nev then table.remove(h.megy, i) return tablet(p, true) end end
    h.megy[#h.megy + 1] = p.nev
    TriggerClientEvent('rr:hivasUt', p.id, h.id, h.x, h.y)
    for _, q in pairs(Jatekos) do if q.licenc == h.licenc then Uzen(q, ('%s úton van hozzád.'):format(F(p).hivo)) end end
    tablet(p, true)
end)
Kapu('rr:hivasLezar', 400, function(p, id)
    local h = hivasok[egesz(id, 1, 1000000000) or 0]
    if not h or not szolgal(p, h.fr) then return end
    Hivas.vege(h.id)
    tablet(p, true)
end)

-- Szolgálat az őrsön vagy a klinikán ------------------------------------------------------------------------------
function Frakcio.tablet(p, friss) tablet(p, friss) end
local szolgalatLap
function Frakcio.szolgalatLap(p, h) szolgalatLap(p, h) end
function szolgalatLap(p, h, friss)
    local f, b = F(p), Db.sorok('SELECT id, mit, osszeg, mikor FROM rr_birsag WHERE licenc = ? AND fizetve = 0 ORDER BY id', { p.licenc })
    local d = { friss = friss, hely = h.id, nev = h.nev, kinalat = h.kinalat ~= nil, birsagok = b, foglaltak = h.tipus == 'rendorseg' and Parkolas.foglaltak(p) or {}, bank = p.bank, korozve = Db.sor('SELECT ok FROM rr_korozes WHERE licenc = ?', { p.licenc }) ~= nil }
    if f and f.hely == h.tipus then
        d.frakcio, d.fnev, d.rang, d.szolgalat, d.fizetes = p.frakcio, f.nev, rangnev(p), p.szolgalat == true, f.rangok[p.rang][2]
        d.autok = {}
        for i, a in ipairs(f.autok) do d.autok[i] = { i = i, m = a[1], nev = a[2], mehet = p.rang >= a[3], rang = f.rangok[a[3]][1] } end
        d.kint = p.szolgAuto ~= nil
        d.nyomok = 0
        for _, v in pairs(p.taska) do if v.n == 'evidence_bag' and v.m and v.m.f then d.nyomok = d.nyomok + 1 end end
    end
    TriggerClientEvent('rr:lap', p.id, 'szolgalat', d)
end
Kapu('rr:szolgalat', 300, function(p, helyId)
    local h = Ottvan(p, helyId)
    if h and (h.tipus == 'rendorseg' or h.tipus == 'klinika') then szolgalatLap(p, h) end
end)

-- A szolgálati felszerelés csak kölcsön van nála. Amit nem ad vissza, azt fél órán belül nem kapja meg újra.
local UJRA = 1800
local function felszerel(p)
    local e, ad = p.egyeb, {}
    e.kiadva = type(e.kiadva) == 'table' and e.kiadva or {}
    local korai = os.time() - (e.kiadva[p.frakcio] or 0) < UJRA
    for _, t in ipairs(F(p).felszereles) do
        local kell = t[2] - Taska.db(p, t[1])
        if korai then kell = math.min(kell, (e.leadott or {})[t[1]] or 0) end
        if kell > 0 and Taska.ad(p, t[1], kell, Targyak[t[1]].fegyver and { sz = GyariSzam('RK') } or nil) then ad[t[1]] = kell end
    end
    e.kapott, e.leadott = ad, nil
    if not korai then e.kiadva[p.frakcio] = os.time() end
    p.mentendo = true
end
function leszerel(p)
    local e = p.egyeb
    if type(e.kapott) ~= 'table' then return end
    local vissza = {}
    for n, db in pairs(e.kapott) do
        local van = Targyak[n] and math.min(db, Taska.db(p, n)) or 0
        if van > 0 then Taska.elvesz(p, n, van) vissza[n] = van end
    end
    e.kapott, e.leadott = nil, vissza
    p.mentendo = true
end

local function autotLead(p)
    local r = p.szolgAuto
    if not r then return end
    p.szolgAuto = nil
    local v = Auto.keres(r)
    if v then DeleteEntity(v) end
    Auto.tank[r], Auto.nyitott[r] = nil, nil
end

Kapu('rr:szolgalatba', 1000, function(p, helyId)
    local h, f = Ottvan(p, helyId), F(p)
    if not h or not f or h.tipus ~= f.hely then return end
    p.szolgalat = not p.szolgalat
    if p.szolgalat then
        felszerel(p)
        for _, hv in ipairs(hivasLista(p.frakcio)) do TriggerClientEvent('rr:hivas', p.id, { id = hv.id, fr = p.frakcio, szoveg = hv.szoveg, hol = hv.hol, x = hv.x, y = hv.y, csendes = true }) end
        Uzen(p, 'Szolgálatba álltál, a felszerelésed a táskádban van.')
    else
        leszerel(p)
        Frakcio.elenged(p)
        Uzen(p, 'Leadtad a szolgálatot és a felszerelést.')
    end
    p.szolgPerc = 0
    allapot(p)
    szolgalatLap(p, h)
end)

Kapu('rr:szolgalatAuto', 1500, function(p, helyId, i)
    local h, f = Ottvan(p, helyId), F(p)
    if not h or not f or h.tipus ~= f.hely or not szolgal(p) then return end
    if i == 0 then autotLead(p) return szolgalatLap(p, h) end
    local a = f.autok[egesz(i, 1, #f.autok) or 0]
    if not a or p.rang < a[3] then return end
    if GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then return Uzen(p, 'Előbb szállj ki.', 'hiba') end
    autotLead(p)
    local r = (p.frakcio == 'rendor' and 'VCP' or 'EMS') .. ('%04d'):format(math.random(0, 9999))
    p.szolgAuto = r
    Auto.kihoz(p, { rendszam = r, modell = a[1], modellnev = a[1], tank = 100, nev = a[2] })
end)

Kapu('rr:birsagFizet', 800, function(p, helyId, id)
    local h = Ottvan(p, helyId)
    local b = h and h.tipus == 'rendorseg' and Db.sor('SELECT * FROM rr_birsag WHERE id = ? AND licenc = ? AND fizetve = 0', { egesz(id, 1, 1000000000) or 0, p.licenc })
    if not b then return end
    if not Penz.el(p, 'bank', b.osszeg, 'Bírságok') then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
    VimpDbQuery('UPDATE rr_birsag SET fizetve = 1 WHERE id = ?', { b.id })
    Ment(p)
    szolgalatLap(p, h)
end)

-- Tablet -------------------------------------------------------------------------------------------------------------
local function kozel(p, tav)
    local l = {}
    for _, q in ipairs(Kozelben(p, tav or 5.0)) do
        l[#l + 1] = { id = q.id, nev = q.nev, halott = q.halott ~= nil, bilincs = q.bilincs == true, kiser = q.kisero == p.id, auto = GetVehiclePedIsIn(GetPlayerPed(q.id)) ~= 0 }
    end
    return l
end

function tablet(p, friss)
    local f = F(p)
    if not f then return end
    local d = { friss = friss, frakcio = p.frakcio, nev = f.nev, rang = rangnev(p), rangszam = p.rang, fonok = p.rang >= f.fonok, en = p.nev, most = os.time(), rangok = {},
        hivasok = hivasLista(p.frakcio), kozel = kozel(p), online = {}, szolgalatban = {} }
    for i, r in ipairs(f.rangok) do d.rangok[i] = r[1] end
    for id, q in pairs(Jatekos) do
        d.online[#d.online + 1] = { id = id, nev = q.nev }
        if szolgal(q, p.frakcio) then d.szolgalatban[#d.szolgalatban + 1] = { nev = q.nev, rang = rangnev(q) } end
    end
    table.sort(d.online, function(a, b) return a.nev < b.nev end)
    d.tagok = Db.sorok('SELECT licenc, nev, rang FROM rr_tag WHERE frakcio = ? ORDER BY rang DESC, nev', { p.frakcio })
    for _, t in ipairs(d.tagok) do t.sajat = t.licenc == p.licenc for _, q in pairs(Jatekos) do if q.licenc == t.licenc then t.bent = true t.szolgal = szolgal(q) end end end
    if p.frakcio == 'rendor' then
        d.korozesek = Db.sorok('SELECT licenc, nev, ok, ki, mikor FROM rr_korozes ORDER BY mikor DESC LIMIT 100')
        d.birsagok = Db.sorok('SELECT nev, mit, osszeg, fizetve, ki, mikor FROM rr_birsag ORDER BY id DESC LIMIT 60')
        d.nyomok = Nyom.lista()
        d.autok, d.talalat, d.dijak = Parkolas.kozel(p), p.talalat, Config.lefoglalas.dijak
        d.rabok = {}
        for _, q in pairs(Jatekos) do if q.egyeb.borton then d.rabok[#d.rabok + 1] = { id = q.id, nev = q.nev, mp = q.egyeb.borton.mp, ok = q.egyeb.borton.ok } end end
    end
    TriggerClientEvent('rr:lap', p.id, 'tablet', d)
end

-- F4: szolgálatban a tablet, másnak a segélyhívó
Kapu('rr:tablet', 400, function(p)
    if p.bilincs then return end
    if szolgal(p) then return tablet(p) end
    TriggerClientEvent('rr:lap', p.id, 'segely', { halott = p.halott ~= nil, rendor = Frakcio.letszam('rendor'), mento = Frakcio.letszam('mento'), tag = p.frakcio ~= nil })
end)

Kapu('rr:tag', 600, function(p, mit, a, b)
    local f = F(p)
    if not f or p.rang < f.fonok then return end
    if mit == 'felvesz' then
        local q = Jatekos[egesz(a, 1, 100000) or 0]
        if not q or q.frakcio then return Uzen(p, 'Nem vehető fel: már szolgálatnál van, vagy kilépett.', 'hiba') end
        q.felveszi = { fr = p.frakcio, ki = p.id, vege = os.time() + 30 }
        Uzen(p, ('Elküldted a meghívást: %s'):format(q.nev))
        return TriggerClientEvent('rr:kerdes', q.id, 'tagValasz', ('%s felvenne ide: %s'):format(p.nev, f.nev), 30)
    end
    local t = type(a) == 'string' and Db.sor('SELECT * FROM rr_tag WHERE licenc = ? AND frakcio = ?', { a, p.frakcio })
    if not t or t.licenc == p.licenc or t.rang >= p.rang then return Uzen(p, 'Csak nálad alacsonyabb rangúval teheted.', 'hiba') end
    if mit == 'rang' then
        local r = egesz(b, 1, #f.rangok)
        if not r or r >= p.rang then return Uzen(p, 'Csak a sajátodnál alacsonyabb rangot adhatsz.', 'hiba') end
        Frakcio.beallit(t.licenc, t.nev, p.frakcio, r)
    elseif mit == 'elkuld' then
        Frakcio.beallit(t.licenc, t.nev, nil)
    end
    tablet(p, true)
end)
Kapu('rr:tagValasz', 300, function(q, igen)
    local k = q.felveszi
    q.felveszi = nil
    if not k or k.vege < os.time() or q.frakcio then return end
    local p = Jatekos[k.ki]
    if igen ~= true then return p and Uzen(p, ('%s nem fogadta el.'):format(q.nev)) end
    Frakcio.beallit(q.licenc, q.nev, k.fr, 1)
    if p then Uzen(p, ('%s mostantól nálatok dolgozik.'):format(q.nev)) end
end)

-- Körözés
function Frakcio.koroz(licenc, nev, ok, ki)
    local r = Db.sor('SELECT ok FROM rr_korozes WHERE licenc = ?', { licenc })
    if r and not r.ok:find(ok, 1, true) and #r.ok < 160 then ok = r.ok .. ', ' .. ok elseif r then ok = r.ok end
    VimpDbQuery('INSERT OR REPLACE INTO rr_korozes (licenc, nev, ok, ki, mikor) VALUES (?, ?, ?, ?, ?)', { licenc, nev, ok, ki, os.time() })
end
Kapu('rr:koroz', 500, function(p, mit, a, ok)
    if not szolgal(p, 'rendor') then return end
    if mit == 'ki' then
        local q = Jatekos[egesz(a, 1, 100000) or 0]
        ok = tiszta(ok, 80)
        if not q or not ok then return Uzen(p, 'Válassz valakit, és írd le, miért.', 'hiba') end
        Frakcio.koroz(q.licenc, q.nev, ok, p.nev)
    elseif mit == 'vissza' and type(a) == 'string' then
        VimpDbQuery('DELETE FROM rr_korozes WHERE licenc = ?', { a })
    end
    tablet(p, true)
end)

-- Intézkedés -----------------------------------------------------------------------------------------------------------
local function bilincsel(q, be)
    q.bilincs = be or nil
    if be then
        Folyamat.vege(q)
        Fegyver.el(q)
        Tarolo.vege(q)
        Csere.vege(q)
    end
    Player(q.id).state:set('rrBilincs', be == true, true)
    TriggerClientEvent('rr:bilincs', q.id, be == true)
end

function Frakcio.elenged(p)
    local q = p.kiser and Jatekos[p.kiser]
    p.kiser = nil
    TriggerClientEvent('rr:kiserek', p.id, false)
    if q and q.kisero == p.id then
        q.kisero = nil
        TriggerClientEvent('rr:kisernek', q.id, false)
    end
end

local function tiltott(q)
    local l = {}
    for i, v in pairs(q.taska) do
        local t = Targyak[v.n]
        l[#l + 1] = { h = i, n = v.n, db = v.db, illegal = t.illegal == true, sz = v.m and v.m.sz, fegyver = t.fegyver ~= nil or t.tolteny == true, kotott = t.kotott == true }
    end
    table.sort(l, function(a, b) if a.illegal ~= b.illegal then return a.illegal end return a.h < b.h end)
    return l
end

-- A járőrhöz legközelebbi autó
local function auto(p, tav)
    local c, leg, d0 = GetEntityCoords(GetPlayerPed(p.id)), nil, tav or 7.0
    for _, v in ipairs(GetAllVehicles()) do
        local d = #(GetEntityCoords(v) - c)
        if d < d0 then leg, d0 = v, d end
    end
    return leg
end

local I = {}
function I.bilincs(p, q)
    if q.halott then return Uzen(p, 'Eszméletlen, mentő kell neki.', 'hiba') end
    if GetVehiclePedIsIn(GetPlayerPed(q.id)) ~= 0 then return Uzen(p, 'Előbb szállítsd ki.', 'hiba') end
    if q.bilincs then
        bilincsel(q, false)
        if p.kiser == q.id then Frakcio.elenged(p) end
        Taska.ad(p, 'handcuffs', 1)
        Uzen(q, 'Levették rólad a bilincset.')
        return
    end
    if not Taska.elvesz(p, 'handcuffs', 1) then return Uzen(p, 'Nincs nálad bilincs.', 'hiba') end
    bilincsel(q, true)
    Uzen(q, ('%s megbilincselt.'):format(p.nev))
end
function I.kiser(p, q)
    if p.kiser then return Frakcio.elenged(p) end
    if not q.bilincs and not q.halott then return Uzen(p, 'Csak megbilincselt embert kísérhetsz.', 'hiba') end
    if q.kisero or GetVehiclePedIsIn(GetPlayerPed(q.id)) ~= 0 then return end
    p.kiser, q.kisero = q.id, p.id
    TriggerClientEvent('rr:kisernek', q.id, p.id)
    TriggerClientEvent('rr:kiserek', p.id, { id = q.id, nev = q.nev })
end
function I.kocsiba(p, q)
    local v = auto(p)
    if not v then return Uzen(p, 'Nincs autó a közelben.', 'hiba') end
    if not q.bilincs and not q.halott then return end
    local r = GetVehicleNumberPlateText(v)
    if p.kiser == q.id then Frakcio.elenged(p) end
    TriggerClientEvent('rr:kocsiba', q.id, r)
end
function I.kocsibol(p, q)
    if GetVehiclePedIsIn(GetPlayerPed(q.id)) == 0 then return end
    TriggerClientEvent('rr:kocsiba', q.id, false)
end
function I.motoz(p, q)
    if not q.bilincs and not q.halott then return Uzen(p, 'Előbb bilincseld meg.', 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Motozás', 4000, 'motoz' } }, kesz = function()
        if Jatekos[q.id] ~= q or #(GetEntityCoords(GetPlayerPed(p.id)) - GetEntityCoords(GetPlayerPed(q.id))) > 5 then return end
        p.motoz = q.id
        TriggerClientEvent('rr:lap', p.id, 'motozas', { id = q.id, nev = q.nev, targyak = tiltott(q), kp = Taska.db(q, 'money') })
    end })
    Uzen(q, ('%s megmotoz.'):format(p.nev))
end
function I.lefoglal(p, q, helyek)
    if p.motoz ~= q.id or (not q.bilincs and not q.halott) or type(helyek) ~= 'table' then return end
    local l = {}
    for _, h in ipairs(helyek) do
        local v = q.taska[egesz(h, 1, Config.taska.hely) or 0]
        if v and not Targyak[v.n].kotott and v.n ~= 'money' then
            l[#l + 1] = ('%s, %d db'):format(Targyak[v.n].nev, v.db)
            Tarolo.bizonyitek(v.n, v.db, v.m)
            q.taska[math.floor(h)] = nil
        end
    end
    if #l == 0 then return end
    Taska.valtozott(q)
    Ment(q)
    Uzen(q, 'Lefoglalták: ' .. table.concat(l, '; '))
    Bunlap(q, ('Lefoglalta tőle %s: %s'):format(p.nev, table.concat(l, '; ')))
    TriggerClientEvent('rr:lap', p.id, 'motozas', { friss = true, id = q.id, nev = q.nev, targyak = tiltott(q), kp = Taska.db(q, 'money') })
end
-- lista: Btk azonosítók; borton: igaz, ha be is csukja
function I.buntet(p, q, lista, borton)
    if type(lista) ~= 'table' or #lista < 1 or #lista > 8 or q.halott then return end
    local ossz, perc, nevek, volt = 0, 0, {}, {}
    for _, id in ipairs(lista) do
        local b = BtkId[id]
        if not b or volt[id] then return end
        volt[id] = true
        ossz, perc, nevek[#nevek + 1] = ossz + b.birsag, perc + b.perc, b.nev
    end
    local mit = table.concat(nevek, ', ')
    if borton == true and perc < 1 then return Uzen(p, 'Ezekért nem jár börtön.', 'hiba') end
    if borton == true and not q.bilincs then return Uzen(p, 'Előbb bilincseld meg.', 'hiba') end
    local fizetve = Penz.el(q, 'bank', ossz, 'Bírságok')
    VimpDbQuery('INSERT INTO rr_birsag (licenc, nev, mit, osszeg, fizetve, ki, mikor) VALUES (?, ?, ?, ?, ?, ?, ?)', { q.licenc, q.nev, mit, ossz, fizetve and 1 or 0, p.nev, os.time() })
    if fizetve then Penz.ad(p, 'bank', math.floor(ossz * Szolgalat.birsagResz), 'Bírság jutaléka') end
    Uzen(q, ('Bírság: %s. %s'):format(penz(ossz), fizetve and 'Levonták a számládról.' or 'Nem volt rá elég pénzed, az őrsön kell rendezned.'))
    Uzen(p, ('%s bírsága: %s%s'):format(q.nev, penz(ossz), fizetve and '' or ', még tartozik vele'))
    if borton == true then
        VimpDbQuery('DELETE FROM rr_korozes WHERE licenc = ?', { q.licenc })
        Frakcio.bezar(q, perc * 60, mit)
        Bunlap(q, ('Börtön, %d perc, %s: %s'):format(perc, p.nev, mit))
    end
    Ment(q)
end
function I.ellat(p, q)
    if q.halott then return end
    if not Taska.elvesz(p, 'bandage', 1) then return Uzen(p, 'Nincs nálad kötszer.', 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Vizsgálat', 2500, 'vizsgal' }, { 'Kötözés', 4000, 'kotoz' } }, kesz = function()
        if Jatekos[q.id] ~= q or q.halott then return end
        TriggerClientEvent('rr:gyogyit', q.id, Szolgalat.ellatas.elet)
        Penz.el(q, 'bank', math.min(Szolgalat.ellatas.ar, q.bank), 'Mentős ellátás')
        -- Ugyanazon a betegen nem lehet percenként keresni
        if (q.ellatva or 0) + 600 < os.time() then Penz.ad(p, 'bank', Szolgalat.ellatas.segely, 'Mentős ellátás') end
        q.ellatva = os.time()
        Uzen(q, ('%s ellátta a sebeidet.'):format(p.nev))
    end })
end
function Hasznalat.handcuffs(p)
    if not szolgal(p, 'rendor') then return Uzen(p, 'Ezt csak szolgálatban lévő rendőr használhatja.', 'hiba') end
    local c, leg, d0 = GetEntityCoords(GetPlayerPed(p.id)), nil, 3.5
    for _, q in ipairs(Kozelben(p, 3.5)) do
        local d = #(GetEntityCoords(GetPlayerPed(q.id)) - c)
        if d < d0 and not q.bilincs then leg, d0 = q, d end
    end
    if not leg then return Uzen(p, 'Nincs senki a közelben.', 'hiba') end
    I.bilincs(p, leg)
end
local KI = { bilincs = 'rendor', motoz = 'rendor', lefoglal = 'rendor', buntet = 'rendor', ellat = 'mento' }

Kapu('rr:intezkedes', 500, function(p, mit, kit, a, b)
    local q = Jatekos[egesz(kit, 1, 100000) or 0]
    if type(mit) ~= 'string' or not I[mit] or not q or q == p or p.halott or p.bilincs or not szolgal(p, KI[mit]) then return end
    if GetPlayerRoutingBucket(p.id) ~= GetPlayerRoutingBucket(q.id) or #(GetEntityCoords(GetPlayerPed(p.id)) - GetEntityCoords(GetPlayerPed(q.id))) > 6.0 then return Uzen(p, 'Túl messze van.', 'hiba') end
    I[mit](p, q, a, b)
    SetTimeout(350, function() if Jatekos[p.id] == p and mit ~= 'motoz' and mit ~= 'lefoglal' and szolgal(p) then tablet(p, true) end end)
end)

-- [E] kísérés közben: elengedi, vagy ha autó mellett áll, beülteti; mentősnél a klinikán leadja
Kapu('rr:kiseresE', 500, function(p)
    local q = p.kiser and Jatekos[p.kiser]
    if not q then return Frakcio.elenged(p) end
    if q.halott and p.frakcio == 'mento' then
        local c = GetEntityCoords(GetPlayerPed(p.id))
        local k, d = LegkozelebbiHely('klinika', c.x, c.y)
        if k and d < Config.sugarTerkep + 6 then
            Frakcio.elenged(p)
            return Frakcio.felkelt(p, q, Szolgalat.korhazba)
        end
    end
    if auto(p, 4.5) then return I.kocsiba(p, q) end
    Frakcio.elenged(p)
end)

-- Börtön: csak a játékban töltött idő számít ---------------------------------------------------------------------------
local function bortonHely()
    for _, h in ipairs(Helyek) do if h.tipus == 'borton' then return h end end
    return Kezdohely
end
function Frakcio.bezar(q, mp, ok)
    if q.kisero and Jatekos[q.kisero] then Frakcio.elenged(Jatekos[q.kisero]) end
    bilincsel(q, false)
    q.egyeb.borton = { mp = mp, ok = ok }
    q.mentendo = true
    local h = bortonHely()
    TriggerClientEvent('rr:vidd', q.id, { x = h.x, y = h.y, z = h.z, h = h.h })
    TriggerClientEvent('rr:borton', q.id, { mp = mp, ok = ok, x = h.x, y = h.y, sugar = Szolgalat.fogdaSugar })
    Uzen(q, ('Börtön: %d perc. Csak a játékban töltött idő számít.'):format(math.ceil(mp / 60)))
end
function Frakcio.szabadit(q)
    if not q.egyeb.borton then return end
    q.egyeb.borton = nil
    q.mentendo = true
    TriggerClientEvent('rr:borton', q.id, false)
    local h = bortonHely()
    local k = LegkozelebbiHely('rendorseg', h.x, h.y) or Kezdohely
    TriggerClientEvent('rr:vidd', q.id, { x = k.x, y = k.y, z = k.z, h = k.h })
    Uzen(q, 'Szabad vagy. Vigyázz magadra.')
end
Kapu('rr:bortonMunka', 1000, function(p)
    if not p.egyeb.borton then return end
    Folyamat.indit(p, { lepesek = { { 'Söprögetés', 9000, 'sopor' } }, kesz = function()
        local b = p.egyeb.borton
        if not b then return end
        b.mp = math.max(1, b.mp - Szolgalat.bortonMunka)
        TriggerClientEvent('rr:bortonIdo', p.id, b.mp)
    end })
end)
-- Belépéskor visszakerül
function Frakcio.bent(p)
    local b = p.egyeb.borton
    if b then Frakcio.bezar(p, b.mp, b.ok) end
end

-- Mentők --------------------------------------------------------------------------------------------------------------------
-- Igaz idő: ennyi mp-ig marad eszméletlen
function Frakcio.halalIdo() return Frakcio.letszam('mento') > 0 and Szolgalat.varas or Config.halal.mp end
function Frakcio.elesett(p)
    if p.kisero and Jatekos[p.kisero] then Frakcio.elenged(Jatekos[p.kisero]) end
    Frakcio.elenged(p)
    if p.bilincs then bilincsel(p, false) end
    Player(p.id).state:set('rrHalott', true, true)
    local c = GetEntityCoords(GetPlayerPed(p.id))
    p.halalHivas = Frakcio.letszam('mento') > 0 and Hivas.uj({ fr = 'mento', szoveg = 'Eszméletlen sérült', ki = p.nev, x = c.x, y = c.y, licenc = p.licenc }) or nil
end
function Frakcio.felkelt(p, q, jar)
    if not q.halott then return end
    q.halott = nil
    TriggerClientEvent('rr:feleled', q.id, false, Szolgalat.ujraeleszt.elet)
    Frakcio.ebredt(q)
    Penz.el(q, 'bank', math.min(Szolgalat.ujraeleszt.ar, q.bank), 'Mentős ellátás')
    q.ehseg, q.szomj = math.max(q.ehseg, 25), math.max(q.szomj, 25)
    Allapot(q)
    if (q.felkeltve or 0) + 300 < os.time() then Penz.ad(p, 'bank', jar, 'Mentős ellátás') end
    q.felkeltve = os.time()
    Uzen(q, ('%s újraélesztett.'):format(p.nev))
    Uzen(p, ('%s magához tért.'):format(q.nev))
end
-- Bármi ébresztette fel
function Frakcio.ebredt(q)
    if q.kisero and Jatekos[q.kisero] then Frakcio.elenged(Jatekos[q.kisero]) end
    Player(q.id).state:set('rrHalott', false, true)
    if q.halalHivas then Hivas.vege(q.halalHivas) q.halalHivas = nil end
end
Kapu('rr:ujraeleszt', 800, function(p, id)
    local q = Jatekos[egesz(id, 1, 100000) or 0]
    if not szolgal(p, 'mento') or not q or not q.halott or #(GetEntityCoords(GetPlayerPed(p.id)) - GetEntityCoords(GetPlayerPed(q.id))) > 4.0 then return end
    if Taska.db(p, 'medkit') < 1 then return Uzen(p, 'Nincs nálad elsősegélycsomag.', 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Életjelek ellenőrzése', 3000, 'vizsgal' }, { 'Újraélesztés', 6000, 'kotoz', { kor = 3 } }, { 'Sebek ellátása', 4000, 'vizsgal' } },
        hiba = function() Uzen(p, 'Nem sikerült, próbáld újra.', 'hiba') end,
        kesz = function()
            if Jatekos[q.id] ~= q or not q.halott or not Taska.elvesz(p, 'medkit', 1) then return end
            Frakcio.felkelt(p, q, Szolgalat.ujraeleszt.segely)
        end })
end)

function Frakcio.kilep(p)
    if p.bilincs then Hivas.hir('rendor', ('%s bilincsben lépett ki a városból.'):format(p.nev)) end
    Folyamat.vege(p)
    Frakcio.elenged(p)
    if p.kisero and Jatekos[p.kisero] then Frakcio.elenged(Jatekos[p.kisero]) end
    if p.halalHivas then Hivas.vege(p.halalHivas) end
    autotLead(p)
    leszerel(p)
end

CreateThread(function()
    local mp = 0
    while true do
        Wait(1000)
        mp = mp + 1
        for _, p in pairs(Jatekos) do
            local b = p.egyeb.borton
            if b and p.bent and not p.halott then
                b.mp = b.mp - 1
                if b.mp <= 0 then Frakcio.szabadit(p) end
            end
            if mp % 60 == 0 and szolgal(p) and not Gazdasag.afk(p) then
                p.szolgPerc = (p.szolgPerc or 0) + 1
                if p.szolgPerc % Szolgalat.fizetesPerc == 0 then
                    local f = Gazdasag.ber(F(p).rangok[p.rang][2])
                    Penz.ad(p, 'bank', f, F(p).nev)
                    Uzen(p, ('Megjött a fizetésed: %s'):format(penz(f)))
                end
            end
        end
        if mp % 30 == 0 then
            for id, h in pairs(hivasok) do if os.time() - h.mikor > Szolgalat.hivasPerc * 60 then Hivas.vege(id) end end
        end
    end
end)
