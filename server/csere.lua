-- Csere két játékos között. Az ajánlat alatt minden tárgy a helyén marad; amikor mindketten elfogadták, egyetlen lépésben
-- cserél gazdát minden, vagy semmi. Bármi változik az ajánlatban, mindkét elfogadás törlődik.
Csere = {}
local TAV, VARJ, LEGTOBB = 3.0, 2.0, 15
local cserek, kerok = {}, {}   -- játékos id -> cseréje ; akit megkérdeztek -> { ki, vege }

local function kozel(a, b, tav)
    return GetPlayerRoutingBucket(a.id) == GetPlayerRoutingBucket(b.id) and #(GetEntityCoords(GetPlayerPed(a.id)) - GetEntityCoords(GetPlayerPed(b.id))) <= tav
end
local function masik(cs, p) return cs.a == p and cs.b or cs.a end

local function oldal(cs, p)
    local l, suly = {}, 0
    for i, e in ipairs(cs.ad[p.id]) do
        l[i] = { h = e.h, n = e.n, db = e.db }
        suly = suly + Targyak[e.n].suly * e.db
    end
    return { items = l, suly = suly, kesz = cs.kesz[p.id] == true }
end

local function kuld(cs)
    for _, p in ipairs({ cs.a, cs.b }) do
        local m = masik(cs, p)
        TriggerClientEvent('rr:csere', p.id, { open = true, n = cs.n, nev = m.nev, varj = math.max(0, VARJ - (GetGameTimer() - cs.valt) / 1000), en = oldal(cs, p), o = oldal(cs, m) })
    end
end

local function valtozott(cs)
    cs.n, cs.valt, cs.kesz = cs.n + 1, GetGameTimer(), {}
    kuld(cs)
end

local function vege(cs, szoveg, fajta)
    cs.vege = true
    for _, p in ipairs({ cs.a, cs.b }) do
        if cserek[p.id] == cs then
            cserek[p.id] = nil
            TriggerClientEvent('rr:csere', p.id, { open = false })
            if szoveg then Uzen(p, szoveg, fajta) end
        end
    end
end

-- Megváltozott a táskája: amit már nem tud adni, kikerül
function Csere.nez(p)
    local cs = cserek[p.id]
    if not cs or cs.vege then return end
    local marad = {}
    for _, e in ipairs(cs.ad[p.id]) do
        local v = p.taska[e.h]
        if v and v.n == e.n and v.db >= e.db then marad[#marad + 1] = e end
    end
    if #marad ~= #cs.ad[p.id] then
        cs.ad[p.id] = marad
        valtozott(cs)
    end
end

function Csere.vege(p, szoveg)
    kerok[p.id] = nil
    if cserek[p.id] then vege(cserek[p.id], szoveg or 'A csere megszakadt.') end
end

Kapu('rr:csereKer', 1500, function(p, kit)
    local q = Jatekos[egesz(kit, 1, 65535) or 0]
    if not q or q == p or p.halott or q.halott then return end
    if cserek[p.id] or cserek[q.id] or (kerok[q.id] and kerok[q.id].vege > os.time()) then return Uzen(p, 'Egyikőtök már csere közben van.', 'hiba') end
    if not kozel(p, q, TAV + 1) then return Uzen(p, 'Állj közelebb hozzá.', 'hiba') end
    kerok[q.id] = { ki = p.id, vege = os.time() + 20 }
    Uzen(p, ('Csere kérés elküldve: %s'):format(q.nev))
    TriggerClientEvent('rr:kerdes', q.id, 'csereValasz', ('%s cserélni szeretne veled'):format(p.nev), 20)
end)

Kapu('rr:csereValasz', 300, function(q, igen)
    local k = kerok[q.id]
    kerok[q.id] = nil
    local p = k and k.vege >= os.time() and Jatekos[k.ki]
    if not p then return end
    if igen ~= true then return Uzen(p, ('%s most nem cserél.'):format(q.nev)) end
    if cserek[p.id] or cserek[q.id] or p.halott or q.halott or not kozel(p, q, TAV + 1) then return Uzen(q, 'A csere most nem indítható.', 'hiba') end
    local cs = { a = p, b = q, n = 1, valt = GetGameTimer(), ad = { [p.id] = {}, [q.id] = {} }, kesz = {} }
    cserek[p.id], cserek[q.id] = cs, cs
    kuld(cs)
end)

Kapu('rr:csereBe', 100, function(p, h, db)
    local cs = cserek[p.id]
    h = egesz(h, 1, Config.taska.hely)
    local v = h and p.taska[h]
    if not cs or not v then return end
    if Targyak[v.n].kotott or v.m and v.m.f then return Uzen(p, 'Ezt nem adhatod oda.', 'hiba') end
    db = egesz(db, 1, v.db) or v.db
    local l = cs.ad[p.id]
    for i, e in ipairs(l) do
        if e.h == h then
            db = math.min(v.db, e.db + db)
            table.remove(l, i)
            break
        end
    end
    if #l >= LEGTOBB then return Uzen(p, ('Legfeljebb %d féle tárgyat ajánlhatsz.'):format(LEGTOBB), 'hiba') end
    l[#l + 1] = { h = h, n = v.n, db = db }
    valtozott(cs)
end)

Kapu('rr:csereKi', 100, function(p, h)
    local cs = cserek[p.id]
    for i, e in ipairs(cs and cs.ad[p.id] or {}) do
        if e.h == h then
            table.remove(cs.ad[p.id], i)
            return valtozott(cs)
        end
    end
end)

local function vegrehajt(cs)
    local a, b = cs.a, cs.b
    if not kozel(a, b, TAV + 2) or a.halott or b.halott then return vege(cs, 'A csere megszakadt.', 'hiba') end
    -- Előbb másolaton: csak ha minden stimmel, akkor lép életbe
    local function proba(p, ad, kap)
        local t = {}
        for i, v in pairs(p.taska) do t[i] = { n = v.n, db = v.db, m = v.m } end
        for _, e in ipairs(ad) do
            local v = t[e.h]
            if not v or v.n ~= e.n or v.db < e.db then return nil end
            v.db = v.db - e.db
            if v.db == 0 then t[e.h] = nil end
        end
        local q = { taska = t }
        for _, e in ipairs(kap) do if not Taska.berak(q, e.n, e.db, e.m) then return nil end end
        return t
    end
    -- Az adatot (gyári számot) mindkét oldalon előbb fel kell jegyezni
    for _, p in ipairs({ a, b }) do for _, e in ipairs(cs.ad[p.id]) do e.m = p.taska[e.h] and p.taska[e.h].m end end
    local ta, tb = proba(a, cs.ad[a.id], cs.ad[b.id]), proba(b, cs.ad[b.id], cs.ad[a.id])
    if not ta or not tb then
        Uzen(a, 'Valamelyikőtöknél nem fér el.', 'hiba')
        Uzen(b, 'Valamelyikőtöknél nem fér el.', 'hiba')
        return valtozott(cs)
    end
    local function felsorol(p)
        local l = {}
        for i, e in ipairs(cs.ad[p.id]) do l[i] = ('%dx %s'):format(e.db, e.n) end
        return #l > 0 and table.concat(l, ', ') or 'semmi'
    end
    print(('[RealRPG] csere: %s [%s] <-> %s [%s]'):format(a.nev, felsorol(a), b.nev, felsorol(b)))
    vege(cs, 'Sikeres csere.')
    a.taska, b.taska = ta, tb
    for _, p in ipairs({ a, b }) do
        Taska.valtozott(p)
        Penz.kuld(p)
        Ment(p)
    end
end

-- n: melyik ajánlatot látta, amikor rányomott. Ha azóta változott, nem számít.
Kapu('rr:csereKesz', 200, function(p, be, n)
    local cs = cserek[p.id]
    if not cs then return end
    if be == true and (n ~= cs.n or GetGameTimer() - cs.valt < VARJ * 1000 - 200) then return kuld(cs) end
    if be == true and #cs.ad[cs.a.id] == 0 and #cs.ad[cs.b.id] == 0 then return end
    cs.kesz[p.id] = be == true or nil
    if cs.kesz[cs.a.id] and cs.kesz[cs.b.id] then return vegrehajt(cs) end
    kuld(cs)
end)

Kapu('rr:csereVege', 200, function(p) Csere.vege(p) end)

CreateThread(function()
    while true do
        Wait(1000)
        for id, cs in pairs(cserek) do
            if id == cs.a.id and (cs.a.halott or cs.b.halott or not kozel(cs.a, cs.b, TAV + 3)) then
                vege(cs, 'Eltávolodtatok egymástól, a csere megszakadt.', 'hiba')
                break
            end
        end
    end
end)
