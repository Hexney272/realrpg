-- Parkolás, kulcsok, lefoglalás.
-- Ha egy játékos autója nincs ott a szerver járművei között (újraindítás után, vagy mert rég nem járt arra senki), a parkolóhelyén marad:
-- aki a közelébe ér, annak a játéka kirakja, pontosan úgy, ahogy otthagyták. Amint valaki elvezeti, a VI:MP közös járműve lesz belőle.
Parkolas = {}
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_kulcs (rendszam TEXT NOT NULL, licenc TEXT NOT NULL, nev TEXT NOT NULL, PRIMARY KEY (rendszam, licenc))]])
local L = Config.lefoglalas
local kint = {}   -- rendszám -> { x, y, z, h, hiany, varj, mentve }

local function tomor(s) return type(s) == 'string' and s:gsub('%s', ''):upper() or '' end
local function vid(r) return 'parkolo:' .. r end

for _, s in ipairs(Db.sorok('SELECT rendszam, x, y, z, h FROM rr_jarmu WHERE kint = 1 AND x IS NOT NULL')) do
    kint[s.rendszam] = { x = s.x, y = s.y, z = s.z, h = s.h or 0, hiany = 99 }
end

-- Most jött ki a garázsból
function Parkolas.ki(r)
    Vilag.torol(vid(r))
    kint[r] = { varj = GetGameTimer() + 25000, hiany = 0 }
    VimpDbQuery('UPDATE rr_jarmu SET kint = 1, x = NULL WHERE rendszam = ?', { r })
end
-- Garázsba kerül
function Parkolas.be(r)
    kint[r] = nil
    Vilag.torol(vid(r))
    VimpDbQuery('UPDATE rr_jarmu SET kint = 0, x = NULL WHERE rendszam = ?', { r })
end
-- Hol áll, ha épp csak parkol (nincs a közös járművek között)
function Parkolas.hol(r)
    local d = Vilag.dolgok[vid(r)]
    return d and vector3(d.x, d.y, d.z) or nil
end
function Parkolas.ujra(r)
    local d = Vilag.dolgok[vid(r)]
    if d then Vilag.torol(d.id) Vilag.tesz(d) end
end
-- Bárhogyan is van kint: hol a kocsi
function Parkolas.keres(r)
    local v = Auto.keres(r)
    if v then return GetEntityCoords(v), v end
    return Parkolas.hol(r)
end

local function tulajnak(r, szoveg)
    local s = Db.sor('SELECT tulaj FROM rr_jarmu WHERE rendszam = ?', { r })
    for _, p in pairs(Jatekos) do if s and p.licenc == s.tulaj then Uzen(p, szoveg) end end
end

local function kor(mp)
    local most, van = GetGameTimer(), {}
    for _, v in ipairs(GetAllVehicles()) do
        local r = tomor(GetVehicleNumberPlateText(v))
        if kint[r] then van[r] = v end
    end
    for r, k in pairs(kint) do
        local v = van[r]
        if v then
            Vilag.torol(vid(r))
            local c = GetEntityCoords(v)
            if c.x ~= 0 or c.y ~= 0 then
                local d = k.x and math.sqrt((c.x - k.x) ^ 2 + (c.y - k.y) ^ 2 + (c.z - k.z) ^ 2) or 99
                k.x, k.y, k.z, k.h, k.hiany = c.x, c.y, c.z, math.deg(GetEntityHeading(v)) % 360, 0
                if d > 0.3 then k.menteni = true end
                if k.menteni and (mp % 20 == 0 or not k.mentve) then
                    k.menteni, k.mentve = false, true
                    VimpDbQuery('UPDATE rr_jarmu SET x = ?, y = ?, z = ?, h = ? WHERE rendszam = ?', { k.x, k.y, k.z, k.h, r })
                end
            end
        elseif not k.varj or most > k.varj then
            k.hiany = k.hiany + 1
            if k.hiany >= 3 and not Vilag.dolgok[vid(r)] then
                local s = Db.sor('SELECT allapot, nev FROM rr_jarmu WHERE rendszam = ?', { r })
                local ok, a = pcall(json.decode, s and s.allapot or 'null')
                if not k.x then
                    Parkolas.be(r)   -- nem is jött létre
                elseif ok and type(a) == 'table' and a.motor <= 0.01 or k.z < -2 then
                    Parkolas.be(r)
                    tulajnak(r, ('%s: a roncsot elszállították a garázsodba.'):format(s and s.nev or r))
                else
                    if Auto.nyitott[r] == nil then
                        Auto.nyitott[r] = false
                        TriggerClientEvent('rr:zar', -1, r, true)
                    end
                    Vilag.tesz({ id = vid(r), fajta = 'parkolo', r = r, x = k.x, y = k.y, z = k.z, h = k.h })
                end
            end
        end
    end
end
CreateThread(function()
    local mp = 0
    while true do
        Wait(2000)
        mp = mp + 2
        kor(mp)
    end
end)
function Parkolas.ment()
    for r, k in pairs(kint) do if k.x then VimpDbQuery('UPDATE rr_jarmu SET x = ?, y = ?, z = ?, h = ? WHERE rendszam = ?', { k.x, k.y, k.z, k.h, r }) end end
end
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then Parkolas.ment() end end)

-- A játékos játéka épp kirakja: kéri a kinézetét és a sérüléseit
Kapu('rr:parkoloAdat', 0, function(p, r)
    if type(r) ~= 'string' or not p.lat[vid(r)] then return end
    local s = Db.sor('SELECT * FROM rr_jarmu WHERE rendszam = ?', { r })
    if s then TriggerClientEvent('rr:parkoloAdat', p.id, r, { modell = '0x' .. s.modell:upper(), tank = Auto.tank[r] or s.tank, all = Auto.allapot(s) }) end
end)
-- Beült és vezeti: mostantól a közös jármű él tovább, a többiek saját példánya eltűnik
Kapu('rr:parkoloBeult', 500, function(p, r)
    local d = type(r) == 'string' and Vilag.dolgok[vid(r)]
    local k = d and kint[r]
    if not k or p.halott or p.bilincs then return end
    if #(GetEntityCoords(GetPlayerPed(p.id)) - vector3(d.x, d.y, d.z)) > 15 or (Auto.nyitott[r] == false and not Auto.kulcs(p, r)) then return end
    k.varj, k.hiany = GetGameTimer() + 12000, 0
    Auto.tank[r] = Auto.tank[r] or Db.sor('SELECT tank FROM rr_jarmu WHERE rendszam = ?', { r }).tank
    Vilag.torol(vid(r))
end)

-- Kulcsok -----------------------------------------------------------------------------------------------------------------
-- A tulaj, vagy akinek adott kulcsot
function Auto.kulcs(p, r)
    return Auto.tulaj(p, r) or type(r) == 'string' and Db.sor('SELECT j.* FROM rr_kulcs k JOIN rr_jarmu j ON j.rendszam = k.rendszam WHERE k.rendszam = ? AND k.licenc = ?', { r, p.licenc }) or nil
end

local function kulcsLap(p, friss)
    local d = { friss = friss, autok = {}, kolcson = Db.sorok('SELECT j.rendszam AS r, j.nev, c.nev AS tulaj, j.kint FROM rr_kulcs k JOIN rr_jarmu j ON j.rendszam = k.rendszam JOIN rr_karakter c ON c.licenc = j.tulaj WHERE k.licenc = ?', { p.licenc }), kozel = {} }
    for i, s in ipairs(Db.sorok('SELECT rendszam, nev, kint, foglalt FROM rr_jarmu WHERE tulaj = ? ORDER BY nev', { p.licenc })) do
        d.autok[i] = { r = s.rendszam, nev = s.nev, kint = s.kint == 1, foglalt = s.foglalt ~= nil, kulcsok = Db.sorok('SELECT licenc, nev FROM rr_kulcs WHERE rendszam = ? ORDER BY nev', { s.rendszam }) }
    end
    for _, q in ipairs(Kozelben(p, 5.0)) do d.kozel[#d.kozel + 1] = { id = q.id, nev = q.nev } end
    TriggerClientEvent('rr:lap', p.id, 'kulcsok', d)
end
Kapu('rr:kulcsok', 500, function(p) kulcsLap(p) end)
Kapu('rr:kulcsAd', 700, function(p, r, id)
    local s, q = Auto.tulaj(p, r), Jatekos[egesz(id, 1, 100000) or 0]
    if not s or s.ceges or not q or q == p then return end
    if #(GetEntityCoords(GetPlayerPed(p.id)) - GetEntityCoords(GetPlayerPed(q.id))) > 6 then return Uzen(p, 'Túl messze van.', 'hiba') end
    if Db.sor('SELECT COUNT(*) AS db FROM rr_kulcs WHERE rendszam = ?', { r }).db >= 5 then return Uzen(p, 'Egy autóhoz legfeljebb öt pótkulcs adható.', 'hiba') end
    VimpDbQuery('INSERT OR REPLACE INTO rr_kulcs (rendszam, licenc, nev) VALUES (?, ?, ?)', { r, q.licenc, q.nev })
    Uzen(p, ('%s kapott egy kulcsot ehhez: %s'):format(q.nev, s.nev))
    Uzen(q, ('%s adott neked egy kulcsot: %s, %s'):format(p.nev, s.nev, r))
    kulcsLap(p, true)
end)
Kapu('rr:kulcsEl', 500, function(p, r, licenc)
    local s = Auto.tulaj(p, r)
    if not s or s.ceges or type(licenc) ~= 'string' then return end
    VimpDbQuery('DELETE FROM rr_kulcs WHERE rendszam = ? AND licenc = ?', { r, licenc })
    for _, q in pairs(Jatekos) do if q.licenc == licenc then Uzen(q, ('%s visszavette a kulcsot: %s'):format(p.nev, r)) end end
    kulcsLap(p, true)
end)
-- Megmutatja a térképen
Kapu('rr:autoHol', 800, function(p, r)
    local s = Auto.kulcs(p, r)
    if not s or s.ceges then return end
    local c = Parkolas.keres(r) or kint[r] and kint[r].x and kint[r]
    if not c then return Uzen(p, 'Nincs kint, a garázsban áll.', 'hiba') end
    TriggerClientEvent('rr:autoHol', p.id, c.x, c.y, s.nev)
end)

-- Rendőrség: rendszám lekérése, lefoglalás ---------------------------------------------------------------------------------
function Parkolas.adatlap(r)
    local s = Db.sor('SELECT j.rendszam, j.nev, j.foglalt, c.nev AS tulaj, c.licenc FROM rr_jarmu j JOIN rr_karakter c ON c.licenc = j.tulaj WHERE j.rendszam = ?', { r })
    if not s then return { r = r } end
    return { r = r, nev = s.nev, tulaj = s.tulaj, foglalt = s.foglalt ~= nil, korozve = Db.sor('SELECT ok FROM rr_korozes WHERE licenc = ?', { s.licenc }) ~= nil }
end
-- A rendőr körüli autók
function Parkolas.kozel(p)
    local c, l, volt = GetEntityCoords(GetPlayerPed(p.id)), {}, {}
    local function be(r, hol)
        if r == '' or volt[r] or #(hol - c) > 9 then return end
        volt[r] = true
        local a = Parkolas.adatlap(r)
        a.tav = math.floor(#(hol - c) + 0.5)
        l[#l + 1] = a
    end
    for _, v in ipairs(GetAllVehicles()) do be(tomor(GetVehicleNumberPlateText(v)), GetEntityCoords(v)) end
    for r in pairs(kint) do local h = Parkolas.hol(r) if h then be(r, h) end end
    table.sort(l, function(a, b) return a.tav < b.tav end)
    return l
end
Kapu('rr:rendszam', 600, function(p, r)
    r = tomor(r)
    if not Frakcio.szolgal(p, 'rendor') or r == '' or #r > 8 then return end
    p.talalat = Parkolas.adatlap(r)
    Frakcio.tablet(p, true)
end)
Kapu('rr:lefoglal', 1000, function(p, r, dij, ok)
    r = tomor(r)
    dij = L.dijak[egesz(dij, 1, #L.dijak) or 0]
    ok = type(ok) == 'string' and utf8.len(ok) and ok:gsub('%c', ' '):sub(1, 120) or ''
    if not Frakcio.szolgal(p, 'rendor') or not dij then return end
    local c = Parkolas.keres(r)
    if not c or #(c - GetEntityCoords(GetPlayerPed(p.id))) > 10 then return Uzen(p, 'Túl messze van az autó.', 'hiba') end
    TriggerClientEvent('rr:lapZar', p.id, 'tablet')
    Folyamat.indit(p, { lepesek = { { 'Jegyzőkönyv', 3500, 'ir' }, { 'Vontató hívása', 3500, 'ir' } }, sugar = 10.0, kesz = function()
        local hol, v = Parkolas.keres(r)
        if not hol or #(hol - GetEntityCoords(GetPlayerPed(p.id))) > 14 then return end
        if v and GetPedInVehicleSeat(v, -1) ~= 0 then return Uzen(p, 'Ülnek benne, előbb szállítsd ki őket.', 'hiba') end
        if v then DeleteEntity(v) end
        local s = Db.sor('SELECT * FROM rr_jarmu WHERE rendszam = ?', { r })
        if s then
            VimpDbQuery('UPDATE rr_jarmu SET foglalt = ?, tank = ? WHERE rendszam = ?', { json.encode({ dij = dij, ok = ok, ki = p.nev, mikor = os.time() }), Auto.tank[r] or s.tank, r })
            Parkolas.be(r)
            Auto.tank[r], Auto.nyitott[r] = nil, nil
            tulajnak(r, ('Lefoglalták az autódat: %s. Az őrsön válthatod ki, %s.'):format(s.nev, penz(dij)))
        end
        Uzen(p, ('Elszállították: %s'):format(s and s.nev or r))
    end })
end)
-- Az őrsön: a játékos lefoglalt autói
function Parkolas.foglaltak(p)
    local l = {}
    for i, s in ipairs(Db.sorok('SELECT rendszam, nev, foglalt FROM rr_jarmu WHERE tulaj = ? AND foglalt IS NOT NULL', { p.licenc })) do
        local f = json.decode(s.foglalt)
        l[i] = { r = s.rendszam, nev = s.nev, dij = f.dij, ok = f.ok, mikor = f.mikor }
    end
    return l
end
Kapu('rr:kivalt', 900, function(p, helyId, r)
    local h = Ottvan(p, helyId)
    local s = h and h.tipus == 'rendorseg' and Auto.tulaj(p, r)
    if not s or s.ceges or not s.foglalt then return end
    if not Penz.el(p, 'bank', json.decode(s.foglalt).dij, 'Lefoglalt autók') then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
    VimpDbQuery('UPDATE rr_jarmu SET foglalt = NULL WHERE rendszam = ?', { r })
    Ment(p)
    Uzen(p, ('%s: kiváltottad, a garázsban vár.'):format(s.nev))
    Frakcio.szolgalatLap(p, h)
end)
