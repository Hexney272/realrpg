-- Játékosok: belépés, regisztráció, mentés, pénz, éhség

Penz = {}

-- hol: 'cash' (készpénz, a táskában) vagy 'bank'
function Penz.van(p, hol) if hol == 'bank' then return p.bank end return Taska.db(p, 'money') end

-- forras: miből jön (a gazdaság könyveléséhez); hamis: csak átkerül egyik helyről a másikra
function Penz.ad(p, hol, db, forras)
    db = egesz(db, 1, 1000000000)
    if not db then return false end
    if hol ~= 'bank' and Taska.fer(p, 'money') < db then return false end
    if forras ~= false then Gazdasag.konyvel(forras or 'Egyéb', db) end
    if hol == 'bank' then
        p.bank, p.mentendo = p.bank + db, true
        Penz.kuld(p, 'bank', db)
        return true
    end
    return Taska.ad(p, 'money', db)
end

function Penz.el(p, hol, db, forras)
    db = egesz(db, 0, 1000000000)
    if not db or Penz.van(p, hol) < db then return false end
    if db == 0 then return true end
    if forras ~= false then Gazdasag.konyvel(forras or 'Egyéb', -db) end
    if hol == 'bank' then
        p.bank, p.mentendo = p.bank - db, true
        Penz.kuld(p, 'bank', -db)
        return true
    end
    return Taska.elvesz(p, 'money', db)
end

function Penz.kuld(p, melyik, valt)
    TriggerClientEvent('rr:penz', p.id, Taska.db(p, 'money'), p.bank, melyik, valt)
end

function Allapot(p)
    p.mentendo = true
    TriggerClientEvent('rr:allapot', p.id, p.ehseg, p.szomj)
end

-- Mentés -----------------------------------------------------------------------------------------------
function Ment(p)
    local ped = GetPlayerPed(p.id)
    local c = p.bent and ped ~= 0 and GetEntityCoords(ped)
    if c and (c.x ~= 0 or c.y ~= 0) and not p.halott then
        p.x, p.y, p.z, p.h = c.x, c.y, c.z, math.deg(GetEntityHeading(ped)) % 360
        local elet = GetEntityHealth(ped)
        if elet > 0 then p.elet = elet end
    end
    VimpDbQuery('UPDATE rr_karakter SET bank = ?, ehseg = ?, szomj = ?, elet = ?, x = ?, y = ?, z = ?, h = ?, taska = ?, egyeb = ? WHERE licenc = ?',
        { p.bank, math.floor(p.ehseg), math.floor(p.szomj), math.floor(p.elet), p.x, p.y, p.z, p.h, json.encode(Taska.lista(p.taska)), json.encode(p.egyeb), p.licenc })
    p.mentendo = false
end

-- Belépés ------------------------------------------------------------------------------------------------
-- A játékos játéka maga is ismeri a helyeket, csak az átállítottakat kell elküldeni
function HelyekMindenkinek() TriggerClientEvent('rr:helyek', -1, Atirt) end

local function belep(id, licenc, s, uj)
    local ok, egyeb = pcall(json.decode, s.egyeb)
    egyeb = ok and type(egyeb) == 'table' and egyeb or {}
    for _, m in ipairs({ 'munka', 'levett', 'gyors' }) do egyeb[m] = type(egyeb[m]) == 'table' and egyeb[m] or {} end
    local p = {
        id = id, licenc = licenc, nev = s.nev, szul = s.szul, nem = s.nem, szam = s.szam, bank = s.bank,
        ehseg = s.ehseg, szomj = s.szomj, elet = s.elet, admin = s.admin == 1, egyeb = egyeb,
        x = s.x, y = s.y, z = s.z, h = s.h, taska = Taska.olvas(s.taska), kapu = {}, perc = 0, lat = {},
    }
    Jatekos[id] = p
    SetPlayerDisplayName(id, p.nev)
    Player(id).state:set('rrNev', p.nev, true)
    if uj then
        for _, t in ipairs(Config.kezdoTargyak) do Taska.ad(p, t[1], t[2]) end
        Taska.ad(p, 'money', Config.kezdoPenz)
        Ment(p)
    end
    local hova = p.x and { x = p.x, y = p.y, z = p.z, h = p.h } or Kezdohely
    TriggerClientEvent('rr:belepes', id, {
        nev = p.nev, nem = p.nem, uj = uj, hova = hova, elet = p.elet,
        kinezet = Kinezet.adat(p), atvett = egyeb.atvett == true, admin = p.admin, helyek = Atirt, sorszam = id, max = GetConvarInt('sv_maxclients', 32),
    })
    Taska.valtozott(p)
    Penz.kuld(p)
    Allapot(p)
    Taska.foldiMind(id)
    Taska.gyorsKuld(p, 0)
    Frakcio.belep(p)
    Auto.zarak(id)
    JatekosSzam()
    if GetResourceState('vimp-appearance') == 'started' then print('[RealRPG] A vimp-appearance fut, és felülírhatja a karakterek kinézetét. A server.cfg-ben tegyél # jelet az ensure vimp-appearance sor elé.') end
    print(('[RealRPG] %s belépett (%s)'):format(p.nev, GetPlayerName(id) or id))
    return p
end

function JatekosSzam()
    local n = 0
    for _ in pairs(Jatekos) do n = n + 1 end
    TriggerClientEvent('rr:letszam', -1, n)
end

local varo = {}  -- id -> mikor kérte (a regisztrációra várók)

RegisterNetEvent('rr:kesz', function()
    local id = source
    if Jatekos[id] or (varo[id] and GetGameTimer() - varo[id] < 1500) then return end
    varo[id] = GetGameTimer()
    local licenc = GetPlayerIdentifierByType(id, 'license')
    if not licenc then return DropPlayer(id, 'RealRPG: nem sikerült azonosítani a játékodat.') end
    local tiltva = Tiltva(licenc)
    if tiltva then return DropPlayer(id, tiltva) end
    -- Ugyanaz a licenc nem lehet kétszer bent, különben két táska íródna ugyanoda
    for _, q in pairs(Jatekos) do
        if q.licenc == licenc then return DropPlayer(id, 'RealRPG: ezzel a karakterrel már bent van valaki.') end
    end
    local s = Db.sor('SELECT * FROM rr_karakter WHERE licenc = ?', { licenc })
    if s then belep(id, licenc, s, false) else TriggerClientEvent('rr:regisztracio', id) end
end)

-- Név: 2-3 szó, betűkkel (ékezetesekkel is), szavanként nagybetűvel. A UTF-8 betűk itt két bájtosak.
local function jonev(s)
    if type(s) ~= 'string' or #s > 80 then return nil end
    s = s:gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    local hossz = utf8.len(s)
    if not hossz or hossz < 5 or hossz > 28 then return nil end
    local szavak = 0
    for szo in s:gmatch('[^ ]+') do
        szavak = szavak + 1
        if utf8.len(szo) < 2 or not szo:match("^[%a\xC3\xC5\x80-\xBF%-']+$") then return nil end
        if szo:match('^%l') then return nil end
    end
    if szavak < 2 or szavak > 3 then return nil end
    return s
end

local function joszul(s)
    local ev, ho, nap = tostring(s):match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    ev, ho, nap = tonumber(ev), tonumber(ho), tonumber(nap)
    if not ev or ho < 1 or ho > 12 or nap < 1 then return nil end
    local hossz = { 31, (ev % 4 == 0 and (ev % 100 ~= 0 or ev % 400 == 0)) and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
    if nap > hossz[ho] then return nil end
    local most = os.date('*t')
    local kor = most.year - ev - ((most.month < ho or (most.month == ho and most.day < nap)) and 1 or 0)
    if kor < 18 or kor > 90 then return nil end
    return s
end

RegisterNetEvent('rr:regisztral', function(a)
    local id = source
    if Jatekos[id] or not varo[id] or type(a) ~= 'table' then return end
    if (varo['r' .. id] or -1e9) + 700 > GetGameTimer() then return end
    varo['r' .. id] = GetGameTimer()
    local function nem(mezo, szoveg) TriggerClientEvent('rr:regHiba', id, mezo, szoveg) end
    local nev, szul = jonev(a.nev), joszul(a.szul)
    if not nev then return nem('nev', 'Vezeték- és keresztnév kell, nagy kezdőbetűvel.') end
    if not szul then return nem('szul', 'A karaktered 18 és 90 év közötti lehet.') end
    if a.nem ~= 'ferfi' and a.nem ~= 'no' then return nem('nem', 'Válassz.') end
    if Db.sor('SELECT 1 AS van FROM rr_karakter WHERE nev = ?', { nev }) then return nem('nev', 'Ezen a néven már él valaki a városban.') end
    local licenc = GetPlayerIdentifierByType(id, 'license')
    if not licenc or Db.sor('SELECT 1 AS van FROM rr_karakter WHERE licenc = ?', { licenc }) then return end
    local szam = ('L%03d-%03d-%03d'):format(math.random(0, 999), math.random(0, 999), math.random(0, 999))
    VimpDbQuery('INSERT INTO rr_karakter (licenc, nev, szul, nem, szam, bank, keszult) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { licenc, nev, szul, a.nem, szam, Config.kezdoBank, os.time() })
    belep(id, licenc, Db.sor('SELECT * FROM rr_karakter WHERE licenc = ?', { licenc }), true)
end)

-- A játékos tényleg ott áll a helyén: innentől menthető a pozíciója
Kapu('rr:bent', 1000, function(p, fegyverek)
    if p.bent then return end
    p.bent = true
    Fegyver.atvesz(p, fegyverek)
    Horgasz.belep(p)
    -- Akinek még nincs kinézete, az a karakterkészítőben kezd
    if not Kinezet.adat(p) then Kinezet.nyit(p) end
    Frakcio.bent(p)
end)

AddEventHandler('playerDropped', function()
    local id = source
    varo[id], varo['r' .. id] = nil, nil
    local p = Jatekos[id]
    if not p then return end
    Admin.kilep(p)
    Csere.vege(p)
    Kinezet.vege(p)
    Munka.vege(p, true)
    Fuvar.kilep(p)
    Horgasz.kilep(p)
    Frakcio.kilep(p)
    Ment(p)
    Jatekos[id] = nil
    JatekosSzam()
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for _, p in pairs(Jatekos) do Kinezet.vege(p) Ment(p) end
end)

-- Idő múlása ------------------------------------------------------------------------------------------------
CreateThread(function()
    local mp = 0
    while true do
        Wait(1000)
        mp = mp + 1
        for _, p in pairs(Jatekos) do
            if p.bent and not p.halott then
                local e, s = p.ehseg, p.szomj
                if mp % Config.ehseg == 0 then p.ehseg = math.max(0, p.ehseg - 1) end
                if mp % Config.szomj == 0 then p.szomj = math.max(0, p.szomj - 1) end
                if e ~= p.ehseg or s ~= p.szomj then Allapot(p) end
                if mp % 5 == 0 then Gazdasag.figyel(p) end
                if mp % 60 == 0 and not Gazdasag.afk(p) then
                    p.perc = p.perc + 1
                    if p.perc % 60 == 0 then Gazdasag.ado(p) end
                    if p.perc % Config.segely.perc == 0 and not p.munka and not p.fuvar and not p.szolgalat then
                        Penz.ad(p, 'bank', Config.segely.osszeg, 'Segély')
                        Uzen(p, ('Megjött a segélyed a bankszámládra: %s'):format(penz(Config.segely.osszeg)))
                    end
                end
            end
        end
        if mp % 60 == 0 then
            for _, p in pairs(Jatekos) do Ment(p) end
        end
    end
end)

-- Halál -------------------------------------------------------------------------------------------------------
Kapu('rr:meghalt', 1000, function(p)
    if p.halott then return end
    p.halott = os.time()
    p.halalMp = Frakcio.halalIdo()
    p.feladas = p.halalMp > Config.halal.mp and Szolgalat.feladas or p.halalMp
    TriggerClientEvent('rr:halalIdo', p.id, p.halalMp, p.feladas)
    Folyamat.vege(p)
    Tarolo.vege(p)
    Frakcio.elesett(p)
    Fegyver.el(p)
    Csere.vege(p)
    Kinezet.vege(p)
end)

Kapu('rr:klinika', 1000, function(p)
    if not p.halott or os.time() - p.halott < (p.feladas or Config.halal.mp) - 1 then return end
    p.halott = nil
    Frakcio.ebredt(p)
    local ar = Config.halal.ar
    if not Penz.el(p, 'bank', math.min(ar, p.bank), 'Klinika') then ar = 0 end
    p.ehseg, p.szomj = math.max(p.ehseg, 30), math.max(p.szomj, 30)
    Allapot(p)
    local c = GetEntityCoords(GetPlayerPed(p.id))
    local k = LegkozelebbiHely('klinika', c.x, c.y) or Kezdohely
    if p.egyeb.borton then k = nil end
    TriggerClientEvent('rr:feleled', p.id, k and { x = k.x, y = k.y, z = k.z, h = k.h } or false)
    if ar > 0 then Uzen(p, ('A klinika számlája: %s'):format(penz(ar))) end
end)

-- Más resource-oknak ------------------------------------------------------------------------------------------
exports('jatekos', function(id)
    local p = Jatekos[tonumber(id)]
    return p and { id = p.id, nev = p.nev, szul = p.szul, nem = p.nem, bank = p.bank, keszpenz = Taska.db(p, 'money'), admin = p.admin }
end)
exports('penzAd', function(id, hol, db) local p = Jatekos[tonumber(id)] return p and Penz.ad(p, hol, db) or false end)
exports('penzEl', function(id, hol, db) local p = Jatekos[tonumber(id)] return p and Penz.el(p, hol, db) or false end)
exports('targyAd', function(id, n, db) local p = Jatekos[tonumber(id)] return p and Taska.ad(p, n, egesz(db, 1, 1000000) or 0) or false end)
exports('targyEl', function(id, n, db) local p = Jatekos[tonumber(id)] return p and Taska.elvesz(p, n, egesz(db, 1, 1000000) or 0) or false end)
exports('targyDb', function(id, n) local p = Jatekos[tonumber(id)] return p and Taska.db(p, n) or 0 end)
