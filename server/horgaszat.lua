-- Horgászat. Hogy mikor harap, mi akad horogra és mi van a ládában, azt mindig a szerver sorsolja; a játékos gépe csak a küzdelmet játssza le.
local H = Horgasz
local szamlalo, telites = 0, {}
local megbizasok, merulesek, mbSzam, csonakok = {}, {}, 0, {}
local FEL = {}
for fajta, l in pairs(H.felszereles) do FEL[fajta] = {} for i, x in ipairs(l) do FEL[fajta][x[1]] = { i = i, nev = x[2], ar = x[3], hat = x[4], szint = x[5] } end end
local RENDEZETT = {}
for id in pairs(H.halak) do RENDEZETT[#RENDEZETT + 1] = id end
table.sort(RENDEZETT)
-- viz -> ritkaság -> { azonosítók }, külön a védettek
local VIZHAL, VEDETT = {}, {}
for v in pairs(H.vizek) do VIZHAL[v], VEDETT[v] = { {}, {}, {}, {}, {} }, {} end
for _, id in ipairs(RENDEZETT) do
    local h = H.halak[id]
    for _, v in ipairs(h.viz) do local t = h.vedett and VEDETT[v] or VIZHAL[v][h.r] t[#t + 1] = id end
end

local function adat(p)
    local a = p.egyeb.horg
    if type(a) ~= 'table' then a = {} p.egyeb.horg = a end
    a.xp, a.db = a.xp or 0, a.db or 0
    for _, n in ipairs({ 'kep', 'van', 'fel', 'rekord' }) do if type(a[n]) ~= 'table' then a[n] = {} end end
    for fajta, l in pairs(H.felszereles) do if not FEL[fajta][a.fel[fajta] or ''] then a.fel[fajta] = l[1][1] end end
    return a
end
local function hat(a, fajta) return FEL[fajta][a.fel[fajta]].hat end
local function pont(a)
    local p = HorgaszSzint(a.xp)
    for _, k in ipairs(H.kepessegek) do p = p - (a.kep[k] or 0) end
    return p
end
local function xpAd(p, a, n)
    local regi = HorgaszSzint(a.xp)
    a.xp, p.mentendo = math.min(a.xp + math.floor(n), 1000000), true
    local uj = HorgaszSzint(a.xp)
    if uj > regi then Uzen(p, ('Horgász: elérted a %d. szintet. Kaptál egy képességpontot.'):format(uj)) end
end
local function kuld(p, d) TriggerClientEvent('rr:horg', p.id, d or false) end
local function adVagyFoldre(p, n, db)
    if not Taska.ad(p, n, db) then
        Taska.foldre(GetEntityCoords(GetPlayerPed(p.id)), { n = n, db = db, m = Targyak[n].fegyver and { sz = GyariSzam() } or nil })
        return false
    end
    return true
end

-- Horgászat ---------------------------------------------------------------------------------------------------
-- A kiválasztott csali, vagy ha az elfogyott, a legjobb, ami nála van
local function csali(p, a)
    if Taska.db(p, 'csali_' .. a.fel.csali) > 0 then return a.fel.csali end
    local l = H.felszereles.csali
    for i = #l, 1, -1 do if Taska.db(p, 'csali_' .. l[i][1]) > 0 then return l[i][1] end end
end

function H.vege(p, szoveg)
    if not p.horg then return end
    p.horg = nil
    kuld(p)
    if szoveg then Uzen(p, szoveg, 'hiba') end
end
local function el(p, m)     -- igaz: közben abbamaradt
    if p.horg ~= m or not Jatekos[p.id] then return true end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if p.halott or p.bilincs or p.fegyver ~= 'fishingrod' or tav2(c.x, c.y, m.x, m.y) > 25 then H.vege(p, 'Behúztad a zsinórt.') return true end
end

function H.sorsol(a, viz)
    for n, l in pairs(H.ladak) do
        if math.random() * 100 < l.esely * (1 + (a.kep.orr or 0) * H.orrHatas) then return n, true end
    end
    local s, ossz = {}, 0
    for r, e in ipairs(H.esely[a.kep[viz] or 0]) do
        s[r] = #VIZHAL[viz][r] > 0 and e * (r >= 3 and 1 + hat(a, 'bot') * H.botHatas or 1) or 0
        ossz = ossz + s[r]
    end
    local n, r = math.random() * ossz, 1
    for i = 1, 5 do n = n - s[i] if n <= 0 then r = i break end end
    if r >= 3 and #VEDETT[viz] > 0 and math.random() * 100 < H.vedettEsely then return VEDETT[viz][math.random(#VEDETT[viz])] end
    return VIZHAL[viz][r][math.random(#VIZHAL[viz][r])]
end

Kapu('rr:horgKezd', 1200, function(p, viz)
    if not H.be or not H.vizek[viz] or p.horg or p.halott or p.folyamat or p.fegyver ~= 'fishingrod' then return end
    if GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then return Uzen(p, 'Vezetés közben nem megy.', 'hiba') end
    local a = adat(p)
    if not csali(p, a) then return Uzen(p, 'Nincs nálad csali. A horgászközpontban vehetsz.', 'hiba') end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    szamlalo = szamlalo + 1
    local m = { id = szamlalo, x = c.x, y = c.y, viz = viz, all = 'var' }
    p.horg = m
    kuld(p, { all = 'var', csali = H.felszereles.csali[FEL.csali[csali(p, a)].i][2], viz = H.vizek[viz] })
    local var = (H.kapas[1] + math.random() * (H.kapas[2] - H.kapas[1])) * (1 - FEL.csali[csali(p, a)].hat / 100)
    SetTimeout(math.floor(2200 + var * 1000), function()
        if el(p, m) then return end
        local cs = csali(p, a)
        if not cs then return H.vege(p, 'Elfogyott a csalid.') end
        Taska.elvesz(p, 'csali_' .. cs, 1)
        m.ablak = math.floor((H.bevagas[1] + math.random() * (H.bevagas[2] - H.bevagas[1])) * (1 + hat(a, 'horog') / 100) * 1000)
        m.all, m.mikor = 'kapas', GetGameTimer()
        kuld(p, { all = 'kapas', ms = m.ablak })
        SetTimeout(m.ablak + 900, function() if p.horg == m and m.all == 'kapas' then H.vege(p, 'Elszalasztottad a kapást.') end end)
    end)
end)

Kapu('rr:horgBevag', 200, function(p)
    local m = p.horg
    if not m or el(p, m) then return end
    if m.all == 'var' then return H.vege(p, 'Túl korán rántottad meg.') end
    if m.all ~= 'kapas' then return end
    local a = adat(p)
    m.hal, m.lada = H.sorsol(a, m.viz)
    local h = H.halak[m.hal]
    m.r = m.lada and 4 or h.r
    m.kg = m.lada and 20 or math.floor(h.kg * (0.6 + math.random() ^ 2 * 1.1) * 100 + 0.5) / 100
    m.all, m.mikor = 'harc', GetGameTimer()
    kuld(p, { all = 'harc', r = m.r, kg = m.kg, lada = m.lada, orso = hat(a, 'orso'), zsinor = hat(a, 'zsinor') })
end)

Kapu('rr:horgVeg', 300, function(p, jo, miert)
    local m = p.horg
    if not m or m.all ~= 'harc' or el(p, m) then return end
    if jo ~= true then return H.vege(p, miert == 'szakadt' and 'Elszakadt a zsinór!' or 'Leakadt a horogról.') end
    if GetGameTimer() - m.mikor < 2500 then return H.vege(p, 'Leakadt a horogról.') end  -- ennél gyorsabban nem lehet kihúzni
    local a = adat(p)
    if m.lada then
        H.vege(p)
        xpAd(p, a, H.xp[4])
        p.horgUtolso = 'lada'
        local fer = adVagyFoldre(p, m.hal, 1)
        Uzen(p, ('Ez nem hal! Kihúztál egy ládát: %s. %s'):format(H.ladak[m.hal].nev, fer and 'Az inventoryban kinyithatod.' or 'Nem fért el nálad, ott van a lábadnál.'))
        return Ment(p)
    end
    local h = H.halak[m.hal]
    m.all = 'dont'
    a.db = a.db + 1
    local rekord = m.kg > (a.rekord[m.hal] or 0)
    local elso = not a.rekord[m.hal]
    if rekord then a.rekord[m.hal] = m.kg end
    p.mentendo = true
    if H.versenyez then H.versenyez(p, m.r) end
    kuld(p, { all = 'dont', hal = m.hal, nev = h.nev, r = m.r, rit = H.ritkasag[m.r], kg = m.kg, ar = h.ar, vedett = h.vedett, rekord = rekord and not elso, elso = elso, xp = H.xp[m.r], fer = Taska.fer(p, 'hal_' .. m.hal) > 0 })
    SetTimeout(45000, function() if p.horg == m then H.dont(p, true) end end)
end)

function H.dont(p, tart)
    local m = p.horg
    if not m or m.all ~= 'dont' then return end
    local a, h = adat(p), H.halak[m.hal]
    if tart then
        if not Taska.ad(p, 'hal_' .. m.hal, 1) then Uzen(p, 'Nem fért el nálad, visszament a vízbe.', 'hiba')
        elseif h.vedett then Bunlap(p, 'Védett halat fogott: ' .. h.nev) end
    end
    xpAd(p, a, H.xp[m.r] * (tart and 1 or 1.5))
    H.vege(p)
end
Kapu('rr:horgDont', 300, function(p, tart) H.dont(p, tart == true) end)
Kapu('rr:horgMegse', 200, function(p) if p.horg and p.horg.all == 'dont' then H.dont(p, true) else H.vege(p) end end)

-- Horgászközpont ------------------------------------------------------------------------------------------------
local function lap(p, h, friss)
    local a = adat(p)
    local sz, tol, ig = HorgaszSzint(a.xp)
    local csalik = {}
    for _, c in ipairs(H.felszereles.csali) do local db = Taska.db(p, 'csali_' .. c[1]) if db > 0 then csalik[c[1]] = db end end
    local mb, mr = {}, {}
    for _, m in ipairs(megbizasok) do
        local l, kesz = {}, true
        for i, k in ipairs(m.kell) do local van = Taska.db(p, 'hal_' .. k[1]) l[i] = { k[1], k[2], van } if van < k[2] then kesz = false end end
        mb[#mb + 1] = { id = m.id, nev = m.nev, hova = m.hova, kell = l, ar = m.ar, kesz = kesz }
    end
    local en = p.horgMegb
    if en then local l = {} for i, k in ipairs(en.kell) do l[i] = { k[1], k[2], Taska.db(p, 'hal_' .. k[1]) } end en = { nev = en.nev, hova = en.hova, kell = l, ar = en.ar } end
    for _, m in ipairs(merulesek) do local f = H.merules.fajtak[m.f] mr[#mr + 1] = { id = m.id, nev = f[1], le = f[2], dij = f[3], lada = f[4] } end
    TriggerClientEvent('rr:lap', p.id, 'horgasz', { friss = friss, hely = h.id, nev = h.nev, bank = p.bank, cash = Taska.db(p, 'money'), szint = sz, xp = a.xp, tol = tol, ig = ig, pont = pont(a), db = a.db,
        kep = a.kep, van = a.van, fel = a.fel, rekord = a.rekord, csalik = csalik, bot = Taska.db(p, 'fishingrod') > 0, buvar = Taska.db(p, 'buvar') > 0,
        megbizasok = mb, megbizasom = en, merulesek = mr, merulok = p.horgMerul and H.merules.fajtak[p.horgMerul.f][1], csonak = csonakok[p.licenc] ~= nil, verseny = H.versenyLap and H.versenyLap(p) })
end
Kapu('rr:horgasz', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'horgasz')
    if h then lap(p, h) end
end)

local EGYEB = { bot = { 'fishingrod', 250 }, buvar = { 'buvar', 900 } }
Kapu('rr:horgVesz', 300, function(p, helyId, fajta, id, db)
    local h = Ottvan(p, helyId, 'horgasz')
    if not h or type(fajta) ~= 'string' then return end
    local a, e = adat(p), EGYEB[id] and fajta == 'egyeb' and EGYEB[id]
    local x = not e and FEL[fajta] and type(id) == 'string' and FEL[fajta][id]
    if not e and not x then return end
    db = fajta == 'csali' and egesz(db, 1, 100) or 1
    local ar = (e and e[2] or x.ar) * db
    if x and HorgaszSzint(a.xp) < x.szint then return Uzen(p, ('Ehhez %d. horgász szint kell.'):format(x.szint), 'hiba') end
    if x and fajta ~= 'csali' and (a.van[id] or x.i == 1) then return end
    local n = e and e[1] or fajta == 'csali' and 'csali_' .. id
    if n and Taska.fer(p, n) < db then return Uzen(p, 'Nem fér el nálad.', 'hiba') end
    if not (Penz.el(p, 'cash', ar, 'Horgászbolt') or Penz.el(p, 'bank', ar, 'Horgászbolt')) then return Uzen(p, 'Nincs rá elég pénzed.', 'hiba') end
    if n then Taska.ad(p, n, db) else a.van[id], a.fel[fajta], p.mentendo = true, id, true end
    if fajta == 'csali' and Taska.db(p, 'csali_' .. a.fel.csali) == 0 then a.fel.csali = id end
    lap(p, h, true)
end)

Kapu('rr:horgFel', 200, function(p, helyId, fajta, id)
    local h, a = Ottvan(p, helyId, 'horgasz'), adat(p)
    local x = h and type(fajta) == 'string' and FEL[fajta] and type(id) == 'string' and FEL[fajta][id]
    if not x or fajta ~= 'csali' and x.i > 1 and not a.van[id] then return end
    a.fel[fajta], p.mentendo = id, true
    lap(p, h, true)
end)

Kapu('rr:horgKep', 250, function(p, helyId, k)
    local h, a = Ottvan(p, helyId, 'horgasz'), adat(p)
    local van = false
    for _, n in ipairs(H.kepessegek) do if n == k then van = true end end
    if not h or not van or pont(a) < 1 or (a.kep[k] or 0) >= 5 then return end
    a.kep[k], p.mentendo = (a.kep[k] or 0) + 1, true
    lap(p, h, true)
end)

-- Megbízások ------------------------------------------------------------------------------------------------------
local ETTERMEK = {}
for _, h in pairs(HelyId) do if h.tipus == 'etterem' then ETTERMEK[#ETTERMEK + 1] = h end end
table.sort(ETTERMEK, function(a, b) return a.id < b.id end)
local ujMegbizas
function ujMegbizas()
    local f = H.megbizas.fajtak[math.random(#H.megbizas.fajtak)]
    local kell, ar, volt = {}, 0, {}
    for i = 2, #f do
        local l = {}
        for _, id in ipairs(RENDEZETT) do local x = H.halak[id] if x.r == f[i][1] and not x.vedett and not volt[id] and id ~= 'skeleton' then l[#l + 1] = id end end
        local id, db = l[math.random(#l)], math.random(f[i][2], f[i][3])
        volt[id] = true
        kell[#kell + 1], ar = { id, db }, ar + H.halak[id].ar * db
    end
    local suly = 0
    for _, k in ipairs(kell) do suly = suly + Targyak['hal_' .. k[1]].suly * k[2] end
    if suly > Config.taska.suly * 0.7 then return ujMegbizas() end     -- egyben elvihető legyen
    local hova = ETTERMEK[math.random(#ETTERMEK)]
    mbSzam = mbSzam + 1
    megbizasok[#megbizasok + 1] = { id = mbSzam, nev = f[1], kell = kell, ar = math.floor(ar * H.megbizas.szorzo + H.megbizas.plusz), hova = hova.nev, x = hova.x, y = hova.y }
    if #megbizasok > H.megbizas.legtobb then table.remove(megbizasok, 1) end
end
local function ujMerules()
    mbSzam = mbSzam + 1
    local f, van
    for _ = 1, 30 do
        f, van = math.random(#H.merules.fajtak), false
        for _, m in ipairs(merulesek) do if m.f == f then van = true end end
        if not van then break end
    end
    merulesek[#merulesek + 1] = { id = mbSzam, f = f }
    if #merulesek > H.merules.legtobb then table.remove(merulesek, 1) end
end
for _ = 1, H.megbizas.legtobb do ujMegbizas() end
for _ = 1, H.merules.legtobb do ujMerules() end

local function megbKuld(p) local m = p.horgMegb TriggerClientEvent('rr:horgMegb', p.id, m and { nev = m.nev, hova = m.hova, x = m.x, y = m.y } or false) end
Kapu('rr:horgMegbizas', 500, function(p, helyId, id)
    local h = Ottvan(p, helyId, 'horgasz')
    if not h then return end
    if id == false then p.horgMegb = nil megbKuld(p) return lap(p, h, true) end
    if p.horgMegb then return Uzen(p, 'Előbb fejezd be vagy mondd vissza a mostanit.', 'hiba') end
    for i, m in ipairs(megbizasok) do
        if m.id == id then
            p.horgMegb = table.remove(megbizasok, i)
            megbKuld(p)
            return lap(p, h, true)
        end
    end
    lap(p, h, true)
end)
Kapu('rr:horgAtad', 1000, function(p)
    local m = p.horgMegb
    if not m or p.halott then return end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if tav2(c.x, c.y, m.x, m.y) > 32 then return end
    for _, k in ipairs(m.kell) do
        local van = Taska.db(p, 'hal_' .. k[1])
        if van < k[2] then return Uzen(p, ('Még hiányzik: %s, %d db'):format(H.halak[k[1]].nev, k[2] - van), 'hiba') end
    end
    for _, k in ipairs(m.kell) do Taska.elvesz(p, 'hal_' .. k[1], k[2]) end
    p.horgMegb = nil
    megbKuld(p)
    local ar = Gazdasag.ber(m.ar)
    if not Penz.ad(p, 'cash', ar, 'Horgász megbízás') then Penz.ad(p, 'bank', ar, 'Horgász megbízás') end
    xpAd(p, adat(p), 250)
    Uzen(p, ('%s: átvették a halat, %s a fizetség.'):format(m.hova, penz(ar)))
    Ment(p)
end)

-- Merülés -----------------------------------------------------------------------------------------------------------
Hasznalat.buvar = function(p)
    p.buvar = not p.buvar or nil
    TriggerClientEvent('rr:buvar', p.id, p.buvar and H.merules.levego or false)
    Uzen(p, p.buvar and ('Felvetted a búvárfelszerelést. %d percig elég a levegő.'):format(H.merules.levego // 60) or 'Letetted a búvárfelszerelést.')
end
-- A helyet a játékos gépe keresi meg a közeli nyílt vízen; a szerver csak azt nézi, hogy jó távolságra van-e
Kapu('rr:horgMerul', 800, function(p, helyId, id, x, y)
    local h = Ottvan(p, helyId, 'horgasz')
    if not h then return end
    if id == false then p.horgMerul = nil TriggerClientEvent('rr:horgMerul', p.id, false) return lap(p, h, true) end
    x, y = tonumber(x), tonumber(y)
    if p.horgMerul then return Uzen(p, 'Már van egy merülésed.', 'hiba') end
    if Taska.db(p, 'buvar') < 1 then return Uzen(p, 'Ehhez búvárfelszerelés kell. Itt tudsz venni.', 'hiba') end
    if not x or not y or x ~= x or y ~= y then return Uzen(p, 'Innen most nem indul merülés. Próbáld egy másik kikötőből.', 'hiba') end
    local t = tav2(x, y, h.x, h.y)
    if t < H.merules.tav[1] - 40 or t > H.merules.tav[2] + 60 then return end
    for i, m in ipairs(merulesek) do
        if m.id == id then
            table.remove(merulesek, i)
            p.horgMerul = { f = m.f, x = x, y = y, mikor = os.time() }
            TriggerClientEvent('rr:horgMerul', p.id, { x = x, y = y, nev = H.merules.fajtak[m.f][1] })
            return lap(p, h, true)
        end
    end
end)
Kapu('rr:horgKincs', 1000, function(p)
    local m = p.horgMerul
    if not m or p.halott then return end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if tav2(c.x, c.y, m.x, m.y) > 9 or os.time() - m.mikor < 25 or GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then return end
    local f = H.merules.fajtak[m.f]
    p.horgMerul = nil
    TriggerClientEvent('rr:horgMerul', p.id, false)
    if type(f[3][1]) == 'string' then adVagyFoldre(p, f[3][1], math.random(f[3][2], f[3][3]))
    else
        local ar = Gazdasag.ber(math.random(f[3][1], f[3][2]))
        if not Penz.ad(p, 'cash', ar, 'Merülés') then Penz.ad(p, 'bank', ar, 'Merülés') end
    end
    if math.random() * 100 < f[4] * (1 + (adat(p).kep.orr or 0) * H.orrHatas) then
        adVagyFoldre(p, 'lada_hajos', 1)
        Uzen(p, 'Volt ott még egy lezárt hajósláda is.')
    end
    xpAd(p, adat(p), 600)
    Uzen(p, f[1] .. ': megvan, amiért lejöttél.')
    Ment(p)
end)

-- Csónakbérlés --------------------------------------------------------------------------------------------------------
local function csonakEl(l)
    local c = csonakok[l]
    if not c then return end
    csonakok[l] = nil
    Auto.nyitott[c.r], Auto.tank[c.r] = nil, nil
    local v = Auto.keres(c.r)
    if v then DeleteEntity(v) end
end
Kapu('rr:horgCsonak', 2000, function(p, helyId, x, y, z, fok)
    local h = Ottvan(p, helyId, 'horgasz')
    if not h then return end
    x, y, z, fok = tonumber(x), tonumber(y), tonumber(z), tonumber(fok)
    if not x or not y or not z or not fok or x ~= x or y ~= y or z ~= z or tav2(x, y, h.x, h.y) > 260 then return Uzen(p, 'Itt most nincs szabad víz a csónaknak.', 'hiba') end
    if csonakok[p.licenc] then csonakEl(p.licenc) end
    if not (Penz.el(p, 'cash', H.csonak.ar, 'Csónakbérlés') or Penz.el(p, 'bank', H.csonak.ar, 'Csónakbérlés')) then return Uzen(p, 'Nincs rá elég pénzed.', 'hiba') end
    local r = ('HAJ%04d'):format(math.random(0, 9999))
    csonakok[p.licenc] = { r = r, meddig = os.time() + H.csonak.perc * 60 }
    Auto.nyitott[r], Auto.tank[r] = true, 100
    TriggerClientEvent('rr:horgCsonak', p.id, { r = r, modell = H.csonak.modell, x = x, y = y, z = z, fok = fok })
    Uzen(p, ('Kibérelted: %s, %d percre.'):format(H.csonak.nev, H.csonak.perc))
end)

-- Halpiac ---------------------------------------------------------------------------------------------------------------
local function halAr(p, n)
    local h = n:sub(1, 4) == 'hal_' and H.halak[n:sub(5)]
    if h and h.vedett then return nil end
    local alap = h and h.ar or H.leletek[n]
    return alap and math.max(1, math.floor(alap * (1 + (adat(p).kep.alku or 0) * H.alkuHatas) * (1 - (telites[n] or 0)) * Gazdasag.szorzo + 0.5))
end
local function piac(p, h, friss)
    local l, vedett = {}, false
    for i = 1, Config.taska.hely do
        local v = p.taska[i]
        local ar = v and halAr(p, v.n)
        if v and Targyak[v.n].cimke == 'Védett hal' then vedett = true end
        if ar then
            local volt
            for _, x in ipairs(l) do if x.n == v.n then volt = x end end
            if volt then volt.db = volt.db + v.db else l[#l + 1] = { n = v.n, db = v.db, ar = ar, le = (telites[v.n] or 0) > 0.08 } end
        end
    end
    table.sort(l, function(a, b) return a.ar * a.db > b.ar * b.db end)
    TriggerClientEvent('rr:lap', p.id, 'halpiac', { friss = friss, hely = h.id, nev = h.nev, lista = l, vedett = vedett })
end
Kapu('rr:halpiac', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'halpiac')
    if h then piac(p, h) end
end)
Kapu('rr:halElad', 300, function(p, helyId, n)
    local h = Ottvan(p, helyId, 'halpiac')
    if not h then return end
    local nevek, ossz = {}, 0
    if n == true then for _, v in pairs(p.taska) do if v.n:sub(1, 4) == 'hal_' then nevek[v.n] = true end end
    elseif type(n) == 'string' then nevek[n] = true end
    for nev in pairs(nevek) do
        local db = Taska.db(p, nev)
        if halAr(p, nev) and db > 0 then
            -- Darabonként, mert minden eladott hal lejjebb viszi a következő árát
            local kap = 0
            for _ = 1, db do
                kap = kap + halAr(p, nev)
                telites[nev] = math.min(0.4, (telites[nev] or 0) + H.telites)
            end
            Taska.elvesz(p, nev, db)
            ossz = ossz + kap
        end
    end
    if ossz > 0 then
        if not Penz.ad(p, 'cash', ossz, 'Halpiac') then Penz.ad(p, 'bank', ossz, 'Halpiac') end
        Uzen(p, 'Eladva: ' .. penz(ossz))
        Ment(p)
    end
    piac(p, h, true)
end)

-- Kincsesláda -------------------------------------------------------------------------------------------------------------
-- A tartalom a nyitás pillanatában eldől és el van mentve: kilépés vagy szerverleállás után is megkapja, mire visszajön.
function H.huz(n)
    local l, ossz = H.ladak[n], 0
    for _, t in ipairs(l.tartalom) do ossz = ossz + t[4] end
    local ki = {}
    for i = 1, l.huzas do
        local x = math.random() * ossz
        for j, t in ipairs(l.tartalom) do
            x = x - t[4]
            if x <= 0 or j == #l.tartalom then ki[i] = { j, t[1], math.random(t[2], t[3]) } break end
        end
    end
    return ki
end
function H.kincsAd(p)
    local k = p.egyeb.kincs
    if type(k) ~= 'table' then return end
    p.egyeb.kincs, p.kincsMikor = nil, nil
    for _, t in ipairs(k) do
        if t[2] == 'money' then Gazdasag.konyvel('Kincsesláda', t[3]) elseif t[2] == 'black_money' then Gazdasag.konyvel('Kincsesláda (fekete)', t[3]) end
        if not adVagyFoldre(p, t[2], t[3]) then Uzen(p, ('Nem fért el nálad, a földre került: %s'):format(Targyak[t[2]].nev), 'hiba') end
    end
    TriggerClientEvent('rr:kincsVege', p.id)
    Ment(p)
end
local function nyit(n)
    return function(p)
        if p.egyeb.kincs or p.horg or p.folyamat then return end
        if GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then return Uzen(p, 'Szállj ki hozzá.', 'hiba') end
        if not Taska.elvesz(p, n, 1) then return end
        local k = H.huz(n)
        p.egyeb.kincs, p.kincsMikor = k, GetGameTimer()
        Ment(p)
        Bunlap(p, 'Kinyitott egy ládát: ' .. H.ladak[n].nev)
        TriggerClientEvent('rr:lap', p.id, 'kincs', { lada = n, nev = H.ladak[n].nev, kapott = k })
        SetTimeout(20000, function() if p.egyeb.kincs == k and Jatekos[p.id] == p then H.kincsAd(p) end end)
    end
end
for n in pairs(H.ladak) do Hasznalat[n] = nyit(n) end
Kapu('rr:kincsKesz', 300, function(p) if p.kincsMikor then H.kincsAd(p) end end)
function H.belep(p) if p.egyeb.kincs then Uzen(p, 'Megkaptad, ami a legutóbb kinyitott ládában volt.') H.kincsAd(p) end end
function H.kilep(p) p.horg = nil csonakEl(p.licenc) end

-- Verseny --------------------------------------------------------------------------------------------------------------------
local V, v = H.verseny, nil     -- v: { mikor, hely, nevezok = { licenc -> { nev, pont, db } }, fut, vege }
local KOZPONT = {}
for _, h in ipairs(H.helyek) do if h[2] == 'horgasz' then KOZPONT[#KOZPONT + 1] = h end end
local function kovetkezo()
    local most, leg = os.time(), nil
    for nap = 0, 1 do
        for _, o in ipairs(V.orak) do
            local d = os.date('*t', most + nap * 86400)
            local t = os.time({ year = d.year, month = d.month, day = d.day, hour = o[1], min = o[2], sec = 0 })
            if t > most + 30 and (not leg or t < leg) then leg = t end
        end
    end
    return leg
end
local function ujVerseny() v = { mikor = kovetkezo(), hely = KOZPONT[math.random(#KOZPONT)], nevezok = {}, db = 0 } end
if V.be and #V.orak > 0 then ujVerseny() end
local function allas()
    local l = {}
    for lic, n in pairs(v.nevezok) do l[#l + 1] = { nev = n.nev, pont = n.pont, db = n.db, lic = lic } end
    table.sort(l, function(a, b) if a.pont ~= b.pont then return a.pont > b.pont end return a.nev < b.nev end)
    return l
end
local function nevezettek(fn) for _, p in pairs(Jatekos) do if v.nevezok[p.licenc] then fn(p) end end end
local function versenyKuld()
    local l = allas()
    local ki = {}
    for i = 1, math.min(8, #l) do ki[i] = { nev = l[i].nev, pont = l[i].pont, db = l[i].db } end
    nevezettek(function(p) TriggerClientEvent('rr:horgVerseny', p.id, v.fut and { hatra = math.max(0, v.vege - os.time()), lista = ki, en = p.nev, x = v.hely[3], y = v.hely[4], hely = v.hely[5] } or false) end)
end
function H.versenyLap(p)
    if not v then return nil end
    return { mikor = v.mikor, most = os.time(), ido = os.date('%H:%M', v.mikor), hely = v.hely[5], dij = V.dij, db = v.db, kassza = V.alap + v.db * V.dij, perc = V.perc, kell = V.legkevesebb, nevezett = v.nevezok[p.licenc] ~= nil, fut = v.fut, oszt = V.nyeremeny }
end
function H.versenyez(p, r)
    local n = v and v.fut and v.nevezok[p.licenc]
    if not n then return end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if tav2(c.x, c.y, v.hely[3], v.hely[4]) > V.sugar then return Uzen(p, 'Ez nem számít bele: a verseny helyszínétől messze vagy.', 'hiba') end
    n.pont, n.db = n.pont + V.pont[r], n.db + 1
    versenyKuld()
end
Kapu('rr:horgNevez', 800, function(p, helyId)
    local h = Ottvan(p, helyId, 'horgasz')
    if not h or not v or v.fut then return end
    if v.nevezok[p.licenc] then return end
    if not (Penz.el(p, 'bank', V.dij, 'Horgászverseny') or Penz.el(p, 'cash', V.dij, 'Horgászverseny')) then return Uzen(p, 'Nincs pénzed a nevezési díjra.', 'hiba') end
    v.nevezok[p.licenc], v.db = { nev = p.nev, pont = 0, db = 0 }, v.db + 1
    Uzen(p, ('Neveztél. Kezdés: %s, helyszín: %s'):format(os.date('%H:%M', v.mikor), v.hely[5]))
    lap(p, h, true)
end)
local function zaro()
    local l, kassza = allas(), V.alap + v.db * V.dij
    v.fut = nil
    versenyKuld()
    for i, n in ipairs(l) do
        local ar = n.pont > 0 and V.nyeremeny[i] and math.floor(kassza * V.nyeremeny[i])
        for _, p in pairs(Jatekos) do
            if p.licenc == n.lic then
                if ar then
                    Penz.ad(p, 'bank', ar, 'Horgászverseny')
                    xpAd(p, adat(p), V.xp[i] or 0)
                    Uzen(p, ('Horgászverseny: %d. hely, %d pont. Nyereményed %s.'):format(i, n.pont, penz(ar)))
                else Uzen(p, ('Vége a horgászversenynek. Helyezésed: %d.'):format(i)) end
            end
        end
    end
    ujVerseny()
end
function H.versenyLep()
    if not v then return end
    local most = os.time()
    if v.fut then if most >= v.vege then zaro() else versenyKuld() end return end
    if most >= v.mikor then
        if v.db < V.legkevesebb then
            nevezettek(function(p) Penz.ad(p, 'bank', V.dij, 'Horgászverseny') Uzen(p, 'Kevesen neveztek, a horgászverseny elmarad. Visszakaptad a díjat.') end)
            return ujVerseny()
        end
        v.fut, v.vege = true, most + V.perc * 60
        nevezettek(function(p) Uzen(p, ('Elkezdődött a horgászverseny! Helyszín: %s, %d perc.'):format(v.hely[5], V.perc)) end)
        return versenyKuld()
    end
    local hatra = v.mikor - most
    if hatra <= 600 and not v.szolt then
        v.szolt = true
        nevezettek(function(p) Uzen(p, ('Tíz percen belül kezdődik a horgászverseny: %s'):format(v.hely[5])) TriggerClientEvent('rr:horgVerseny', p.id, { ut = true, x = v.hely[3], y = v.hely[4], hely = v.hely[5] }) end)
    end
end
RegisterCommand('horgaszverseny', function(src)
    local p = Jatekos[src]
    if src ~= 0 and not (p and p.admin) or not v or v.fut then return end
    v.mikor = os.time()
    H.versenyLep()
end, false)

CreateThread(function()
    local perc = 0
    while true do
        Wait(15000)
        H.versenyLep()
        perc = perc + 1
        if perc % 4 == 0 then
            for n, t in pairs(telites) do telites[n] = t > H.felejt and t - H.felejt or nil end
            if perc % (4 * H.megbizas.perc) == 0 then ujMegbizas() end
            if perc % (4 * H.merules.perc) == 0 then ujMerules() end
            -- Lejárt bérlés: ha épp használja, még kivárja
            for l, c in pairs(csonakok) do
                if os.time() > c.meddig then
                    local e = Auto.keres(c.r)
                    if not e or GetPedInVehicleSeat(e, -1) == 0 then csonakEl(l) end
                end
            end
        end
    end
end)
