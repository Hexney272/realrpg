-- Műhely: az alkatrészek felpróbálása a saját autón, kamera körülötte. Ami nincs kifizetve, záráskor visszakerül.
MuhelyNyitva = false
local m = nil      -- { v, eredeti = { hely -> alkatrész }, probalt = { hely -> igaz }, cam, now, cel }

-- A kamera helye a kocsihoz képest: yaw 0 elölről, 90 balról, 180 hátulról; fel: fok; tav: méter; elore, magas: hová néz
local NEZET = {
    front34 = { 38, 14, 6.4, 45, 0.2, 0.0 }, front = { 14, 9, 5.2, 42, 1.0, -0.1 }, engine = { 12, 30, 4.2, 40, 1.5, 0.15 }, bonnet = { 20, 34, 4.8, 42, 1.2, 0.1 },
    side = { 90, 8, 6.6, 45, 0.0, -0.05 }, wheel = { 68, 5, 3.9, 38, 1.3, -0.35 }, rear34 = { 146, 14, 6.4, 45, -0.2, 0.05 }, rear = { 170, 9, 5.2, 42, -1.0, -0.1 },
    roof = { 120, 38, 6.2, 42, 0.0, 0.3 }, inside = { 180, 9, 1.35, 68, 0.75, 0.12 }, seats = { 8, 12, 1.25, 60, -0.55, 0.05 },
}

local function kamera()
    local n, c, h = m.now, GetEntityCoords(m.v), GetEntityHeading(m.v)
    local fx, fy = -math.sin(h), math.cos(h)
    local x, y, z = c.x + fx * n[5], c.y + fy * n[5], c.z + 0.3 + n[6]
    local a, fel = h + math.rad(n[1]), math.rad(n[2])
    local lapos = n[3] * math.cos(fel)
    -- A lap a bal oldalon van, ezért a kocsi a kép jobb felére kerül
    local dx, dy = -math.sin(a), math.cos(a)
    local ki = n[3] > 2 and 0.12 * n[3] or 0
    local ox, oy = dy * ki, -dx * ki
    SetCamCoord(m.cam, vector3(x + dx * lapos + ox, y + dy * lapos + oy, z + n[3] * math.sin(fel)))
    PointCamAtCoord(m.cam, vector3(x + ox, y + oy, z))
    SetCamFov(m.cam, n[4] + 0.0)
end

function MuhelyZar()
    if not m then return end
    local e = m
    m = nil
    if e.cam then
        RenderScriptCams(false, false, 0, true, false, 0)
        DestroyCam(e.cam, false)
    end
    if DoesEntityExist(e.v) then
        FreezeEntityPosition(e.v, false)
        for hely in pairs(e.probalt) do pcall(SetVehicleTuningPart, e.v, hely, e.eredeti[hely] or 0) end
    end
    -- Előbb kerüljön vissza minden, csak utána mérjen újra
    CreateThread(function()
        if next(e.probalt) then Wait(1500) end
        if not m then MuhelyNyitva = false end
    end)
end

RegisterNetEvent('rr:muhely', function(d)
    if Nyitva or m then return end
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 or GetPedInVehicleSeat(v, -1) ~= ped then return end
    if GetEntitySpeed(v) > 0.6 then return Uzenet('Előbb állj meg.', 'hiba') end
    CreateThread(function()
        MuhelyNyitva = true
        m = { v = v, eredeti = {}, probalt = {} }
        if d.tuning then
            local t, vege = nil, GetGameTimer() + 2500
            repeat
                local ok, x = pcall(GetVehicleTuning, v)
                t = ok and x and x.installed and not x.pending and x or nil
                if not t then Wait(150) end
            until t or GetGameTimer() > vege
            d.slots = {}
            for _, s in ipairs(t and t.slots or {}) do
                m.eredeti[s.hash] = s.item or 0
                if s.options and #s.options > 0 then d.slots[#d.slots + 1] = { s.hash, s.item or 0, s.options } end
            end
        end
        FreezeEntityPosition(v, true)
        m.now, m.cel = { table.unpack(NEZET.front34) }, { table.unpack(NEZET.front34) }
        local cam = CreateCamera(GetHashKey('DEFAULT_SCRIPTED_CAMERA'), false)
        if cam and cam ~= 0 then
            m.cam = cam
            kamera()
            SetCamActive(cam, true)
            RenderScriptCams(true, false, 0, true, false, 0)
        end
        Nyit('muhely', d)
        if Nyitva ~= 'muhely' then return MuhelyZar() end
        local en = m
        while m == en do
            local mozog = false
            for i = 1, 6 do
                local k = m.cel[i] - m.now[i]
                if math.abs(k) > 0.003 then m.now[i] = m.now[i] + k * 0.16 mozog = true end
            end
            if mozog and m.cam then kamera() end
            if not DoesEntityExist(v) or GetVehiclePedIsIn(PlayerPedId(), false) ~= v then Zar() break end
            Wait(0)
        end
    end)
end)

-- A lap ezeket közvetlenül ide küldi: próba és kamera. A szerver csak a fizetésnél lép be.
RegisterNUICallback('muhelyProba', function(d, cb)
    if not m or type(d.lista) ~= 'table' then return cb({ ok = false }) end
    for i, c in ipairs(d.lista) do
        local hely, mi = math.tointeger(tonumber(c[1])), math.tointeger(tonumber(c[2]))
        if not hely or not mi then return cb({ ok = false }) end
        local ok, jo, miert = pcall(SetVehicleTuningPart, m.v, hely, mi)
        if not ok or not jo then
            if i > 1 then break end   -- a csillogás nem minden színhez van meg, attól a szín még jó
            print(('RealRPG műhely: %08x %08x: %s'):format(hely, mi, tostring(ok and miert or jo)))
            return cb({ ok = false })
        end
        m.probalt[hely] = true
    end
    cb({ ok = true })
end)
-- Az F8-ba kiírja, milyen alkatrészhelyet nem ismerünk név szerint ezen a típuson
local kiirva = {}
RegisterNUICallback('muhelyIsmeretlen', function(d, cb)
    cb({})
    if not m or type(d.lista) ~= 'table' then return end
    local modell = ('%016x'):format(GetEntityModel(m.v) or 0)
    if kiirva[modell] then return end
    kiirva[modell] = true
    print(('RealRPG műhely: %s, névtelen helyek: %s'):format(modell, table.concat(d.lista, ', ')))
end)
RegisterNUICallback('muhelyKamera', function(d, cb)
    cb({})
    if not m or not m.cel then return end
    local n = type(d.nezet) == 'string' and NEZET[d.nezet]
    if n then
        local yaw = m.now[1]
        m.cel = { table.unpack(n) }
        m.cel[1] = yaw + (n[1] - yaw + 180) % 360 - 180   -- a rövidebb irányba forduljon
        m.alap = n[3]
    end
    if tonumber(d.x) then
        m.cel[1] = m.cel[1] + kozt(tonumber(d.x), -180, 180)
        m.cel[2] = kozt(m.cel[2] + kozt(tonumber(d.y) or 0, -60, 60), 2, 70)
    end
    if tonumber(d.zoom) then
        local alap = m.alap or 6.4
        m.cel[3] = kozt(m.cel[3] * (tonumber(d.zoom) > 0 and 1.1 or 0.9), alap * 0.5, alap * 1.7)
    end
end)

RegisterNetEvent('rr:muhelyKesz', function(d)
    if not m then return end
    local v = m.v
    m.probalt = {}     -- kifizetve: marad
    CreateThread(function()
        Lap({ r = 'muhelyMunka', ido = d.ido })
        Wait(d.ido)
        if DoesEntityExist(v) then
            if d.javit then SetVehicleFixed(v) end
            if d.javit or d.mos then pcall(SetVehicleDirtLevel, v, 0.0) end
        end
        if Nyitva == 'muhely' then Zar() else MuhelyZar() end
        AllapotNyugton(v, 4000)
        MuhelyNyitva = false
        if not DoesEntityExist(v) then return end
        AllapotUjra(v)
        AllapotKuld(v, true)
        Uzenet('Elkészült az autód.')
    end)
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then MuhelyZar() end end)
