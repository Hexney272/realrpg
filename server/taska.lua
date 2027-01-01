-- Táska: { [hely] = { n = név, db = darab, m = adat } }. A készpénz is tárgy ('money').
Taska = {}
Foldi = {}  -- azonosító -> { x, y, z, t = { tárgyak }, lejar }
local kovetkezo = 1

local function hatar(n) return Targyak[n].egyben or math.maxinteger end

function Taska.suly(t)
    local s = 0.0
    for _, v in pairs(t) do s = s + Targyak[v.n].suly * v.db end
    return s
end

function Taska.db(p, n)
    local s = 0
    for _, v in pairs(p.taska) do if v.n == n then s = s + v.db end end
    return s
end

-- Minden fegyvernek saját gyári száma van
local BETUK = 'ABCDEFGHJKLMNPRSTUVXYZ'
function GyariSzam(elo)
    local a, b = math.random(#BETUK), math.random(#BETUK)
    return ('%s-%05d'):format(elo or BETUK:sub(a, a) .. BETUK:sub(b, b), math.random(0, 99999))
end

local function uresHely(t)
    for i = 1, Config.taska.hely do if not t[i] then return i end end
end

-- Hány darab fér még el
function Taska.fer(p, n)
    local d, m = Targyak[n], 0
    if not d then return 0 end
    for i = 1, Config.taska.hely do
        local v = p.taska[i]
        if not v then m = m + hatar(n) elseif v.n == n and not v.m then m = m + hatar(n) - v.db end
        if m >= 1000000000 or m < 0 then m = 1000000000 break end
    end
    if d.suly > 0 then m = math.min(m, math.floor((Config.taska.suly - Taska.suly(p.taska)) / d.suly + 1e-6)) end
    return math.max(0, m)
end

-- Betesz db darabot. Vagy mind befér, vagy semmi: igaz / hamis. Nem szól senkinek (a csere próbája is ezt hívja).
function Taska.berak(p, n, db, m)
    if not Targyak[n] or db < 1 or Taska.fer(p, n) < db then return false end
    if not m then
        for i = 1, Config.taska.hely do
            local v = p.taska[i]
            if v and v.n == n and not v.m and v.db < hatar(n) then
                local ide = math.min(db, hatar(n) - v.db)
                v.db, db = v.db + ide, db - ide
                if db == 0 then break end
            end
        end
    end
    while db > 0 do
        local i = uresHely(p.taska)
        if not i then break end
        local ide = math.min(db, hatar(n))
        p.taska[i] = { n = n, db = ide, m = m or (Targyak[n].fegyver and { sz = GyariSzam() } or nil) }
        db = db - ide
    end
    return true
end

function Taska.ad(p, n, db, m)
    if not Taska.berak(p, n, db, m) then return false end
    Taska.valtozott(p, n, db)
    return true
end

function Taska.elvesz(p, n, db)
    if db < 1 or Taska.db(p, n) < db then return false end
    local mennyi = db
    for i = Config.taska.hely, 1, -1 do
        local v = p.taska[i]
        if v and v.n == n and db > 0 then
            local innen = math.min(db, v.db)
            v.db, db = v.db - innen, db - innen
            if v.db == 0 then p.taska[i] = nil end
        end
    end
    Taska.valtozott(p, n, -mennyi)
    return true
end

function Taska.lista(t)
    local l = {}
    for i = 1, Config.taska.hely do
        local v = t[i]
        if v then l[#l + 1] = { h = i, n = v.n, db = v.db, m = v.m } end
    end
    return l
end

function Taska.olvas(szoveg)
    local ok, l = pcall(json.decode, szoveg or '[]')
    local t = {}
    for _, v in ipairs(ok and l or {}) do
        if Targyak[v.n] and egesz(v.h, 1, Config.taska.hely) and (v.db or 0) >= 1 then
            t[math.floor(v.h)] = { n = v.n, db = math.floor(v.db), m = v.m or (Targyak[v.n].fegyver and { sz = GyariSzam() } or nil) }
        end
    end
    return t
end

-- Szól a játékosnak: új táska, és ha a pénze változott, a HUD-nak is
function Taska.valtozott(p, n, db)
    p.mentendo = true
    TriggerClientEvent('rr:taska', p.id, Taska.lista(p.taska), Taska.suly(p.taska))
    if n == 'money' then
        Penz.kuld(p, 'cash', db)
    elseif n and db then
        TriggerClientEvent('rr:targyJel', p.id, n, db)
    end
    if Fegyver then Fegyver.nez(p) end
    if Csere then Csere.nez(p) end
end

-- Földre tett tárgyak -------------------------------------------------------------------------------
local function foldiKuld(id, kinek)
    local f = Foldi[id]
    TriggerClientEvent('rr:foldi', kinek or -1, id, f and { x = f.x, y = f.y, z = f.z, t = f.t } or false)
end

function Taska.foldre(pos, v)
    -- Ami egy lépésen belül van, egy kupacba kerül
    for id, f in pairs(Foldi) do
        if tav2(f.x, f.y, pos.x, pos.y) < 1.5 and math.abs(f.z - pos.z) < 2 and #f.t < 12 then
            for _, u in ipairs(f.t) do
                if u.n == v.n and not u.m and not v.m then
                    u.db, v = u.db + v.db, nil
                    break
                end
            end
            if v then f.t[#f.t + 1] = v end
            f.lejar = os.time() + Config.foldi.perc * 60
            return foldiKuld(id)
        end
    end
    local id = kovetkezo
    kovetkezo = kovetkezo + 1
    Foldi[id] = { x = pos.x, y = pos.y, z = pos.z, t = { v }, lejar = os.time() + Config.foldi.perc * 60 }
    foldiKuld(id)
end

function Taska.foldiMind(kinek)
    for id in pairs(Foldi) do foldiKuld(id, kinek) end
end

CreateThread(function()
    while true do
        Wait(30000)
        for id, f in pairs(Foldi) do
            if os.time() > f.lejar then Foldi[id] = nil foldiKuld(id) end
        end
    end
end)

-- Amit a játékos kér ----------------------------------------------------------------------------------
local function hely(v) return egesz(v, 1, Config.taska.hely) end

Kapu('rr:mozgat', 60, function(p, honnan, hova, db)
    honnan, hova = hely(honnan), hely(hova)
    local v = honnan and p.taska[honnan]
    if not v or not hova or honnan == hova then return end
    db = egesz(db, 1, v.db) or v.db
    local c = p.taska[hova]
    if not c then
        p.taska[hova] = { n = v.n, db = db, m = v.m }
        v.db = v.db - db
    elseif c.n == v.n and not c.m and not v.m then
        db = math.min(db, hatar(v.n) - c.db)
        c.db, v.db = c.db + db, v.db - db
    elseif db == v.db then
        p.taska[honnan], p.taska[hova] = c, v
        return Taska.valtozott(p)
    end
    if v.db <= 0 then p.taska[honnan] = nil end
    Taska.valtozott(p)
end)

-- kifele: az inventoryn kívülre húzta, akkor nyitott csomagtartónál is a földre kerül
Kapu('rr:eldob', 200, function(p, honnan, db, kifele)
    honnan = hely(honnan)
    local v = honnan and p.taska[honnan]
    if not v or p.halott then return end
    if Targyak[v.n].kotott then return Uzen(p, 'Ezt nem dobhatod el.', 'hiba') end
    db = egesz(db, 1, v.db) or v.db
    if kifele ~= true and Tarolo.be(p, honnan, db) then return end
    v.db = v.db - db
    if v.db == 0 then p.taska[honnan] = nil end
    Taska.valtozott(p, v.n, -db)
    Taska.foldre(GetEntityCoords(GetPlayerPed(p.id)), { n = v.n, db = db, m = v.m })
end)

Kapu('rr:felvesz', 200, function(p, id, i, kert, hova)
    if id == 0 and p.tarolo then return Tarolo.ki(p, i, kert, hova) end
    local f = Foldi[egesz(id, 1, 1000000000) or 0]
    local v = f and f.t[egesz(i, 1, 12) or 0]
    if not v or p.halott then return end
    local hol = GetEntityCoords(GetPlayerPed(p.id))
    if #(hol - vector3(f.x, f.y, f.z)) > Config.foldi.tav + 1.5 then return end
    local db = math.min(egesz(kert, 1, v.db) or v.db, Taska.fer(p, v.n))
    if db < 1 then return Uzen(p, 'Nem fér el nálad.', 'hiba') end
    if v.m and db < v.db then return end
    hova = hely(hova)
    if hova and not p.taska[hova] and db <= hatar(v.n) then  -- pont oda, ahová húzta
        p.taska[hova] = { n = v.n, db = db, m = v.m }
        Taska.valtozott(p, v.n, db)
    elseif not Taska.ad(p, v.n, db, v.m) then
        return
    end
    v.db = v.db - db
    if v.db == 0 then table.remove(f.t, math.floor(i)) end
    f.lejar = os.time() + Config.foldi.perc * 60
    if #f.t == 0 then Foldi[math.floor(id)] = nil end
    foldiKuld(math.floor(id))
end)

Kapu('rr:torol', 300, function(p, honnan, db)
    honnan = hely(honnan)
    local v = honnan and p.taska[honnan]
    if not v or p.halott then return end
    if Targyak[v.n].kotott then return Uzen(p, 'Ezt nem dobhatod ki.', 'hiba') end
    db = egesz(db, 1, v.db) or v.db
    v.db = v.db - db
    if v.db == 0 then p.taska[honnan] = nil end
    Taska.valtozott(p, v.n, -db)
end)

Kapu('rr:rendez', 400, function(p, mod)
    local l = {}
    for i = 1, Config.taska.hely do
        local v = p.taska[i]
        if v then
            if not v.m then
                for _, u in ipairs(l) do
                    if u.n == v.n and not u.m and v.db > 0 then
                        local ide = math.min(v.db, hatar(v.n) - u.db)
                        u.db, v.db = u.db + ide, v.db - ide
                    end
                end
            end
            if v.db > 0 then l[#l + 1] = v end
        end
    end
    table.sort(l, function(a, b)
        local x, y = 0, 0
        if mod == 'weight' then x, y = Targyak[a.n].suly * a.db, Targyak[b.n].suly * b.db
        elseif mod == 'count' then x, y = a.db, b.db end
        if x ~= y then return x > y end
        if a.n ~= b.n then return Targyak[a.n].nev < Targyak[b.n].nev end
        return a.db > b.db
    end)
    p.taska = l
    Taska.valtozott(p)
end)

-- Gyorssáv: a tárgy neve kerül a helyre, így akkor is ott marad, ha közben elfogyott
function Taska.gyorsKuld(p, jelolt) TriggerClientEvent('rr:gyors', p.id, p.egyeb.gyors, jelolt) end

Kapu('rr:gyors', 150, function(p, n, honnan)
    n, honnan = egesz(n, 1, 5), hely(honnan)
    if not n then return end
    local g, v = p.egyeb.gyors, honnan and p.taska[honnan]
    for i = 1, 5 do if v and g['h' .. i] == v.n then g['h' .. i] = nil end end
    g['h' .. n] = v and v.n or nil
    p.mentendo = true
    Taska.gyorsKuld(p)
end)

Kapu('rr:atad', 300, function(p, honnan, db, kinek)
    honnan, kinek = hely(honnan), egesz(kinek, 1, 65535)
    local v, q = honnan and p.taska[honnan], kinek and Jatekos[kinek]
    if not v or not q or q == p or p.halott or q.halott then return end
    if Targyak[v.n].kotott then return Uzen(p, 'Ezt nem adhatod oda.', 'hiba') end
    if #(GetEntityCoords(GetPlayerPed(p.id)) - GetEntityCoords(GetPlayerPed(q.id))) > 4.0 then return Uzen(p, 'Túl messze van.', 'hiba') end
    db = egesz(db, 1, v.db) or v.db
    if v.m and db < v.db then return end
    if not Taska.ad(q, v.n, db, v.m) then return Uzen(p, q.nev .. ': nála nem fér el.', 'hiba') end
    v.db = v.db - db
    if v.db == 0 then p.taska[honnan] = nil end
    Taska.valtozott(p, v.n, -db)
    local mi = v.n == 'money' and penz(db) or ('%s, %d db'):format(Targyak[v.n].nev, db)
    Uzen(p, ('%s: átadtad ezt: %s'):format(q.nev, mi))
    Uzen(q, ('%s adott neked: %s'):format(p.nev, mi))
end)

local function hasznal(p, honnan)
    local v = honnan and p.taska[honnan]
    local d = v and Targyak[v.n]
    if not d or p.halott then return end
    if p.folyamat then return end
    if d.fegyver then
        p.fegyverSz = v.m and v.m.sz
        return Fegyver.elo(p, v.n)
    end
    if Hasznalat[v.n] then return Hasznalat[v.n](p) end
    if d.igazolvany then
        local m = { nev = p.nev, szul = p.szul, nem = p.nem, szam = p.szam }
        TriggerClientEvent('rr:igazolvany', p.id, m)
        for _, q in ipairs(Kozelben(p, 4.0)) do TriggerClientEvent('rr:igazolvany', q.id, m) end
        return
    end
    if d.javit then
        local auto = GetVehiclePedIsIn(GetPlayerPed(p.id))
        if auto ~= 0 then return Uzen(p, 'Szállj ki, és állj a kocsi mellé.', 'hiba') end
        return TriggerClientEvent('rr:javit', p.id)
    end
    if d.tankol then return TriggerClientEvent('rr:kannabol', p.id) end
    if d.gyogyit then
        if not Taska.elvesz(p, v.n, 1) then return end
        return TriggerClientEvent('rr:gyogyit', p.id, d.gyogyit)
    end
    if d.eszik or d.iszik then
        if (not d.eszik or p.ehseg >= 98) and (not d.iszik or p.szomj >= 98) then return Uzen(p, 'Most nem kívánod.') end
        if not Taska.elvesz(p, v.n, 1) then return end
        p.ehseg, p.szomj = kozt(p.ehseg + (d.eszik or 0), 0, 100), kozt(p.szomj + (d.iszik or 0), 0, 100)
        Allapot(p)
    end
end

Kapu('rr:hasznal', 700, function(p, honnan) hasznal(p, hely(honnan)) end)

Kapu('rr:gyorsHasznal', 500, function(p, n)
    n = egesz(n, 1, 5)
    if not n then return end
    local nev = p.egyeb.gyors['h' .. n]
    Taska.gyorsKuld(p, n)
    if not nev then return end
    for i = 1, Config.taska.hely do
        if p.taska[i] and p.taska[i].n == nev then return hasznal(p, i) end
    end
end)
