-- Autószerelő: javítás, mosás, tuning. A játékos játéka csak próbálgat; hogy mi mennyibe kerül és mi marad az autón, itt dől el.
local J = Muhely.javitas

local function joaat(s)
    local h = 0
    for i = 1, #s do
        h = (h + s:byte(i)) & 0xFFFFFFFF
        h = (h + (h << 10)) & 0xFFFFFFFF
        h = h ~ (h >> 6)
    end
    h = (h + (h << 3)) & 0xFFFFFFFF
    h = h ~ (h >> 11)
    return (h + (h << 15)) & 0xFFFFFFFF
end
-- hely száma -> { ar, nev, fajta }, a festék csillogása a színhez jár; fokozat: alkatrész száma -> szorzó
local HELY, TARS, SZORZO = {}, {}, {}
local FOKOZAT = { cmn_statmod_engine = { '1', '2', '3', '4' }, cmn_statmod_airfilter_ = { '01', '02', '03' }, cmn_statmod_induction_ = { 'turbo_1', 'turbo_2', 'turbo_3', 'supercharger_1', 'supercharger_2', 'supercharger_3' } }
for _, cs in ipairs(Muhely.csoportok) do
    for _, v in ipairs(cs[4]) do
        local hely = joaat(v[1])
        HELY[hely] = { ar = v[3], nev = v[2], fajta = v[4] }
        if v[4] == 'szin' and v[7] then TARS[joaat(v[7][1])] = hely end
        if v[4] == 'fokozat' then for i, n in ipairs(FOKOZAT[v[5]]) do SZORZO[joaat(v[5] .. n)] = v[5] == 'cmn_statmod_induction_' and (i - 1) % 3 + 1 or i end end
    end
end

-- Ezeket cserélni lehet, leszerelni nem
local KELL = {}
for _, n in ipairs({ 'rims', 'tyres', 'calipers', 'brakediscs', 'headlights', 'seats', 'steering', 'interior_shifter_head', 'engine' }) do KELL[joaat(n)] = true end

local function bitek(b) local n = 0 for i = 0, 5 do if b & (1 << i) ~= 0 then n = n + 1 end end return n end
-- Drágább autót drágább javítani
local function javitasAr(a, s)
    if a.motor > 0.995 and a.kaszni > 0.995 and a.gumi == 0 and a.ajto == 0 and a.ablak == 0 then return 0 end
    local sz = kozt(J.arAlap + (s and s.ar or 20000) / 100000, J.arAlap, J.arFelso)
    return math.floor((J.alap + (1 - a.kaszni) * J.kaszni + (1 - a.motor) * J.motor + bitek(a.gumi) * J.gumi + bitek(a.ajto) * J.ajto + bitek(a.ablak) * J.ablak) * sz + 0.5)
end
local function most(v, s)
    local a = s and Auto.allapot(s) and Auto.allapot(s).a or {}
    local gumi = 0
    for i = 0, 5 do if IsVehicleTyreBurst(v, i) then gumi = gumi | (1 << i) end end
    return { motor = kozt(GetVehicleEngineHealth(v), 0, 1), kaszni = kozt(GetVehicleBodyHealth(v), 0, 1), gumi = gumi, ajto = a.ajto or 0, ablak = a.ablak or 0 }
end
local EP = json.encode({ motor = 1, kaszni = 1, kosz = 0, ajto = 0, gumi = 0, ablak = 0 })

local function kocsi(p)
    local v = GetVehiclePedIsIn(GetPlayerPed(p.id))
    if v == 0 or GetPedInVehicleSeat(v, -1) ~= GetPlayerPed(p.id) then return nil end
    local r = (GetVehicleNumberPlateText(v) or ''):gsub('%s', ''):upper()
    return v, r, Db.sor('SELECT * FROM rr_jarmu WHERE rendszam = ?', { r })
end

local function listaLap(p, h, friss)
    local l = {}
    for _, s in ipairs(Db.sorok('SELECT * FROM rr_jarmu WHERE tulaj = ? AND kint = 0 AND foglalt IS NULL ORDER BY nev', { p.licenc })) do
        local a = Auto.allapot(s)
        local ar = a and a.a and javitasAr(a.a, s) or 0
        if ar > 0 then l[#l + 1] = { r = s.rendszam, nev = s.nev, ep = math.floor((a.a.motor + a.a.kaszni) * 50 + 0.5), ar = ar + Muhely.behozatal } end
    end
    TriggerClientEvent('rr:lap', p.id, 'muhelylista', { friss = friss, hely = h.id, nev = h.nev, autok = l, behozatal = Muhely.behozatal, bank = p.bank })
end

Kapu('rr:muhely', 700, function(p, helyId)
    local h = Ottvan(p, helyId, 'muhely')
    if not h then return end
    if GetVehiclePedIsIn(GetPlayerPed(p.id)) == 0 then return listaLap(p, h) end
    local v, r, s = kocsi(p)
    if not v then return Uzen(p, 'Ehhez neked kell vezetned.', 'hiba') end
    local a = most(v, s)
    TriggerClientEvent('rr:muhely', p.id, { hely = h.id, nev = h.nev, r = r, auto = s and s.nev or 'Jármű', ep = math.floor((a.motor + a.kaszni) * 50 + 0.5), javitas = javitasAr(a, s), mosas = Muhely.mosas, leszereles = Muhely.leszereles, egyeb = Muhely.egyeb,
        tuning = s ~= nil and Auto.kulcs(p, r) ~= nil, cash = Taska.db(p, 'money'), bank = p.bank })
end)

-- Egy csere ára, vagy nil, ha ilyet nem árulunk
local function csereAr(hely, mi)
    local x = HELY[hely]
    if not x then return not TARS[hely] and math.floor(Muhely.egyeb * (mi == 0 and Muhely.leszereles or 1) + 0.5) or nil end
    if mi == 0 and KELL[hely] then return nil end
    return math.floor(x.ar * (mi == 0 and Muhely.leszereles or SZORZO[mi] or 1) + 0.5)
end

-- lista: { { hely, mi } }
Kapu('rr:muhelyFizet', 1500, function(p, helyId, lista, javit, mos, hol)
    local h = Ottvan(p, helyId, 'muhely')
    local v, r, s = kocsi(p)
    if not h or not v or type(lista) ~= 'table' or #lista > 80 or (hol ~= 'cash' and hol ~= 'bank') then return end
    local ossz, fizetett, db = 0, {}, 0
    for _, c in ipairs(lista) do
        local hely, mi = type(c) == 'table' and egesz(c[1], 1, 4294967295), type(c) == 'table' and egesz(c[2], 0, 4294967295)
        if not hely or not mi or fizetett[hely] then return end
        fizetett[hely] = mi
        db = db + 1
    end
    for hely, mi in pairs(fizetett) do
        if not (TARS[hely] and fizetett[TARS[hely]]) then
            local ar = csereAr(hely, mi)
            if not ar then return Uzen(p, 'Ezt az alkatrészt nem szereljük.', 'hiba') end
            ossz = ossz + ar
        end
    end
    if db > 0 and (not s or not Auto.kulcs(p, r)) then return Uzen(p, 'Papírok nélküli autót nem tuningolunk.', 'hiba') end
    javit, mos = javit == true, mos == true
    if javit then ossz = ossz + javitasAr(most(v, s), s) end
    if mos then ossz = ossz + Muhely.mosas end
    if ossz < 1 then return end
    if not Penz.el(p, hol, ossz, db > 0 and 'Tuning' or 'Javítás') then return Uzen(p, hol == 'bank' and 'Nincs ennyi pénz a számládon.' or 'Nincs nálad ennyi készpénz.', 'hiba') end
    if db > 0 then p.tuning = { r = r, mi = fizetett, vege = os.time() + 60 } end
    if javit and s then VimpDbQuery('UPDATE rr_jarmu SET allapot = ?, alak = NULL WHERE rendszam = ?', { EP, r }) end
    Ment(p)
    TriggerClientEvent('rr:muhelyKesz', p.id, { javit = javit, mos = mos, ido = Muhely.ido })
    Uzen(p, ('%s: %s'):format(h.nev, penz(ossz)))
end)

-- Garázsban álló, törött autó: a műhely elhozatja és megjavítja
Kapu('rr:muhelyHozat', 900, function(p, helyId, r)
    local h = Ottvan(p, helyId, 'muhely')
    local s = h and Auto.tulaj(p, r)
    if not s or s.ceges or s.kint == 1 or s.foglalt then return end
    local a = Auto.allapot(s)
    local ar = a and a.a and javitasAr(a.a, s) or 0
    if ar == 0 then return end
    if not Penz.el(p, 'bank', ar + Muhely.behozatal, 'Javítás') then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
    VimpDbQuery('UPDATE rr_jarmu SET allapot = ?, alak = NULL WHERE rendszam = ?', { EP, r })
    Ment(p)
    Uzen(p, ('%s: megjavítva, a garázsban vár.'):format(s.nev))
    listaLap(p, h, true)
end)

-- A mentett tuning és az új jelentés összefésülése: ami nincs kifizetve, az nem marad meg
function Auto.tuningSzur(p, r, regi, uj)
    local fiz = p.tuning and p.tuning.r == r and p.tuning.vege >= os.time() and p.tuning.mi or {}
    if not next(fiz) then return nil end
    local volt = {}
    for _, x in ipairs(regi.s or {}) do volt[x[1]] = x[2] end
    for _, x in ipairs(uj.s) do
        if fiz[x[1]] == nil and HELY[x[1]] and volt[x[1]] ~= nil then x[2] = volt[x[1]] end
    end
    local f = {}
    for _, x in ipairs(uj.s) do f[x[1]] = x[2] end
    uj.f1, uj.f2 = f[0xFDB508CB] or uj.f1, f[0x96853611] or uj.f2
    return uj
end
