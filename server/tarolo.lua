-- Tárolók: csomagtartó, kesztyűtartó, bizonyítékraktár. Amíg nyitva van egy, az inventory jobb oldala azt mutatja a föld helyett.
Tarolo = {}
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_tarolo (id TEXT PRIMARY KEY, t TEXT NOT NULL, mikor INTEGER NOT NULL)]])
local T = Config.tarolo
local betoltve = {}     -- azonosító -> { id, fajta, t = { { n, db, m } }, mentes }
local LEGTOBB = 200     -- ennyi tétel fér egybe

local function tomor(s) return type(s) == 'string' and s:gsub('%s', ''):upper() or '' end

local function hoz(id, fajta, mentes)
    local s = betoltve[id]
    if s then return s end
    s = { id = id, fajta = fajta, t = {}, mentes = mentes }
    local sor = mentes and Db.sor('SELECT t FROM rr_tarolo WHERE id = ?', { id })
    local ok, l = pcall(json.decode, sor and sor.t or '[]')
    for _, v in ipairs(ok and l or {}) do if Targyak[v.n] and (v.db or 0) >= 1 then s.t[#s.t + 1] = { n = v.n, db = math.floor(v.db), m = v.m } end end
    betoltve[id] = s
    return s
end
local function ment(s)
    if not s.mentes then return end
    if #s.t == 0 then VimpDbQuery('DELETE FROM rr_tarolo WHERE id = ?', { s.id })
    else VimpDbQuery('INSERT OR REPLACE INTO rr_tarolo (id, t, mikor) VALUES (?, ?, ?)', { s.id, json.encode(s.t), os.time() }) end
end
local function suly(s) return Taska.suly(s.t) end

local function kuld(s)
    local l = {}
    for i, v in ipairs(s.t) do l[i] = { id = 0, i = i, n = v.n, db = v.db, m = v.m } end
    local d = { cim = ('%s, %.1f / %d kg'):format(T[s.fajta].nev, suly(s) / 1000, T[s.fajta].suly // 1000), t = l }
    for _, p in pairs(Jatekos) do if p.tarolo and p.tarolo.id == s.id then TriggerClientEvent('rr:tarolo', p.id, d) end end
end

-- Betesz. mennyi: hány darab fér még el
local function fer(s, n) return Targyak[n].suly > 0 and math.max(0, math.floor((T[s.fajta].suly - suly(s)) / Targyak[n].suly + 1e-6)) or 1000000000 end
local function be(s, n, db, m)
    if not m then for _, v in ipairs(s.t) do if v.n == n and not v.m then v.db = v.db + db return true end end end
    if #s.t >= LEGTOBB then return false end
    s.t[#s.t + 1] = { n = n, db = db, m = m }
    return true
end

-- Hozzáfér-e még: ott áll-e, nyitva van-e
local function szabad(p)
    local x = p.tarolo
    if not x or p.halott or p.bilincs then return false end
    local ped = GetPlayerPed(p.id)
    if x.fajta == 'bizonyitek' then return Frakcio.szolgal(p, 'rendor') and Ottvan(p, x.hely) ~= nil end
    local hol, v = Parkolas.keres(x.rendszam)
    if not hol then return false end
    if x.fajta == 'kesztyu' then return GetVehiclePedIsIn(ped) == v end
    return GetVehiclePedIsIn(ped) == 0 and #(hol - GetEntityCoords(ped)) < 7.0 and (Auto.nyitott[x.rendszam] ~= false or Frakcio.szolgal(p, 'rendor'))
end

function Tarolo.vege(p)
    if not p.tarolo then return end
    p.tarolo = nil
    TriggerClientEvent('rr:tarolo', p.id, false)
end

local function nyit(p, x, mentes)
    p.tarolo = x
    if not szabad(p) then p.tarolo = nil return false end
    kuld(hoz(x.id, x.fajta, mentes))
    return true
end

Kapu('rr:taroloNyit', 400, function(p, fajta, r)
    if fajta ~= 'csomag' and fajta ~= 'kesztyu' or p.folyamat then return end
    r = tomor(r)
    if fajta == 'kesztyu' then r = tomor(GetVehicleNumberPlateText(GetVehiclePedIsIn(GetPlayerPed(p.id)))) end
    if r == '' then return end
    if fajta == 'csomag' and Auto.nyitott[r] == false and not Frakcio.szolgal(p, 'rendor') then return Uzen(p, 'Zárva van.', 'hiba') end
    -- Csak a játékosok saját autóié marad meg, a forgalomé a kocsival együtt eltűnik
    local sajat = Db.sor('SELECT 1 AS van FROM rr_jarmu WHERE rendszam = ?', { r }) ~= nil
    nyit(p, { id = fajta .. ':' .. r, fajta = fajta, rendszam = r }, sajat)
end)
Kapu('rr:taroloVege', 0, function(p) p.tarolo = nil end)

Kapu('rr:raktar', 500, function(p, helyId)
    local h = Ottvan(p, helyId)
    if h and h.tipus == 'rendorseg' then
        TriggerClientEvent('rr:lapZar', p.id, 'szolgalat')
        nyit(p, { id = 'bizonyitek', fajta = 'bizonyitek', hely = h.id }, true)
    end
end)

-- A táskából ide. Igaz, ha foglalkozott vele (a hívó akkor már nem teszi a földre).
function Tarolo.be(p, honnan, db)
    if not p.tarolo then return false end
    local v = p.taska[honnan]
    if not szabad(p) then Tarolo.vege(p) return true end
    local s = hoz(p.tarolo.id, p.tarolo.fajta)
    if v.m and db < v.db then return true end
    if fer(s, v.n) < 1 or v.m and fer(s, v.n) < v.db then Uzen(p, 'Ez már nem fér bele.', 'hiba') return true end
    db = math.min(db, fer(s, v.n))
    if not be(s, v.n, db, v.m) then Uzen(p, 'Tele van.', 'hiba') return true end
    v.db = v.db - db
    if v.db == 0 then p.taska[honnan] = nil end
    Taska.valtozott(p, v.n, -db)
    ment(s)
    Ment(p)
    kuld(s)
    return true
end

function Tarolo.ki(p, i, kert, hova)
    if not szabad(p) then return Tarolo.vege(p) end
    local s = hoz(p.tarolo.id, p.tarolo.fajta)
    i = egesz(i, 1, LEGTOBB)
    local v = i and s.t[i]
    if not v then return end
    local db = math.min(egesz(kert, 1, v.db) or v.db, Taska.fer(p, v.n))
    if db < 1 then return Uzen(p, 'Nem fér el nálad.', 'hiba') end
    if v.m and db < v.db then return end
    hova = egesz(hova, 1, Config.taska.hely)
    if hova and not p.taska[hova] and db <= (Targyak[v.n].egyben or db) then
        p.taska[hova] = { n = v.n, db = db, m = v.m }
        Taska.valtozott(p, v.n, db)
    elseif not Taska.ad(p, v.n, db, v.m) then return end
    v.db = v.db - db
    if v.db == 0 then table.remove(s.t, i) end
    ment(s)
    Ment(p)
    kuld(s)
    if s.fajta == 'bizonyitek' then Bunlap(p, ('Kivett a bizonyítékraktárból: %s, %d db'):format(Targyak[v.n].nev, db)) end
end

function Tarolo.bizonyitek(n, db, m)
    local s = hoz('bizonyitek', 'bizonyitek', true)
    if be(s, n, db, m) then ment(s) kuld(s) end
end

-- Van-e valami az autóban (eladás előtt)
function Tarolo.ures(r)
    for _, f in ipairs({ 'csomag', 'kesztyu' }) do if #hoz(f .. ':' .. r, f, true).t > 0 then return false end end
    return true
end
