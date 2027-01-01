-- Fuvarozás a játékban: a kamion és a pótkocsi előállítása, rákapcsolás, út a célig, leadás
local kocsi, kocsiRendszam, kocsiAlap = 0, nil, nil   -- kocsiAlap: { motor, kaszni } ép állapotban, ahogy a játék számolja
local pot, potAlap = 0, 1.0
local f = nil                                         -- a fuvar: { nev, cel, cx, cy, pot, vege, park, jel, kor }
local tipp = nil

local function van(v) return v ~= 0 and DoesEntityExist(v) end

function KamionBenne()
    return van(kocsi) and GetVehiclePedIsIn(PlayerPedId(), false) == kocsi
end

local function arany(ertek, alap) return alap and alap > 0 and kozt(ertek / alap, 0, 1) or 1.0 end
local function allapot()
    if not van(kocsi) or not kocsiAlap then return 0, 0 end
    return arany(GetVehicleEngineHealth(kocsi), kocsiAlap[1]) * 100, arany(GetVehicleBodyHealth(kocsi), kocsiAlap[2]) * 100
end

-- Amit a játék hibával utasít vissza, az ne állítsa meg a fuvart: egyszer kiírja az F8-ba, és megy tovább
local szoltunk = {}
local function probal(nev, fn, ...)
    local l = table.pack(pcall(fn, ...))
    if l[1] then return table.unpack(l, 2, l.n) end
    if not szoltunk[nev] then
        szoltunk[nev] = true
        print(('RealRPG fuvar: %s: %s'):format(nev, tostring(l[2])))
    end
end

-- Az út legközelebbi pontja és iránya (fok). A játék úthálózatából; ha az nem felel, a talajból.
local function ut(x, y, z)
    local ok, hely, irany = probal('úthálózat', function()
        return GetClosestVehicleNodeWithHeading(vector3(x, y, z), Citizen.PointerValueVector(), Citizen.PointerValueFloat(), 1, 3.0, false)
    end)
    if ok and hely and (hely.x ~= 0 or hely.y ~= 0) then
        irany = irany or 0.0
        if math.abs(irany) <= 6.3 then irany = math.deg(irany) end
        return { x = hely.x, y = hely.y, z = hely.z, h = irany }
    end
end

local function szabad(x, y, sugar)
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local c = GetEntityCoords(v)
        if tav2(c.x, c.y, x, y) < sugar then return false end
    end
    return true
end

-- Hely a kamionnak a telephely körül: üres útszakasz, hosszában a pótkocsinak is
local function indulohely(d, hosszu)
    local en = GetEntityCoords(PlayerPedId())
    local z = d.z or en.z
    for _, e in ipairs({ { 0, 0 }, { 25, 0 }, { -25, 0 }, { 0, 25 }, { 0, -25 }, { 45, 45 }, { -45, -45 }, { 45, -45 }, { -45, 45 }, { 80, 0 }, { -80, 0 }, { 0, 80 }, { 0, -80 } }) do
        local p = ut(d.x + e[1], d.y + e[2], z)
        if p and tav2(p.x, p.y, d.x, d.y) < 160 then
            local a = math.rad(p.h)
            p.fx, p.fy = -math.sin(a), math.cos(a)
            if szabad(p.x, p.y, 6.0) and (not hosszu or szabad(p.x - p.fx * 11, p.y - p.fy * 11, 6.0)) then return p end
        end
    end
    -- Nincs út a közelben: a játékos elé
    local e, h = GetEntityForwardVector(PlayerPedId()), math.deg(GetEntityHeading(PlayerPedId())) % 360
    return { x = en.x + e.x * 9, y = en.y + e.y * 9, z = en.z, h = h, fx = e.x, fy = e.y }
end

local function kocsiTorol()
    if van(pot) then DeleteEntity(pot) end
    pot = 0
end

local function rakapcsolva()
    if not van(kocsi) or not van(pot) then return false end
    return probal('pótkocsi állapota', function()
        local ok, melyik = GetVehicleTrailerVehicle(kocsi, Citizen.PointerValueEntity())
        return ok and (not melyik or melyik == 0 or melyik == pot)
    end) and true or false
end

local function rakapcsol()
    probal('rákapcsolás', AttachVehicleToTrailer, kocsi, pot, 20.0)
    Wait(400)
    if rakapcsolva() then
        probal('támaszték', SetTrailerLegsRaised, pot)
        Uzenet('A pótkocsi rajta van.')
        return true
    end
    return false
end

-- A pótkocsi felépítménye ---------------------------------------------------------------------------------------------
local ALAK = {}      -- alkatrész hash -> fajta
for fajta, l in pairs(Kamion.alakok) do for _, n in ipairs(l) do ALAK[GetHashKey(n) & 0xFFFFFFFF] = fajta end end

local function felepitmeny(v)
    local t
    for _ = 1, 10 do
        t = probal('felépítmény', GetVehicleTuning, v)
        if t and not t.pending and t.installed and #t.installed > 0 then break end
        Wait(100)
    end
    if not t then return nil end
    -- A ponyvásnak is vannak doboz-elemei, ezért az az erősebb
    local van = {}
    for _, h in ipairs(t.installed or {}) do if ALAK[h] then van[ALAK[h]] = true end end
    return van.tartaly and 'tartaly' or van.ponyvas and 'ponyvas' or van.doboz and 'doboz' or van.platos and 'platos' or nil, t
end

-- Kirak egy pótkocsit, lehetőleg a kért felépítménnyel. A játék sorsolja, melyik jön: először átszereli, aztán újat kér.
function PotKirak(modell, alak, x, y, z, h)
    for proba = 1, alak and 6 or 1 do
        local v = CreateVehicle(modell, x, y, z, h)
        if v == 0 then return 0 end
        if not alak then return v end
        local most, t = felepitmeny(v)
        if t then
            local l = {}
            for i, k in ipairs(t.installed or {}) do l[i] = ('%08x'):format(k) end
            print(('RealRPG pótkocsi: kell %s, lett %s, preset %08x: %s'):format(alak, tostring(most), t.preset or 0, table.concat(l, ' ')))
        end
        -- Ha a nevekből nem derül ki, mi ez, elfogadja
        if not most or most == alak then return v end
        for _, hely in ipairs(t.slots or {}) do
            for _, o in ipairs(hely.options or {}) do
                if ALAK[o] == alak then
                    probal('átszerelés', SetVehicleTuningPart, v, hely.hash, o)
                    Wait(1200)
                    if felepitmeny(v) == alak then return v end
                end
            end
        end
        if proba == 6 then return v end
        DeleteEntity(v)
        Wait(250)
    end
end

local function fuvarLezar()
    if not f then return end
    if f.jel then JelTorol(f.jel) end
    if f.kor then DeleteWorldMarker(f.kor) end
    UtvonalTorol()
    f, tipp = nil, nil
    Lap({ r = 'munka' })
    kocsiTorol()
end

RegisterNetEvent('rr:kamionKi', function(d)
    CreateThread(function()
        Zar()
        fuvarLezar()
        local p
        if not d.kint then
            p = indulohely(d, d.fuvar and d.fuvar.pot)
            local v = CreateVehicle(d.modell, p.x, p.y, p.z + 0.8, p.h, d.rendszam)
            if v == 0 then
                Uzenet('Itt most nem fér el a kamion. Próbáld meg újra.', 'hiba')
                return TriggerServerEvent('rr:kamionNemMent')
            end
            kocsi, kocsiRendszam = v, d.rendszam
            SetVehicleOnGroundProperly(v)
            kocsiAlap = { GetVehicleEngineHealth(v), GetVehicleBodyHealth(v) }
            if d.motor < 99 then SetVehicleEngineHealth(v, kocsiAlap[1] * d.motor / 100) end
            if d.kaszni < 99 then SetVehicleBodyHealth(v, kocsiAlap[2] * d.kaszni / 100) end
            TriggerEvent('rr:tele', d.rendszam, d.tank)
            TaskWarpPedIntoVehicle(PlayerPedId(), v, -1)
            Wait(600)
        end
        if not d.fuvar then return Uzenet('Kint van a kamion. Visszaállni bármelyik fuvarközpontba tudsz.') end
        local u = d.fuvar
        -- A cél rögtön látszik: útvonal, jel, nyíl. A pótkocsi csak ezután jön.
        f = { nev = u.nev, cel = u.cel, cx = u.cx, cy = u.cy, pot = u.pot ~= nil, vege = u.ido and GetGameTimer() + u.ido * 1000 }
        f.jel = TerkepJel(u.cx, u.cy, nil, CEL_JEL, u.cel)
        Lap({ r = 'munka', munka = { cim = u.cel, felirat = ('%s, %s'):format(u.nev, u.potnev:lower()), ido = u.ido } })
        Uzenet(('Rakomány: %s. Cél: %s'):format(u.nev, u.cel))
        Utvonal(u.cx, u.cy)
        if u.pot then
            p = p or indulohely(d, false)
            -- Bérelt vagy most kiállított kamionnál közvetlenül mögé, különben a telephely elé
            local px, py = d.kint and p.x or p.x - p.fx * 10.5, d.kint and p.y or p.y - p.fy * 10.5
            local v = PotKirak(u.pot, u.alak, px, py, p.z + 0.8, p.h)
            if v == 0 then
                Uzenet('A pótkocsi nem fért el. Próbáld meg újra.', 'hiba')
                return TriggerServerEvent('rr:kamionNemMent')
            end
            pot = v
            SetVehicleOnGroundProperly(v)
            potAlap = GetVehicleBodyHealth(v)
            if not d.kint then
                Wait(500)
                rakapcsol()
            end
        end
        if u.pot and not rakapcsolva() then Uzenet('Tolass a pótkocsihoz, és kapcsold rá.') end
        if u.ido then Uzenet(('Sürgős: %d perced van.'):format(math.ceil(u.ido / 60))) end
    end)
end)

RegisterNetEvent('rr:fuvarVege', fuvarLezar)

RegisterNetEvent('rr:kamionBe', function()
    fuvarLezar()
    if KamionBenne() then TaskLeaveVehicle(PlayerPedId(), kocsi, 0) end
    kocsi, kocsiRendszam = 0, nil
end)

function KamionLe(helyId)
    local m, k = allapot()
    TriggerServerEvent('rr:kamionLe', helyId, m, k)
end

-- Mit lehet most csinálni -------------------------------------------------------------------------------------------
function KamionTipp() return tipp end

function KamionE()
    if not f then return end
    if tipp == 'Pótkocsi rákapcsolása' then
        CreateThread(function() if not rakapcsol() then Uzenet('Nem sikerült. Állj egyenesen a pótkocsi elé, közel hozzá.', 'hiba') end end)
    elseif tipp == 'Rakomány leadása' then
        CreateThread(function()
            if not Csik('Lerakodás', 6000) or not f then return end
            local m, k = allapot()
            local raktar = f.pot and arany(GetVehicleBodyHealth(pot), potAlap) or k / 100
            TriggerServerEvent('rr:kamionKesz', raktar, m, k)
        end)
    end
end

CreateThread(function()
    local jelentett, eltunt, utvonalkor = 0, 0, 0
    while true do
        if not f then
            tipp = nil
            Wait(500)
            if van(kocsi) and GetGameTimer() - jelentett > 20000 and KamionBenne() then
                jelentett = GetGameTimer()
                TriggerServerEvent('rr:kamionAllapot', allapot())
            end
        else
            local en = GetEntityCoords(PlayerPedId())
            local d = tav2(en.x, en.y, f.cx, f.cy)
            -- Ha eltűnt az útvonal (más jelölést tett ki, majd levette), visszateszi
            if d > 200 and GetGameTimer() - utvonalkor > 5000 then
                utvonalkor = GetGameTimer()
                if probal('útvonal állapota', IsWaypointActive) == false then Utvonal(f.cx, f.cy) end
            end
            local cel = math.atan(f.cx - en.x, f.cy - en.y)
            local kam = -GetFinalRenderedCamRot(2).z
            Lap({ r = 'irany', tav = math.floor(d), fok = math.floor(math.deg(cel - kam) + 0.5) })
            local uj = nil
            local benne = KamionBenne()
            if benne then
                local seb = GetEntitySpeed(kocsi)
                local rajta = not f.pot or rakapcsolva()
                -- A célnál: az úthálózat legközelebbi pontja a parkolóhely, ha az ott van az épületnél
                if d < 150 and not f.park then
                    local p = ut(f.cx, f.cy, en.z)
                    if not p or tav2(p.x, p.y, f.cx, f.cy) > 60 then p = { x = f.cx, y = f.cy, z = en.z } end
                    f.park = p
                    local ok, g = GetGroundZFor_3dCoord(p.x, p.y, p.z + 3.0)
                    f.kor = CreateWorldMarker(0x94FDAE17, p.x, p.y, (ok and g or p.z) + 0.05, 0.0, 0.0, 0.0, 6.0, 6.0, 0.5, 'COLOR_YELLOW', 200) or nil
                    Uzenet(f.pot and 'Állj meg a megjelölt helyen a pótkocsival.' or 'Állj meg a megjelölt helyen.')
                end
                local mellette = f.pot and van(pot) and #(GetEntityCoords(pot) - GetEntityCoords(kocsi)) < 22.0
                if f.park and (rajta or mellette) and seb < 0.8 and (tav2(en.x, en.y, f.park.x, f.park.y) < 14.0 or d < 35.0) then
                    uj = 'Rakomány leadása'
                elseif not rajta and mellette and seb < 2.0 then
                    uj = 'Pótkocsi rákapcsolása'
                end
            end
            tipp = uj
            -- Tönkrement?
            local baj = (van(kocsi) and IsEntityDead(kocsi)) or (f.pot and van(pot) and arany(GetVehicleBodyHealth(pot), potAlap) < 0.15)
            -- Ha a kamion eltűnt a világból (elvitték, elsüllyedt), egy percig vár
            eltunt = (not van(kocsi) or (f.pot and not van(pot))) and eltunt + 1 or 0
            if baj or eltunt > 240 then
                eltunt = 0
                TriggerServerEvent('rr:kamionBukik')
                Wait(3000)
            end
            Wait(250)
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    if van(pot) then DeleteEntity(pot) end
    if van(kocsi) then DeleteEntity(kocsi) end
end)
