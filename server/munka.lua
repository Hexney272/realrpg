-- Munkák: a szerver sorsolja a címeket, számolja az utat és fizet
Munka = {}

local function kuld(p)
    local m = p.munka
    local c = m and m.cimek[m.hol]
    TriggerClientEvent('rr:munka', p.id, m and { id = m.id, nev = m.def.nev, hol = m.hol, db = #m.cimek, x = c[1], y = c[2], cim = c[3],
        tett = m.def.tettek, ido = m.def.varakozas, kereset = m.kereset, auto = m.rendszam } or false)
end

local function lap(p, h)
    local l = {}
    for id, d in pairs(Munkak) do
        local sz, xp, kell = munkaSzint(p.egyeb.munka[id])
        l[#l + 1] = { id = id, nev = d.nev, leiras = d.leiras, szint = sz, xp = xp, kell = kell, kellSzint = d.szint, auto = d.auto and d.auto.nev }
    end
    table.sort(l, function(a, b) return a.kellSzint == b.kellSzint and a.nev < b.nev or a.kellSzint < b.kellSzint end)
    TriggerClientEvent('rr:lap', p.id, 'munka', { hely = h.id, nev = h.nev, munkak = l, most = p.munka and p.munka.id, kereset = p.munka and p.munka.kereset })
end

local function osszSzint(p)
    local m = 1
    for id in pairs(Munkak) do m = math.max(m, (munkaSzint(p.egyeb.munka[id]))) end
    return m
end

Kapu('rr:munkak', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'munka')
    if h then lap(p, h) end
end)

Kapu('rr:munkaKezd', 1500, function(p, helyId, id)
    local h, d = Ottvan(p, helyId, 'munka'), type(id) == 'string' and Munkak[id]
    if not h or not d or p.munka then return end
    if p.fuvar then return Uzen(p, 'Előbb fejezd be a kamionos fuvart.', 'hiba') end
    if osszSzint(p) < d.szint then return Uzen(p, ('Ehhez %d. szint kell bármelyik munkában.'):format(d.szint), 'hiba') end
    if d.targy and not Taska.ad(p, d.targy, d.db) then return Uzen(p, 'Nem férnek el a csomagok a táskádban.', 'hiba') end
    -- Címek ismétlés nélkül; az első kettő közül a közelebbi kerül előre, hogy ne cikázzon
    local marad, cimek, x, y = {}, {}, h.x, h.y
    for _, c in ipairs(Cimek) do
        local t = tav2(c[1], c[2], h.x, h.y)
        if t >= d.cimek[1] and t <= d.cimek[2] then marad[#marad + 1] = c end
    end
    for i = 1, math.min(d.db, #marad) do
        local legjobb
        for _ = 1, 3 do
            local j = math.random(#marad)
            if not legjobb or tav2(marad[j][1], marad[j][2], x, y) < tav2(marad[legjobb][1], marad[legjobb][2], x, y) then legjobb = j end
        end
        cimek[i] = table.remove(marad, legjobb)
        x, y = cimek[i][1], cimek[i][2]
    end
    p.munka = { id = id, def = d, cimek = cimek, hol = 1, x = h.x, y = h.y, mikor = os.time(), kereset = 0 }
    if d.auto then
        local r = ('CEG%04d'):format(math.random(0, 9999))
        p.munka.rendszam = r
        Auto.kihoz(p, { rendszam = r, modell = d.auto.modell, tank = 100, nev = d.auto.nev })
    end
    kuld(p)
end)

Kapu('rr:munkaKesz', 1500, function(p)
    local m = p.munka
    if not m or p.halott then return end
    local c = m.cimek[m.hol]
    local ped = GetPlayerPed(p.id)
    local hol = GetEntityCoords(ped)
    if tav2(hol.x, hol.y, c[1], c[2]) > 32.0 or GetVehiclePedIsIn(ped) ~= 0 then return end
    local ut = tav2(m.x, m.y, c[1], c[2])
    -- 200 km/h-nál gyorsabban légvonalban sem lehet odaérni
    if os.time() - m.mikor < ut / 55.0 + m.def.varakozas / 1000 - 1 then return Uzen(p, 'Ez túl gyors volt. Várj egy kicsit.', 'hiba') end
    if m.def.targy and not Taska.elvesz(p, m.def.targy, 1) then return Uzen(p, 'Nincs nálad a csomag.', 'hiba') end
    local sz = munkaSzint(p.egyeb.munka[m.id])
    local ber = math.floor((m.def.meg + ut * m.def.meter) * (1 + (math.min(sz, MunkaSzint.plafon) - 1) * MunkaSzint.plusz) * Gazdasag.szorzo)
    p.egyeb.munka[m.id] = (p.egyeb.munka[m.id] or 0) + MunkaSzint.tapasztalat
    m.kereset, m.x, m.y, m.mikor, m.hol = m.kereset + ber, c[1], c[2], os.time(), m.hol + 1
    if not Penz.ad(p, 'cash', ber, m.def.nev) then Penz.ad(p, 'bank', ber, m.def.nev) end
    local uj = munkaSzint(p.egyeb.munka[m.id])
    if uj > sz then Uzen(p, ('%s: elérted a %d. szintet.'):format(m.def.nev, uj)) end
    if m.hol > #m.cimek then
        Uzen(p, ('Kész a kör. Ma ezzel kerestél: %s'):format(penz(m.kereset)))
        return Munka.vege(p)
    end
    kuld(p)
end)

function Munka.vege(p, kilep)
    local m = p.munka
    if not m then return end
    p.munka = nil
    if m.def.targy then
        local db = Taska.db(p, m.def.targy)
        if db > 0 then Taska.elvesz(p, m.def.targy, db) end
    end
    if m.rendszam then
        local r = m.rendszam
        Auto.nyitott[r], Auto.tank[r] = nil, nil
        if not kilep then TriggerClientEvent('rr:cegesVissza', p.id, r) end
        SetTimeout(kilep and 0 or 20000, function()
            local v = Auto.keres(r)
            if v then DeleteEntity(v) end
        end)
    end
    if not kilep then kuld(p) end
end

Kapu('rr:munkaVege', 1500, function(p)
    if not p.munka then return end
    Munka.vege(p)
    Uzen(p, 'Leadtad a munkát.')
end)
