-- Kannabisz: cserepek a világban, adatbázisban tárolva. A növekedést csak a szerver számolja, percenként.
local T, A = Illegal.termesztes, Illegal.asztal
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_noveny (id INTEGER PRIMARY KEY AUTOINCREMENT, licenc TEXT NOT NULL, x REAL, y REAL, z REAL, no REAL NOT NULL DEFAULT 0, viz REAL NOT NULL DEFAULT 60, tap REAL NOT NULL DEFAULT 20,
    gond REAL NOT NULL DEFAULT 50, szaraz REAL NOT NULL DEFAULT 0, eretten REAL NOT NULL DEFAULT 0, metszve INTEGER NOT NULL DEFAULT 0, halott INTEGER NOT NULL DEFAULT 0)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_asztal (id INTEGER PRIMARY KEY AUTOINCREMENT, licenc TEXT NOT NULL, x REAL, y REAL, z REAL, h REAL)]])

local novenyek = {}   -- azonosító -> sor

local function fazis(n)
    if n.halott == 1 then return 0 end
    local f = 1
    for i, v in ipairs(T.fazisok) do if n.no >= v[1] then f = i end end
    return f
end
local function mutat(n) return { id = 'noveny:' .. n.id, fajta = 'noveny', x = n.x, y = n.y, z = n.z, fazis = fazis(n) } end
local function ment(n)
    VimpDbQuery('UPDATE rr_noveny SET no = ?, viz = ?, tap = ?, gond = ?, szaraz = ?, eretten = ?, metszve = ?, halott = ? WHERE id = ?', { n.no, n.viz, n.tap, n.gond, n.szaraz, n.eretten, n.metszve, n.halott, n.id })
end
local function torol(n)
    novenyek[n.id] = nil
    VimpDbQuery('DELETE FROM rr_noveny WHERE id = ?', { n.id })
    Vilag.torol('noveny:' .. n.id)
end
for _, n in ipairs(Db.sorok('SELECT * FROM rr_noveny')) do novenyek[n.id] = n Vilag.tesz(mutat(n)) end
for _, a in ipairs(Db.sorok('SELECT * FROM rr_asztal')) do Vilag.tesz({ id = 'asztal:' .. a.id, fajta = 'asztal', x = a.x, y = a.y, z = a.z, h = a.h }) end

-- 1-3: ilyen minőségű lesz
local function minoseg(n) return n.gond >= 78 and 3 or n.gond >= 48 and 2 or 1 end

local function lap(p, n, friss)
    TriggerClientEvent('rr:lap', p.id, 'noveny', { friss = friss, id = n.id, no = math.floor(math.min(1, n.no) * 100), viz = math.floor(n.viz), tap = math.floor(n.tap), gond = math.floor(n.gond),
        minoseg = minoseg(n), halott = n.halott == 1, erett = n.no >= 1 and n.halott == 0, metszheto = n.no < 1 and os.time() - n.metszve >= T.metszesPerc * 60, perc = math.ceil((1 - math.min(1, n.no)) * T.perc),
        kanna = Taska.db(p, 'grow_water') > 0, tapoldat = Taska.db(p, 'grow_fertiliser'), rendor = Frakcio.szolgal(p, 'rendor') })
end

-- A cserepet a táskából használva ülteti el. A játéka megmondja, hol van előtte sík talaj.
function Hasznalat.grow_pot(p) if T.be then TriggerClientEvent('rr:lerak', p.id, 'noveny') end end
function Hasznalat.work_station(p) TriggerClientEvent('rr:lerak', p.id, 'asztal') end

local function jopont(p, x, y, z)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y or not z or x ~= x or y ~= y or z ~= z then return nil end
    if #(GetEntityCoords(GetPlayerPed(p.id)) - vector3(x, y, z)) > 3.5 or GetPlayerRoutingBucket(p.id) ~= 0 then return nil end
    return x, y, z
end

Kapu('rr:ultet', 1000, function(p, x, y, z)
    x, y, z = jopont(p, x, y, z)
    if not x or not T.be then return end
    if Taska.db(p, 'grow_pot') < 1 then return end
    if Taska.db(p, 'weed_seed') < 1 then return Uzen(p, 'Mag is kell hozzá. A feketepiacon lehet venni.', 'hiba') end
    local db = 0
    for _, n in pairs(novenyek) do
        if n.licenc == p.licenc then db = db + 1 end
        if tav2(n.x, n.y, x, y) < T.koz and math.abs(n.z - z) < 3 then return Uzen(p, 'Túl közel van egy másik cserép.', 'hiba') end
    end
    if db >= T.legtobb then return Uzen(p, ('Legfeljebb %d növényed lehet.'):format(T.legtobb), 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Cserép a helyére', 2500, 'letesz' }, { 'Mag elültetése', 4000, 'ultet' }, { 'Föld igazgatása', 2500, 'ultet' } }, kesz = function()
        if Taska.db(p, 'grow_pot') < 1 or Taska.db(p, 'weed_seed') < 1 then return end
        Taska.elvesz(p, 'grow_pot', 1)
        Taska.elvesz(p, 'weed_seed', 1)
        local n = Db.sor('INSERT INTO rr_noveny (licenc, x, y, z) VALUES (?, ?, ?, ?) RETURNING *', { p.licenc, x, y, z })
        novenyek[n.id] = n
        Vilag.tesz(mutat(n))
        Ment(p)
        Bunlap(p, 'Kannabiszt ültetett')
        Uzen(p, 'Elültetted. Locsold rendszeresen, és metszd, hogy jobb legyen.')
    end })
end)

local function ott(p, id)
    local n = novenyek[egesz(id, 1, 1000000000) or 0]
    return n and Vilag.ott(p, 'noveny:' .. n.id, 'noveny', 3.5) and n
end
Kapu('rr:noveny', 300, function(p, id) local n = ott(p, id) if n then lap(p, n) end end)

local TESZ = {
    locsol = function(p, n)
        if Taska.db(p, 'grow_water') < 1 then return 'Locsolókanna kell hozzá.' end
        return { { 'Öntözés', 3500, 'locsol' } }, function() n.viz, n.szaraz = 100, 0 n.gond = math.min(100, n.gond + 1) end
    end,
    tapoz = function(p, n)
        if Taska.db(p, 'grow_fertiliser') < 1 then return 'Tápoldat kell hozzá.' end
        return { { 'Tápozás', 3500, 'tapoz' } }, function() if Taska.elvesz(p, 'grow_fertiliser', 1) then n.tap = 100 n.gond = math.min(100, n.gond + 4) end end
    end,
    metsz = function(p, n)
        if n.no >= 1 or os.time() - n.metszve < T.metszesPerc * 60 then return 'Most nem kell metszeni.' end
        return { { 'Metszés', 5000, 'metsz' } }, function() if os.time() - n.metszve >= T.metszesPerc * 60 then n.metszve = os.time() n.gond = math.min(100, n.gond + 9) end end
    end,
    betakarit = function(p, n)
        if n.no < 1 or n.halott == 1 then return 'Még nem érett be.' end
        return { { 'Ágak levágása', 4500, 'metsz' }, { 'Rügyek leszedése', 4500, 'metsz' } }, function()
            local mi, db = 'weed_bud' .. minoseg(n), math.floor(T.hozam[1] + (T.hozam[2] - T.hozam[1]) * n.gond / 100 + math.random() * 0.99)
            if Taska.fer(p, mi) < db then Uzen(p, 'Nem fér el nálad.', 'hiba') return end
            torol(n)
            Taska.ad(p, mi, db)
            Taska.ad(p, 'grow_pot', 1)
            if math.random(100) <= 55 then Taska.ad(p, 'weed_seed', math.random(1, 2)) end
            Ment(p)
            Bunlap(p, ('Kannabiszt szüretelt: %d adag'):format(db))
        end
    end,
    kias = function(p, n)
        return { { 'Növény kiszedése', 3000, 'letesz' } }, function() torol(n) if n.licenc == p.licenc then Taska.ad(p, 'grow_pot', 1) end end
    end,
    lefoglal = function(p, n)
        if not Frakcio.szolgal(p, 'rendor') then return 'Ezt csak rendőr teheti.' end
        return { { 'Bizonyíték rögzítése', 3000, 'ir' }, { 'Növény kiszedése', 3000, 'letesz' } }, function()
            torol(n)
            Penz.ad(p, 'bank', 40, 'Lefoglalt növény')
            local t = Db.sor('SELECT nev FROM rr_karakter WHERE licenc = ?', { n.licenc })
            Uzen(p, ('Lefoglaltad. A cserépen talált ujjlenyomat gazdája: %s'):format(t and t.nev or 'ismeretlen'))
            Bunlap(p, 'Rendőrként lefoglalt egy kannabisznövényt')
        end
    end,
}
Kapu('rr:novenyTedd', 600, function(p, id, mit)
    local n, fn = ott(p, id), type(mit) == 'string' and TESZ[mit]
    if not n or not fn then return end
    if n.halott == 1 and mit ~= 'kias' and mit ~= 'lefoglal' then return Uzen(p, 'Ez már elszáradt.', 'hiba') end
    if n.dolgozik and Jatekos[n.dolgozik] and Jatekos[n.dolgozik].folyamat then return Uzen(p, 'Valaki már ezen dolgozik.', 'hiba') end
    local l, kesz = fn(p, n)
    if type(l) == 'string' then return Uzen(p, l, 'hiba') end
    TriggerClientEvent('rr:lapZar', p.id, 'noveny')
    if Folyamat.indit(p, { lepesek = l, x = n.x, y = n.y, z = n.z, sugar = 4.0,
        kesz = function()
            if novenyek[n.id] ~= n then return end
            kesz()
            if novenyek[n.id] == n then
                ment(n)
                lap(p, n)
            end
        end,
        vege = function() n.dolgozik = nil end }) then n.dolgozik = p.id end
end)

-- Növekedés. 100-as skálán: víz és tápanyag fogy, a gondozottság ezek szerint változik.
function NovenyPerc()
    for _, n in pairs(novenyek) do
        if n.halott == 0 then
            local regi = fazis(n)
            n.viz, n.tap = math.max(0, n.viz - 100 / T.viz), math.max(0, n.tap - 100 / T.tap)
            if n.no >= 1 then
                n.eretten = n.eretten + 1
                if n.eretten > T.eretten then n.halott = 1 end
            elseif n.viz > 0 then
                n.szaraz = 0
                n.no = math.min(1, n.no + (n.tap > 0 and 1.0 or 0.75) / T.perc)
                n.gond = kozt(n.gond + (n.tap > 0 and n.viz > 25 and 0.25 or -0.15), 0, 100)
            else
                n.szaraz = n.szaraz + 1
                n.gond = math.max(0, n.gond - 1.2)
                if n.szaraz > T.szomjan then n.halott = 1 end
            end
            if fazis(n) ~= regi then Vilag.valt('noveny:' .. n.id, { fazis = fazis(n) }) end
        end
    end
end
CreateThread(function()
    local perc = 0
    while true do
        Wait(60000)
        perc = perc + 1
        NovenyPerc()
        if perc % 3 == 0 then for _, n in pairs(novenyek) do ment(n) end end
    end
end)
AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() then for _, n in pairs(novenyek) do ment(n) end end
end)

-- Munkaasztal ----------------------------------------------------------------------------------------------------------
Kapu('rr:asztalLe', 1000, function(p, x, y, z, h)
    x, y, z = jopont(p, x, y, z)
    h = tonumber(h)
    if not x or not h or h ~= h or Taska.db(p, 'work_station') < 1 then return end
    if Db.sor('SELECT COUNT(*) AS db FROM rr_asztal WHERE licenc = ?', { p.licenc }).db >= A.legtobb then return Uzen(p, ('Legfeljebb %d munkaasztalod lehet kint.'):format(A.legtobb), 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Munkaasztal összeállítása', 4000, 'letesz' } }, kesz = function()
        if not Taska.elvesz(p, 'work_station', 1) then return end
        local a = Db.sor('INSERT INTO rr_asztal (licenc, x, y, z, h) VALUES (?, ?, ?, ?, ?) RETURNING *', { p.licenc, x, y, z, h % 360 })
        Vilag.tesz({ id = 'asztal:' .. a.id, fajta = 'asztal', x = x, y = y, z = z, h = h % 360 })
        Ment(p)
    end })
end)

local function asztal(p, id) id = egesz(id, 1, 1000000000) return id and Vilag.ott(p, 'asztal:' .. id, 'asztal', 4.0) and id end
Kapu('rr:asztal', 300, function(p, id)
    id = asztal(p, id)
    if not id then return end
    local l = {}
    for k, r in pairs(Illegal.receptek) do
        for m = 1, 3 do
            local kell, legtobb = {}, r.legtobb
            for i, t in ipairs(r.kell) do
                local n = t[1]:gsub('#', m)
                local van = Taska.db(p, n)
                kell[i] = { n = n, db = t[2], van = van }
                legtobb = math.min(legtobb, van // t[2])
            end
            l[#l + 1] = { r = k, m = m, nev = r.nev, leiras = r.leiras, kell = kell, lesz = r.lesz[1]:gsub('#', m), leszDb = r.lesz[2], legtobb = legtobb }
        end
    end
    table.sort(l, function(a, b) if a.r ~= b.r then return a.r < b.r end return a.m > b.m end)
    local s = Db.sor('SELECT licenc FROM rr_asztal WHERE id = ?', { id })
    TriggerClientEvent('rr:lap', p.id, 'asztal', { id = id, receptek = l, sajat = s ~= nil and s.licenc == p.licenc, rendor = Frakcio.szolgal(p, 'rendor') })
end)

Kapu('rr:keszit', 800, function(p, id, recept, m, db)
    id = asztal(p, id)
    local r = type(recept) == 'string' and Illegal.receptek[recept]
    m, db = egesz(m, 1, 3), egesz(db, 1, r and r.legtobb or 1)
    if not id or not r or not m or not db then return end
    local function van() for _, t in ipairs(r.kell) do if Taska.db(p, (t[1]:gsub('#', m))) < t[2] * db then return false end end return true end
    if not van() then return Uzen(p, 'Nincs meg hozzá minden.', 'hiba') end
    local l = {}
    for i, s in ipairs(r.lepesek) do l[i] = { s[1], s[2] + r.darabonkent * (db - 1), s[3], s[4] } end
    TriggerClientEvent('rr:lapZar', p.id, 'asztal')
    local d = Vilag.dolgok['asztal:' .. id]
    Folyamat.indit(p, { lepesek = l, x = d.x, y = d.y, z = d.z, sugar = 4.5, kesz = function()
        if not van() then return end
        for _, t in ipairs(r.kell) do Taska.elvesz(p, t[1]:gsub('#', m), t[2] * db) end
        local mi = r.lesz[1]:gsub('#', m)
        if not Taska.ad(p, mi, r.lesz[2] * db) then
            local c = GetEntityCoords(GetPlayerPed(p.id))
            Taska.foldre(c, { n = mi, db = r.lesz[2] * db })
            Uzen(p, 'Nem fért el nálad, a földre tetted.', 'hiba')
        end
        Ment(p)
        Bunlap(p, ('%s: %s, %d db'):format(r.nev, Targyak[mi].nev, r.lesz[2] * db))
    end })
end)
Kapu('rr:asztalFel', 1000, function(p, id)
    id = asztal(p, id)
    local s = id and Db.sor('SELECT licenc FROM rr_asztal WHERE id = ?', { id })
    local rendor = Frakcio.szolgal(p, 'rendor')
    if not s or (s.licenc ~= p.licenc and not rendor) then return Uzen(p, 'Ez nem a tiéd.', 'hiba') end
    TriggerClientEvent('rr:lapZar', p.id, 'asztal')
    Folyamat.indit(p, { lepesek = { { 'Munkaasztal szétszedése', 4000, 'letesz' } }, kesz = function()
        if not Vilag.dolgok['asztal:' .. id] then return end
        if s.licenc == p.licenc and not Taska.ad(p, 'work_station', 1) then return Uzen(p, 'Nem fér el nálad.', 'hiba') end
        VimpDbQuery('DELETE FROM rr_asztal WHERE id = ?', { id })
        Vilag.torol('asztal:' .. id)
    end })
end)
