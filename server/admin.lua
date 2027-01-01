-- Admin menü és parancsok. Minden kérésnél a szerver nézi meg, admin-e a játékos. Az első admint a szerver ablakában add meg:  rradmin <játékos id>
Admin = {}

local function valasz(id, s)
    if id == 0 then return print('[RealRPG] ' .. s) end
    TriggerClientEvent('rr:uzen', id, s)
end

local function admin(nev, leiras, fn)
    RegisterCommand(nev, function(id, args)
        local p = Jatekos[id]
        if id ~= 0 and not (p and p.admin) then return p and Uzen(p, 'Ehhez nincs jogod.', 'hiba') end
        if fn(id, args, p) == false then valasz(id, 'Így használd: ' .. leiras) end
    end, false)
end

RegisterCommand('rradmin', function(id, args)
    if id ~= 0 then return end  -- csak a szerver ablakából
    local q = Jatekos[tonumber(args[1])]
    if not q then return valasz(0, 'Így használd: rradmin <játékos id>. A játékosnak bent kell lennie.') end
    q.admin = not q.admin
    VimpDbQuery('UPDATE rr_karakter SET admin = ? WHERE licenc = ?', { q.admin and 1 or 0, q.licenc })
    valasz(0, q.nev .. (q.admin and ' mostantól admin.' or ' már nem admin.'))
    TriggerClientEvent('rr:adminJog', q.id, q.admin)
    Uzen(q, q.admin and ('Mostantól admin vagy. Menü: %s, noclip: %s'):format(Config.adminBillentyu.menu, Config.adminBillentyu.noclip) or 'Már nem vagy admin.')
end, false)

admin('hely', '/hely vagy /hely <azonosító>. Az elsőnél 80 méteren belül kell lennie egy helynek.', function(id, args, p)
    if not p then return false end
    local azon = args[1]
    -- Azonosító nélkül a legközelebbi helyet teszi oda, ahol állsz
    if not azon then
        local c, d0 = GetEntityCoords(GetPlayerPed(id)), 80.0
        for _, x in ipairs(Helyek) do
            local d = tav2(x.x, x.y, c.x, c.y)
            if d < d0 then azon, d0 = x.id, d end
        end
        if not azon then return false end
    end
    local h = HelyId[azon]
    if not h and azon ~= 'kezdohely' then return false end
    local ped = GetPlayerPed(id)
    local c, irany = GetEntityCoords(ped), math.deg(GetEntityHeading(ped)) % 360
    VimpDbQuery('INSERT OR REPLACE INTO rr_hely (id, x, y, z, h) VALUES (?, ?, ?, ?, ?)', { azon, c.x, c.y, c.z, irany })
    if h then h.x, h.y, h.z, h.h = c.x, c.y, c.z, irany Atirt[azon] = { x = c.x, y = c.y, z = c.z, h = irany } else Kezdohely = { x = c.x, y = c.y, z = c.z, h = irany } end
    HelyekMindenkinek()
    valasz(id, (h and h.nev or 'Kezdőhely') .. ' mostantól itt van.')
end)

admin('helyek', '/helyek [fajta]  Például: /helyek bank', function(id, args)
    local c = id ~= 0 and GetEntityCoords(GetPlayerPed(id)) or { x = 0, y = 0 }
    local l = {}
    for _, h in ipairs(Helyek) do if not args[1] or h.tipus == args[1] then l[#l + 1] = { h, tav2(h.x, h.y, c.x, c.y) } end end
    table.sort(l, function(a, b) return a[2] < b[2] end)
    for i = 1, math.min(#l, 12) do
        local h = l[i][1]
        local s = ('%s: %s  (%.0f, %.0f)%s'):format(h.id, h.nev, h.x, h.y, h.z and '' or '  térképes')
        if id == 0 then print(s) else TriggerClientEvent('chat:addMessage', id, { color = { 255, 122, 162 }, args = { s } }) end
    end
end)

admin('pult', '/pult  Egy bolt 60 méteres körzetében: ide teszi az eladót és a pultot, arra nézve, amerre te.', function(id, _, p)
    if not p then return false end
    local ped = GetPlayerPed(id)
    local c, leg, d0 = GetEntityCoords(ped), nil, 60.0
    for _, d in pairs(Vilag.dolgok) do
        if d.fajta == 'bolt' then
            local h = HelyId[d.hely]
            local t = math.min(tav2(h.x, h.y, c.x, c.y), tav2(d.x, d.y, c.x, c.y))
            if t < d0 then leg, d0 = d, t end
        end
    end
    if not leg then return false end
    local h = math.deg(GetEntityHeading(ped)) % 360
    VimpDbQuery('INSERT OR REPLACE INTO rr_pult (id, x, y, z, h) VALUES (?, ?, ?, ?, ?)', { leg.mentes, c.x, c.y, c.z - 1.0, h })
    Vilag.valt(leg.id, { x = c.x, y = c.y, z = c.z - 1.0, h = h })
    valasz(id, leg.nev .. ': az eladó mostantól itt áll. Lépj hátrébb egyet.')
end)

admin('tphely', '/tphely <azonosító>', function(id, args, p)
    local h = args[1] == 'kezdohely' and Kezdohely or HelyId[args[1] or '']
    if not p or not h then return false end
    TriggerClientEvent('rr:vidd', id, { x = h.x, y = h.y, z = h.z, h = h.h })
end)

admin('karakter', '/karakter [id]', function(id, args)
    local q = Jatekos[tonumber(args[1]) or id]
    if not q then return false end
    Kinezet.nyit(q)
end)

admin('targyak', '/targyak <névrészlet>  Például: /targyak pisz', function(id, args)
    if not args[1] then return false end
    local l = {}
    for n, d in pairs(Targyak) do if n:find(args[1], 1, true) or d.nev:lower():find(args[1]:lower(), 1, true) then l[#l + 1] = n .. ': ' .. d.nev end end
    table.sort(l)
    for i = 1, math.min(#l, 12) do if id == 0 then print(l[i]) else TriggerClientEvent('chat:addMessage', id, { color = { 255, 122, 162 }, args = { l[i] } }) end end
end)

-- Napló és tiltás ----------------------------------------------------------------------------------------------
local function naplo(p, mit)
    local ki = p and p.nev or 'Szerver ablak'
    VimpDbQuery('INSERT INTO rr_naplo (mikor, ki, mit) VALUES (?, ?, ?)', { os.time(), ki, mit })
    VimpDbQuery('DELETE FROM rr_naplo WHERE id <= (SELECT MAX(id) FROM rr_naplo) - 2000')
    print(('[RealRPG admin] %s: %s'):format(ki, mit))
end

-- A kitiltott játékosnak szóló szöveg, vagy nil
function Tiltva(licenc)
    local t = Db.sor('SELECT * FROM rr_tiltas WHERE licenc = ?', { licenc })
    if not t then return nil end
    if t.meddig > 0 and t.meddig <= os.time() then
        VimpDbQuery('DELETE FROM rr_tiltas WHERE licenc = ?', { licenc })
        return nil
    end
    return ('RealRPG: ki vagy tiltva%s. Indok: %s'):format(t.meddig > 0 and os.date(' eddig: %Y.%m.%d. %H:%M', t.meddig) or ' véglegesen', t.ok)
end

AddEventHandler('playerConnecting', function(_, visszautasit)
    local licenc = GetPlayerIdentifierByType(source, 'license')
    local miert = licenc and Tiltva(licenc)
    if miert then
        visszautasit(miert)
        CancelEvent()
    end
end)

-- Műveletek: fn(p, a, b, c). p az admin, vagy nil a szerver ablakából. Hamis: rossz adat. Szöveg: ez kerül a naplóba.
local M = {}
local IDOJARAS = { 'am_sunny', 'am_clear', 'am_clouds', 'am_overcast', 'am_fog', 'am_drizzle', 'am_rain', 'am_thunder_storm', 'am_hurricane' }
local NEV = {}
for _, n in ipairs(JarmuNevek) do NEV[n] = true end

local function kit(a) return Jatekos[egesz(a, 1, 100000) or 0] end
local function szoveg(s, hossz)
    s = tostring(s or ''):gsub('[%c]', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    if s == '' then return nil end
    local vege = utf8.offset(s, hossz + 1)
    return utf8.len(s) and (vege and s:sub(1, vege - 1) or s) or nil
end
local function hol(id) local c = GetEntityCoords(GetPlayerPed(id)) return { x = c.x, y = c.y, z = c.z } end
local function kliens(p, mit, ...) TriggerClientEvent('rr:adminKliens', p.id, mit, ...) end

-- Saját magának: a játéka csinálja
for _, m in ipairs({ 'noclip', 'jeloles', 'vissza', 'lathatatlan', 'halhatatlan', 'javit', 'forgat' }) do
    M[m] = function(p) if not p then return false end kliens(p, m) end
end
function M.pottest(p, fajta)
    if not p or not Kamion.potkocsik[fajta or ''] then return false end
    kliens(p, 'pottest', fajta)
end
function M.gyogyitMagam(p) if not p then return false end return M.gyogyit(p, p.id) end
function M.karakter(p) if not p then return false end Kinezet.nyit(p) end
function M.tp(p, x, y, z)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not p or not x or not y or x ~= x or y ~= y or math.abs(x) > 20000 or math.abs(y) > 20000 then return false end
    TriggerClientEvent('rr:vidd', p.id, { x = x, y = y, z = z, auto = true })
end
function M.helyre(p, id)
    local h = id == 'kezdohely' and Kezdohely or HelyId[id or '']
    if not p or not h then return false end
    TriggerClientEvent('rr:vidd', p.id, { x = h.x, y = h.y, z = h.z, h = h.h, auto = true })
end

-- Játékosok
function M.menj(p, id)
    local q = kit(id)
    if not p or not q or q == p then return false end
    SetPlayerRoutingBucket(p.id, GetPlayerRoutingBucket(q.id))
    local c = hol(q.id)
    TriggerClientEvent('rr:vidd', p.id, { x = c.x + 1.2, y = c.y, z = c.z + 0.3, auto = false })
    return 'odament hozzá: ' .. q.nev
end
function M.hozd(p, id)
    local q = kit(id)
    if not p or not q or q == p then return false end
    if q.halott then Uzen(p, 'Eszméletlen. Előbb gyógyítsd meg.', 'hiba') return end
    q.elozo = hol(q.id)
    local c = hol(p.id)
    TriggerClientEvent('rr:vidd', q.id, { x = c.x + 1.2, y = c.y, z = c.z + 0.3 })
    Uzen(q, 'Egy admin magához hívott.')
    return 'magához hozta: ' .. q.nev
end
function M.visszavisz(p, id)
    local q = kit(id)
    if not q then return false end
    if not q.elozo then if p then Uzen(p, 'Nem hozta el senki.', 'hiba') end return end
    TriggerClientEvent('rr:vidd', q.id, q.elozo)
    q.elozo = nil
    return 'visszavitte: ' .. q.nev
end
function M.fagyaszt(p, id)
    local q = kit(id)
    if not q then return false end
    q.fagyott = not q.fagyott
    TriggerClientEvent('rr:fagyaszt', q.id, q.fagyott)
    Uzen(q, q.fagyott and 'Egy admin megállított.' or 'Mehetsz tovább.')
    return (q.fagyott and 'megállította: ' or 'elengedte: ') .. q.nev
end
function M.gyogyit(p, id)
    local q = kit(id)
    if not q then return false end
    if q.halott then
        q.halott = nil
        Frakcio.ebredt(q)
        TriggerClientEvent('rr:feleled', q.id, false)
    end
    q.ehseg, q.szomj = 100, 100
    Allapot(q)
    TriggerClientEvent('rr:gyogyit', q.id, 100)
    if q ~= p then Uzen(q, 'Egy admin meggyógyított.') end
    return 'meggyógyította: ' .. q.nev
end
function M.adpenz(p, id, db, hova)
    local q, n = kit(id), egesz(db, 1, 10000000)
    if not q or not n then return false end
    if not Penz.ad(q, hova == 'bank' and 'bank' or 'cash', n, 'Admin') then return p and Uzen(p, 'Nem fér el nála.', 'hiba') end
    Ment(q)
    Uzen(q, ('Kaptál: %s'):format(penz(n)))
    return ('pénzt adott: %s, %s%s'):format(q.nev, penz(n), hova == 'bank' and ' (bank)' or '')
end
function M.elpenz(p, id, db, honnan)
    local q, n = kit(id), egesz(db, 1, 10000000)
    if not q or not n then return false end
    if not Penz.el(q, honnan == 'bank' and 'bank' or 'cash', n, 'Admin') then return p and Uzen(p, 'Nincs ennyi pénze.', 'hiba') end
    Ment(q)
    return ('pénzt vett el: %s, %s%s'):format(q.nev, penz(n), honnan == 'bank' and ' (bank)' or '')
end
function M.adtargy(p, id, n, db)
    local q, t = kit(id), type(n) == 'string' and Targyak[n]
    db = egesz(db or 1, 1, 1000)
    if not q or not t or not db then return false end
    if not Taska.ad(q, n, db) then return p and Uzen(p, 'Nem fér el nála.', 'hiba') end
    return ('tárgyat adott: %s, %s, %d db'):format(q.nev, t.nev, db)
end
function M.kirug(p, id, ok)
    local q = kit(id)
    if not q or q == p then return false end
    ok = szoveg(ok, 120) or 'nem adtak meg indokot'
    DropPlayer(q.id, 'RealRPG: kirúgtak a szerverről. Indok: ' .. ok)
    return ('kirúgta: %s. Indok: %s'):format(q.nev, ok)
end
function M.tilt(p, id, napok, ok)
    local q, n = kit(id), egesz(napok, 0, 3650)
    if not q or q == p or not n then return false end
    ok = szoveg(ok, 120) or 'nem adtak meg indokot'
    VimpDbQuery('INSERT OR REPLACE INTO rr_tiltas (licenc, nev, ok, meddig, ki, mikor) VALUES (?, ?, ?, ?, ?, ?)',
        { q.licenc, q.nev, ok, n > 0 and os.time() + n * 86400 or 0, p and p.nev or 'Szerver ablak', os.time() })
    DropPlayer(q.id, Tiltva(q.licenc))
    return ('kitiltotta: %s, %s. Indok: %s'):format(q.nev, n > 0 and n .. ' nap' or 'végleg', ok)
end
function M.felold(p, nev)
    local t = type(nev) == 'string' and Db.sor('SELECT * FROM rr_tiltas WHERE nev = ? OR licenc = ?', { nev, nev })
    if not t then return false end
    VimpDbQuery('DELETE FROM rr_tiltas WHERE licenc = ?', { t.licenc })
    return 'feloldotta: ' .. t.nev
end

-- Szolgálat: fr = 'rendor', 'mento', vagy 'nincs'
function M.frakcio(p, id, fr, rang)
    local q = kit(id)
    if not q then return false end
    if fr == 'nincs' then
        Frakcio.beallit(q.licenc, q.nev, nil)
        return 'elvette a szolgálatát: ' .. q.nev
    end
    if type(fr) ~= 'string' or not Frakciok[fr] then return false end
    rang = kozt(egesz(rang or 1, 1, 20) or 1, 1, #Frakciok[fr].rangok)
    Frakcio.beallit(q.licenc, q.nev, fr, rang)
    return ('szolgálatba osztotta: %s, %s, %s'):format(q.nev, Frakciok[fr].nev, Frakciok[fr].rangok[rang][1])
end
function M.szabadit(p, id)
    local q = kit(id)
    if not q or not q.egyeb.borton then return false end
    Frakcio.szabadit(q)
    return 'kiengedte a börtönből: ' .. q.nev
end

-- Megfigyelés: a szerver küldi, mi van a másik körül, és fél másodpercenként azt is, hol jár
local figyel = {}
local function figyelVege(id)
    if not figyel[id] then return end
    figyel[id] = nil
    VimpSpectate(id, nil)
    TriggerClientEvent('rr:figyelVege', id)
end
function M.megfigyel(p, id)
    if not p then return false end
    if figyel[p.id] then figyelVege(p.id) return end
    local q = kit(id)
    if not q or q == p then return false end
    if GetPlayerRoutingBucket(q.id) ~= GetPlayerRoutingBucket(p.id) then return Uzen(p, 'Most a karakterkészítőben van.', 'hiba') end
    figyel[p.id] = q.id
    VimpSpectate(p.id, q.id)
    TriggerClientEvent('rr:figyel', p.id, q.id, q.nev, hol(q.id))
    return 'megfigyeli: ' .. q.nev
end
Kapu('rr:figyelVege', 0, function(p) figyelVege(p.id) end)
CreateThread(function()
    while true do
        Wait(500)
        for id, q in pairs(figyel) do
            if Jatekos[id] and Jatekos[q] then TriggerClientEvent('rr:figyelHol', id, hol(q)) else figyelVege(id) end
        end
    end
end)

-- Járművek
function M.auto(p, nev)
    if not p or type(nev) ~= 'string' then return false end
    nev = nev:lower()
    local modell
    for _, f in ipairs(Autok) do for _, a in ipairs(f.lista) do if a.modell == nev then modell = a.nev end end end
    if not modell and not NEV[nev] then return false end
    local r = ('ADM%04d'):format(math.random(0, 9999))
    p.adminAutok = p.adminAutok or {}
    p.adminAutok[r] = true
    Auto.kihoz(p, { rendszam = r, modell = nev, modellnev = not modell and nev or nil, tank = 100, nev = modell or nev })
    return 'autót hívott: ' .. (modell or nev)
end
function M.tankol(p)
    local v = p and GetVehiclePedIsIn(GetPlayerPed(p.id), false) or 0
    if v == 0 then return p and Uzen(p, 'Ülj be az autóba.', 'hiba') end
    local r = (GetVehicleNumberPlateText(v) or ''):gsub('%s', ''):upper()
    if r == '' then return end
    Auto.tank[r] = 100
    TriggerClientEvent('rr:tele', p.id, r, 100)
end
-- Amiben ül, vagy a legközelebbi
function M.torolauto(p)
    if not p then return false end
    local ped = GetPlayerPed(p.id)
    local v, c, d0 = GetVehiclePedIsIn(ped, false), GetEntityCoords(ped), 8.0
    if v == 0 then
        for _, x in ipairs(GetAllVehicles()) do
            local d = #(GetEntityCoords(x) - c)
            if d < d0 then v, d0 = x, d end
        end
    end
    if v == 0 then return Uzen(p, 'Nincs autó a közelben.', 'hiba') end
    local r = (GetVehicleNumberPlateText(v) or ''):gsub('%s', ''):upper()
    DeleteEntity(v)
    -- Akié, annak visszakerül a garázsába
    if r ~= '' then
        Parkolas.be(r)
        VimpDbQuery('UPDATE rr_jarmu SET tank = ? WHERE rendszam = ?', { Auto.tank[r] or 50, r })
        Auto.tank[r], Auto.nyitott[r] = nil, nil
    end
    return 'eltüntetett egy autót: ' .. r
end

-- Szerver
function M.kozlemeny(p, s)
    s = szoveg(s, 200)
    if not s then return false end
    TriggerClientEvent('rr:kozlemeny', -1, s)
    return 'közlemény: ' .. s
end
function M.ido(p, s)
    local o, pc = tostring(s):match('^(%d%d?):(%d%d)$')
    o, pc = tonumber(o), tonumber(pc)
    if not o or o > 23 or pc > 59 then return false end
    SetConvar('vimp_time', ('%02d:%02d'):format(o, pc))
    return ('idő: %02d:%02d'):format(o, pc)
end
function M.idojaras(p, s)
    for _, w in ipairs(IDOJARAS) do
        if w == s then
            SetConvar('vimp_weather', w)
            return 'időjárás: ' .. w
        end
    end
    return false
end

-- A menü ---------------------------------------------------------------------------------------------------------------
local function menu(p, friss)
    local c = hol(p.id)
    local d = { friss = friss, en = p.id, jatekosok = {} }
    for id, q in pairs(Jatekos) do
        local h = hol(id)
        d.jatekosok[#d.jatekosok + 1] = { id = id, nev = q.nev, fiok = GetPlayerName(id) or '', kp = Taska.db(q, 'money'), bank = q.bank, tav = math.floor(tav2(h.x, h.y, c.x, c.y)),
            halott = q.halott and true or false, fagyott = q.fagyott or false, frakcio = q.frakcio, rang = q.rang, borton = q.egyeb.borton ~= nil, admin = q.admin, elozo = q.elozo ~= nil, elet = GetEntityHealth(GetPlayerPed(id)) }
    end
    table.sort(d.jatekosok, function(a, b) return a.id < b.id end)
    d.tiltasok = Db.sorok('SELECT licenc, nev, ok, meddig, ki FROM rr_tiltas ORDER BY mikor DESC LIMIT 100')
    d.naplo = Db.sorok('SELECT mikor, ki, mit FROM rr_naplo ORDER BY id DESC LIMIT 80')
    d.bunlap = Db.sorok('SELECT mikor, ki, mit FROM rr_bunlap ORDER BY id DESC LIMIT 120')
    d.gazdasag = Gazdasag.lap()
    d.frakciok = {}
    for _, k in ipairs({ 'rendor', 'mento' }) do
        local r = {}
        for i, x in ipairs(Frakciok[k].rangok) do r[i] = x[1] end
        d.frakciok[#d.frakciok + 1] = { id = k, nev = Frakciok[k].nev, rangok = r }
    end
    TriggerClientEvent('rr:lap', p.id, 'admin', d)
end

local FRISSUL = { frakcio = true, szabadit = true, fagyaszt = true, gyogyit = true, adpenz = true, elpenz = true, kirug = true, tilt = true, felold = true, visszavisz = true, kozlemeny = true, ido = true, idojaras = true }

local function tedd(p, mit, ...)
    local r = M[mit](p, ...)
    if type(r) == 'string' then naplo(p, r) end
    return r
end

Kapu('rr:adminMenu', 300, function(p)
    if p.admin then menu(p) end
end)
Kapu('rr:adminTedd', 100, function(p, mit, a, b, c, d)
    if not p.admin or type(mit) ~= 'string' or not M[mit] then return end
    if tedd(p, mit, a, b, c, d) == false then return Uzen(p, 'Ez így nem megy. Nézd meg, mit írtál be.', 'hiba') end
    if FRISSUL[mit] then
        SetTimeout(250, function() if Jatekos[p.id] == p and p.admin then menu(p, true) end end)
    end
end)

function Admin.kilep(p)
    figyelVege(p.id)
    for r in pairs(p.adminAutok or {}) do
        local v = Auto.keres(r)
        if v then DeleteEntity(v) end
        Auto.tank[r], Auto.nyitott[r] = nil, nil
    end
end

-- Ugyanezek parancsként. maradek: ettől a szótól a sor végéig egy szöveg.
local function parancs(nev, mit, leiras, maradek)
    admin(nev, leiras, function(id, args, p)
        local l = { table.unpack(args) }
        if maradek then
            l[maradek] = table.concat(args, ' ', maradek)
            for i = #l, maradek + 1, -1 do l[i] = nil end
        end
        local r = tedd(p, mit, table.unpack(l, 1, 4))
        if r == false then return false end
        if type(r) == 'string' then valasz(id, r:gsub('^%l', string.upper)) end
    end)
end
parancs('noclip', 'noclip', '/noclip')
parancs('tpm', 'jeloles', '/tpm')
parancs('vissza', 'vissza', '/vissza')
parancs('lathatatlan', 'lathatatlan', '/lathatatlan')
parancs('halhatatlan', 'halhatatlan', '/halhatatlan')
parancs('javit', 'javit', '/javit')
parancs('tp', 'tp', '/tp <x> <y> [z]')
parancs('menj', 'menj', '/menj <id>')
parancs('hozd', 'hozd', '/hozd <id>')
parancs('visszavisz', 'visszavisz', '/visszavisz <id>')
parancs('megfigyel', 'megfigyel', '/megfigyel <id>, a végén még egyszer')
parancs('fagyaszt', 'fagyaszt', '/fagyaszt <id>')
parancs('gyogyit', 'gyogyit', '/gyogyit <id>')
parancs('adpenz', 'adpenz', '/adpenz <id> <összeg> [bank]')
parancs('elpenz', 'elpenz', '/elpenz <id> <összeg> [bank]')
parancs('adtargy', 'adtargy', '/adtargy <id> <tárgy> [darab]')
parancs('frakcio', 'frakcio', '/frakcio <id> <rendor, mento vagy nincs> <rang>')
parancs('szabadit', 'szabadit', '/szabadit <id>')
parancs('kirug', 'kirug', '/kirug <id> <indok>', 2)
parancs('tilt', 'tilt', '/tilt <id> <nap, 0 = végleg> <indok>', 3)
parancs('felold', 'felold', '/felold <karakter neve>', 1)
parancs('auto', 'auto', '/auto <név>  Például: /auto sultan')
parancs('pottest', 'pottest', '/pottest <doboz, ponyvas, platos, tartaly, kontener, billencs, fustolo>')
parancs('torolauto', 'torolauto', '/torolauto')
parancs('kozlemeny', 'kozlemeny', '/kozlemeny <szöveg>', 1)
parancs('ido', 'ido', '/ido 21:30')
parancs('idojaras', 'idojaras', '/idojaras <' .. table.concat(IDOJARAS, ', ') .. '>')
admin('admin', '/admin', function(_, _, p) if not p then return false end menu(p) end)
