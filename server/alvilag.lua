-- Feketepiac: vándorló vevők és csempész, változó árakkal; és a mosodák.
local A, M = Illegal.alvilag, Illegal.mosas
local emberek, sorszam = {}, 0        -- azonosító -> { fajta, szorzo, keszlet, meddig }
local telites = {}                    -- tárgy -> mennyivel ment le az ára
local kerdezett = {}

local function ujEmber(fajta)
    local pont
    for _ = 1, 40 do
        pont = AlvilagPontok[math.random(#AlvilagPontok)]
        local jo = true
        for _, e in pairs(emberek) do if tav2(e.x, e.y, pont[1], pont[2]) < 200 then jo = false end end
        if jo then break end
    end
    sorszam = sorszam + 1
    local id = fajta .. ':' .. sorszam
    local e = { id = id, fajta = fajta, x = pont[1], y = pont[2], nev = pont[3], kornyek = pont[4], meddig = os.time() + math.floor(A.forgas * 60 * (0.8 + math.random() * 0.5)),
        szorzo = A.ingadozas[1] + math.random() * (A.ingadozas[2] - A.ingadozas[1]), keszlet = {} }
    for _, t in ipairs(A.csempesz) do e.keszlet[t[1]] = A.keszlet end
    emberek[id] = e
    Vilag.tesz({ id = id, fajta = fajta, x = e.x, y = e.y })
end

local function feltolt()
    if not A.be then return end
    local db = { vevo = 0, csempesz = 0 }
    for id, e in pairs(emberek) do
        if e.meddig < os.time() then emberek[id] = nil Vilag.torol(id) else db[e.fajta] = db[e.fajta] + 1 end
    end
    for _ = db.vevo + 1, A.vevok do ujEmber('vevo') end
    for _ = db.csempesz + 1, A.csempeszek do ujEmber('csempesz') end
end
feltolt()
CreateThread(function()
    while true do
        Wait(60000)
        for n, t in pairs(telites) do telites[n] = t - A.felejt > 0 and t - A.felejt or nil end
        feltolt()
    end
end)

local function ar(e, n) return math.max(1, math.floor(A.vesz[n] * Gazdasag.szorzoIllegal * e.szorzo * (1 - math.min(0.6, telites[n] or 0)) + 0.5)) end
local function ott(p, id, fajta) return type(id) == 'string' and emberek[id] and Vilag.ott(p, id, fajta, 4.5) and emberek[id] end

local function vevoLap(p, e, friss)
    local l = {}
    for n in pairs(A.vesz) do
        local van = Taska.db(p, n)
        if van > 0 then l[#l + 1] = { n = n, van = van, ar = ar(e, n) } end
    end
    table.sort(l, function(a, b) return a.n < b.n end)
    TriggerClientEvent('rr:lap', p.id, 'vevo', { friss = friss, id = e.id, lista = l, egyszerre = A.egyszerre, fekete = Taska.db(p, 'black_money') })
end
Kapu('rr:vevo', 400, function(p, id)
    local e = ott(p, id, 'vevo')
    if not e then return end
    if Frakcio.szolgal(p) then return Uzen(p, 'Rád néz, és nem ismer semmiről semmit.') end
    vevoLap(p, e)
end)

Kapu('rr:elad', 900, function(p, id, n, db)
    local e = ott(p, id, 'vevo')
    db = egesz(db, 1, A.egyszerre)
    if not e or type(n) ~= 'string' or not A.vesz[n] or not db or Frakcio.szolgal(p) then return end
    if Taska.db(p, n) < db then return end
    local egy = ar(e, n)
    local d = Vilag.dolgok[id]
    TriggerClientEvent('rr:lapZar', p.id, 'vevo')
    Folyamat.indit(p, { lepesek = { { 'Áru megmutatása', 2200, 'asztalnal' }, { 'Átadás', 1800, 'atad' } }, x = d.x, y = d.y, z = d.z, sugar = 5.0, kesz = function()
        if emberek[id] ~= e or not Taska.elvesz(p, n, db) then return end
        local kap = egy * db
        Gazdasag.konyvel('Feketepiac (fekete)', kap)
        telites[n] = math.min(0.6, (telites[n] or 0) + A.telites * db)
        if not Taska.ad(p, 'black_money', kap) then Taska.foldre(GetEntityCoords(GetPlayerPed(p.id)), { n = 'black_money', db = kap }) end
        Ment(p)
        Bunlap(p, ('Eladott a feketepiacon: %s, %d db, %s'):format(Targyak[n].nev, db, penz(kap)))
        if math.random(100) <= A.bukas then
            local c = GetEntityCoords(GetPlayerPed(p.id))
            Hivas.uj({ fr = 'rendor', szoveg = 'Gyanús adásvétel', ki = 'Névtelen bejelentő', x = c.x + math.random(-40, 40), y = c.y + math.random(-40, 40) })
            Uzen(p, 'Valaki figyelt benneteket. Jobb lesz elmenni innen.', 'hiba')
        end
        vevoLap(p, e)
    end })
end)

local function csempeszLap(p, e, friss)
    local l = {}
    for i, t in ipairs(A.csempesz) do l[i] = { n = t[1], ar = math.floor(t[2] * (2 - e.szorzo) + 0.5), van = e.keszlet[t[1]] } end
    TriggerClientEvent('rr:lap', p.id, 'csempesz', { friss = friss, id = e.id, lista = l, cash = Taska.db(p, 'money'), fekete = Taska.db(p, 'black_money') })
end
Kapu('rr:csempesz', 400, function(p, id)
    local e = ott(p, id, 'csempesz')
    if not e then return end
    if Frakcio.szolgal(p) then return Uzen(p, 'Rád néz, és nem ismer semmiről semmit.') end
    csempeszLap(p, e)
end)
Kapu('rr:csempeszVesz', 700, function(p, id, i, db, mivel)
    local e = ott(p, id, 'csempesz')
    local t = A.csempesz[egesz(i, 1, #A.csempesz) or 0]
    db = egesz(db, 1, 20)
    if not e or not t or not db or Frakcio.szolgal(p) then return end
    if e.keszlet[t[1]] < db then return Uzen(p, 'Ennyi már nincs nála.', 'hiba') end
    local ossz, penznem = math.floor(t[2] * (2 - e.szorzo) + 0.5) * db, mivel == 'fekete' and 'black_money' or 'money'
    if Taska.db(p, penznem) < ossz then return Uzen(p, 'Nincs nálad ennyi.', 'hiba') end
    if Taska.fer(p, t[1]) < db then return Uzen(p, 'Nem fér el nálad.', 'hiba') end
    Taska.elvesz(p, penznem, ossz)
    Gazdasag.konyvel(mivel == 'fekete' and 'Csempész (fekete)' or 'Csempész', -ossz)
    Taska.ad(p, t[1], db)
    e.keszlet[t[1]] = e.keszlet[t[1]] - db
    Ment(p)
    Bunlap(p, ('Vett a csempésztől: %s, %d db, %s'):format(Targyak[t[1]].nev, db, penz(ossz)))
    csempeszLap(p, e, true)
end)

-- Mosoda -----------------------------------------------------------------------------------------------------------------------
-- A mosoda része: mosodánként és naponta más, de aznap mindenkinek ugyanannyi
local function resz(h)
    local s = os.time() // 86400
    for i = 1, #h.id do s = (s * 31 + h.id:byte(i)) % 1000003 end
    return M.reszesedes[1] + (s % 100) / 100 * (M.reszesedes[2] - M.reszesedes[1])
end
local function mosodaLap(p, h, friss)
    local m = p.egyeb.mosas
    TriggerClientEvent('rr:lap', p.id, 'mosoda', { friss = friss, hely = h.id, nev = h.nev, fekete = Taska.db(p, 'black_money'), cash = Taska.db(p, 'money'), resz = math.floor(resz(h) * 100 + 0.5), min = M.egyszerre[1], max = M.egyszerre[2],
        perc = M.percEzerenkent, kerdezes = A.kerdezes, be = M.be, piac = A.be,
        mosas = m and { osszeg = m.osszeg, mp = math.max(0, m.kesz - os.time()), itt = m.hely == h.id, hol = HelyId[m.hely] and HelyId[m.hely].nev or '' } or nil })
end
Kapu('rr:mosoda', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'mosoda')
    if not h then return end
    if Frakcio.szolgal(p, 'rendor') then return Uzen(p, 'Minden a legnagyobb rendben, biztos úr.') end
    mosodaLap(p, h)
end)
Kapu('rr:mosas', 900, function(p, helyId, mit, db)
    local h = Ottvan(p, helyId, 'mosoda')
    if not h or not M.be or Frakcio.szolgal(p) then return end
    local m = p.egyeb.mosas
    if mit == 'be' then
        db = egesz(db, M.egyszerre[1], M.egyszerre[2])
        if m then return Uzen(p, 'Már van egy adagod a gépben.', 'hiba') end
        if not db then return Uzen(p, ('Egyszerre %s és %s között vállalják.'):format(penz(M.egyszerre[1]), penz(M.egyszerre[2])), 'hiba') end
        if not Taska.elvesz(p, 'black_money', db) then return Uzen(p, 'Nincs nálad ennyi fekete pénz.', 'hiba') end
        Gazdasag.konyvel('Pénzmosás (fekete)', -db)
        p.egyeb.mosas = { osszeg = math.floor(db * (1 - resz(h))), kesz = os.time() + math.max(60, math.ceil(db / 1000 * M.percEzerenkent * 60)), hely = h.id }
        Bunlap(p, ('Pénzmosás: %s, %s'):format(penz(db), h.nev))
        if db >= M.gyanu and math.random(100) <= M.esely then
            Hivas.uj({ fr = 'rendor', szoveg = 'Gyanús készpénzforgalom: ' .. h.nev, ki = 'Névtelen bejelentő', x = h.x, y = h.y })
        end
    elseif mit == 'ki' then
        if not m or m.hely ~= h.id or m.kesz > os.time() then return end
        if not Penz.ad(p, 'cash', m.osszeg, 'Pénzmosás') then return Uzen(p, 'Nincs hely a táskádban.', 'hiba') end
        p.egyeb.mosas = nil
    else return end
    Ment(p)
    mosodaLap(p, h, true)
end)
-- Kérdezősködés: megmutatja a térképen, hol van most egy vevő vagy a csempész
Kapu('rr:kerdezoskodik', 1200, function(p, helyId, kit)
    local h = Ottvan(p, helyId, 'mosoda')
    if not h or (kit ~= 'vevo' and kit ~= 'csempesz') or Frakcio.szolgal(p) then return end
    local l = {}
    for _, e in pairs(emberek) do if e.fajta == kit then l[#l + 1] = e end end
    if #l == 0 then return Uzen(p, 'Most senki nincs a városban.', 'hiba') end
    if not Penz.el(p, 'cash', A.kerdezes, 'Csempész') then return Uzen(p, 'Nincs nálad ennyi készpénz.', 'hiba') end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    table.sort(l, function(a, b) return tav2(a.x, a.y, c.x, c.y) < tav2(b.x, b.y, c.x, c.y) end)
    -- Többször kérdezve másikat mond, a legközelebbivel kezdve
    kerdezett[p.licenc] = (kerdezett[p.licenc] or 0) + 1
    local e = l[(kerdezett[p.licenc] - 1) % #l + 1]
    TriggerClientEvent('rr:talalkozo', p.id, { x = e.x, y = e.y, nev = kit == 'vevo' and 'Vevő' or 'Csempész' })
    Uzen(p, ('%s: %s%s. Még kb. %d percig lesz ott.'):format(kit == 'vevo' and 'A vevő' or 'A csempész', e.nev, e.kornyek ~= '' and ', ' .. e.kornyek or '', math.max(1, (e.meddig - os.time()) // 60)))
end)
