-- Boltrablás: eladó fegyverrel megfogva, riasztó, kassza marékonként, széf számzárral. Minden zsákmányt a szerver sorsol és ad ki.
Rablas = {}
local C = Illegal.rablas
local futo, legkozelebb, varosSzunet = {}, {}, 0   -- helyId -> rablás ; helyId -> mikortól lehet újra

for _, h in ipairs(Helyek) do
    if C.helyek[h.tipus] then
        local s = Vilag.pult('bolt:' .. h.id) or h
        Vilag.tesz({ id = 'bolt:' .. h.id, fajta = 'bolt', hely = h.id, nev = h.nev, x = s.x, y = s.y, z = s ~= h and s.z or nil, h = s ~= h and s.h or nil, mentes = 'bolt:' .. h.id })
    end
end

function Rablas.fut(helyId) return futo[helyId] ~= nil or (legkozelebb[helyId] or 0) - (C.szunetBolt - 5) * 60 > os.time() end

local function alarc(p)
    local k, le = p.egyeb.kinezet, p.egyeb.levett
    return type(k) == 'table' and k.mask ~= nil and not le.mask
end

local function vege(r)
    if futo[r.hely] ~= r then return end
    futo[r.hely] = nil
    legkozelebb[r.hely] = os.time() + C.szunetBolt * 60
    -- Aki a kasszához vagy a széfhez nyúlt, ujjlenyomatot hagyhatott
    local d = Vilag.dolgok[r.id]
    for licenc in pairs(r.nyult) do if math.random(100) <= Config.nyom.ujjEsely then Nyom.ujj(licenc, d.x, d.y, d.z) end end
    if r.hivas then SetTimeout(120000, function() Hivas.vege(r.hivas) end) end
    Vilag.valt(r.id, { allapot = 'utana', riaszt = false, nyitva = false, szef = false })
    SetTimeout(240000, function() if not futo[r.hely] then Vilag.valt(r.id, { allapot = false }) end end)
end

local function riaszt(r)
    if futo[r.hely] ~= r or r.riasztva then return end
    r.riasztva = true
    local d = Vilag.dolgok[r.id]
    Vilag.valt(r.id, { riaszt = true })
    r.hivas = Hivas.uj({ fr = 'rendor', szoveg = 'Boltrablás: ' .. d.nev, ki = 'Riasztó', x = d.x, y = d.y })
    for id in pairs(r.reszt) do
        local p = Jatekos[id]
        if p then
            Uzen(p, 'Megszólalt a riasztó!', 'hiba')
            if not alarc(p) then
                Frakcio.koroz(p.licenc, p.nev, 'Boltrablás (kamera)', 'Biztonsági kamera')
                Uzen(p, 'Nem volt rajtad maszk, a kamera felismert: körözés alatt állsz.', 'hiba')
            end
        end
    end
end

-- Aki nemrég nyúlt pénzhez egy másik rablásnál, az most nem kap részt
local function pihen(p, hely)
    local x = p.egyeb.rablas
    return type(x) == 'table' and x.mikor + C.szunetJatekos * 60 > os.time() and (x.hely ~= hely or not futo[hely])
end

Kapu('rr:rablas', 1000, function(p, id)
    local d = C.be and Vilag.ott(p, id, 'bolt', 9.0)
    if not d or not p.fegyver or C.nemFegyver[p.fegyver] then return end
    local r = futo[d.hely]
    if r then r.reszt[p.id] = true return end
    if Frakcio.szolgal(p, 'rendor') then return end
    if (legkozelebb[d.hely] or 0) > os.time() then return Uzen(p, 'Ezt a boltot nemrég rabolták ki, üres a kassza.', 'hiba') end
    if pihen(p, d.hely) then return Uzen(p, ('Nemrég raboltál. Húzd meg magad még %d percig.'):format(math.ceil((p.egyeb.rablas.mikor + C.szunetJatekos * 60 - os.time()) / 60)), 'hiba') end
    if varosSzunet > os.time() then return Uzen(p, 'Most túl nagy a készültség a városban. Várj pár percet.', 'hiba') end
    if Frakcio.letszam('rendor') < C.minRendor then return Uzen(p, ('Ehhez legalább %d rendőrnek szolgálatban kell lennie.'):format(C.minRendor), 'hiba') end
    varosSzunet = os.time() + C.szunetVaros * 60
    r = { szorzo = Gazdasag.rendorSzorzo[math.min(#Gazdasag.rendorSzorzo, Frakcio.letszam('rendor') + 1)], id = id, hely = d.hely, kezd = os.time(), reszt = { [p.id] = true }, kassza = C.marek, szef = 'zart', probak = C.szef.probak, szefMarek = C.szef.marek,
        kod = { math.random(0, C.szef.szamok - 1), math.random(0, C.szef.szamok - 1), math.random(0, C.szef.szamok - 1) }, elozmeny = {}, nyult = {} }
    futo[d.hely] = r
    Vilag.valt(id, { allapot = 'kez' })
    Bunlap(p, 'Boltrablás kezdete: ' .. d.nev)
    Uzen(p, 'Az eladó feltette a kezét. Siess, bármikor elérheti a riasztót!')
    if math.random(100) <= C.riasztasEsely then SetTimeout(math.random(C.riasztas[1], C.riasztas[2]) * 1000, function() riaszt(r) end) end
end)

local function rablo(p, id, tav)
    local d = Vilag.ott(p, id, 'bolt', tav or 5.0)
    local r = d and futo[d.hely]
    if not r then return nil end
    if pihen(p, d.hely) then Uzen(p, 'Nemrég raboltál, most csak falazhatsz.', 'hiba') return nil end
    p.egyeb.rablas = { mikor = os.time(), hely = d.hely }
    p.mentendo = true
    r.reszt[p.id], r.nyult[p.licenc] = true, true
    return r, d
end

local function fekete(p, r, a, b)
    local n = math.floor(math.random(a, b) * r.szorzo * Gazdasag.szorzoIllegal + 0.5)
    if not Taska.ad(p, 'black_money', n) then Uzen(p, 'Nem fér el nálad.', 'hiba') return 0 end
    Gazdasag.konyvel('Boltrablás (fekete)', n)
    return n
end

Kapu('rr:kassza', 800, function(p, id)
    local r, d = rablo(p, id)
    if not r or r.kassza < 1 then return end
    if r.kasszaKi then return Uzen(p, 'Valaki már a kasszánál van.', 'hiba') end
    local l, feszit = {}, not r.kasszaNyitva
    if feszit then
        if Taska.db(p, 'crowbar') > 0 then l[1] = { 'Kassza felfeszítése', 2500, 'feszit', { kor = 3 } }
        else l[1] = { 'Az eladó remegő kézzel nyitja a kasszát', 9000, 'kassza' } end
    end
    for _ = 1, r.kassza do l[#l + 1] = { 'Pénz kiszedése', 2200, 'kassza' } end
    local ossz = 0
    local ok = Folyamat.indit(p, { lepesek = l, x = d.x, y = d.y, z = d.z, sugar = 6.0,
        lepes = function(_, i)
            if futo[d.hely] ~= r then return false end
            if feszit and i == 1 then
                r.kasszaNyitva = true
                Vilag.valt(id, { nyitva = true })
                return
            end
            if r.kassza < 1 then return false end
            r.kassza = r.kassza - 1
            ossz = ossz + fekete(p, r, C.marekPenz[1], C.marekPenz[2])
        end,
        hiba = function() Uzen(p, 'Megcsúszott a feszítővas, próbáld újra.', 'hiba') if math.random(3) == 1 then riaszt(r) end end,
        vege = function()
            r.kasszaKi = nil
            if r.kassza < 1 then Vilag.valt(id, { kasszaUres = true }) end
            if ossz > 0 then Bunlap(p, ('Kassza: %s, %s'):format(penz(ossz), d.nev)) end
        end })
    if ok then r.kasszaKi = p.id end
end)

-- Széf: három gyűrű, a szerver minden próbára megmondja, melyik jó, melyik van közel. A kódot a játékos gépe sosem kapja meg.
local function szefLap(p, r, friss)
    TriggerClientEvent('rr:lap', p.id, 'szef', { friss = friss, id = r.id, szamok = C.szef.szamok, probak = r.probak, elozmeny = r.elozmeny })
end
Kapu('rr:szef', 600, function(p, id)
    local r, d = rablo(p, id)
    if not r or r.szef == 'ures' then return end
    if r.szef == 'zar' then return Uzen(p, 'A széf zárszerkezete beragadt, ehhez már nem férsz hozzá.', 'hiba') end
    if r.szef == 'zart' then return szefLap(p, r) end
    if r.szefKi then return Uzen(p, 'Valaki már a széfnél van.', 'hiba') end
    local l = {}
    for i = 1, r.szefMarek do l[i] = { 'Széf kiürítése', 3200, 'pakol' } end
    local ossz = 0
    if Folyamat.indit(p, { lepesek = l, x = d.x, y = d.y, z = d.z, sugar = 6.0,
        lepes = function()
            if futo[d.hely] ~= r or r.szefMarek < 1 then return false end
            r.szefMarek = r.szefMarek - 1
            ossz = ossz + fekete(p, r, C.szef.marekPenz[1], C.szef.marekPenz[2])
            local t = C.szef.targyak[math.random(#C.szef.targyak)]
            if math.random(100) <= t[2] then Taska.ad(p, t[1], 1) end
        end,
        vege = function()
            r.szefKi = nil
            if r.szefMarek < 1 then r.szef = 'ures' Vilag.valt(id, { szef = 'ures' }) end
            if ossz > 0 then Bunlap(p, ('Széf: %s, %s'):format(penz(ossz), d.nev)) end
        end }) then r.szefKi = p.id end
end)
Kapu('rr:szefProba', 900, function(p, id, a, b, c)
    local r = rablo(p, id)
    if not r or r.szef ~= 'zart' then return end
    local t = {}
    for i, v in ipairs({ a, b, c }) do
        v = egesz(v, 0, C.szef.szamok - 1)
        if not v then return end
        local k = math.abs(v - r.kod[i])
        k = math.min(k, C.szef.szamok - k)
        t[i] = { v = v, j = k == 0 and 'jo' or k <= 2 and 'kozel' or k <= 5 and 'langyos' or 'hideg' }
    end
    if #t ~= 3 then return end
    r.elozmeny[#r.elozmeny + 1] = t
    r.probak = r.probak - 1
    if t[1].j == 'jo' and t[2].j == 'jo' and t[3].j == 'jo' then
        r.szef = 'nyitva'
        Vilag.valt(id, { szef = 'nyitva' })
        TriggerClientEvent('rr:lapZar', p.id, 'szef')
        return Uzen(p, 'Kattant! Nyitva a széf.')
    end
    if r.probak < 1 then
        r.szef = 'zar'
        Vilag.valt(id, { szef = 'zar' })
        TriggerClientEvent('rr:lapZar', p.id, 'szef')
        Uzen(p, 'A zárszerkezet beragadt.', 'hiba')
        return riaszt(r)
    end
    szefLap(p, r, true)
end)

local IRANY = { 'észak', 'északkelet', 'kelet', 'délkelet', 'dél', 'délnyugat', 'nyugat', 'északnyugat' }
CreateThread(function()
    while true do
        Wait(2000)
        for _, r in pairs(futo) do
            local d, ott, elment = Vilag.dolgok[r.id], 0, nil
            for id in pairs(r.reszt) do
                local p = Jatekos[id]
                if p and not p.halott and not p.bilincs then
                    local c = GetEntityCoords(GetPlayerPed(id))
                    if tav2(c.x, c.y, d.x, d.y) < 60 then ott = ott + 1 else elment = c end
                end
            end
            if ott == 0 or os.time() - r.kezd > C.ido * 60 then
                if r.riasztva and elment then
                    local fok = math.deg(math.atan(elment.x - d.x, elment.y - d.y)) % 360
                    Hivas.hir('rendor', ('%s: a rablók %s felé menekülnek.'):format(d.nev, IRANY[math.floor((fok + 22.5) / 45) % 8 + 1]))
                end
                for id in pairs(r.reszt) do if Jatekos[id] then Uzen(Jatekos[id], 'A rablás véget ért. A fekete pénzt mosodában lehet tisztára mosni.') end end
                vege(r)
            end
        end
    end
end)
