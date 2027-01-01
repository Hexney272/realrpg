-- Horgászat a játékos gépén: vízkeresés, mozdulatok, a felület vezetése, merülés, csónak.
local H = Horgasz
local m = nil              -- a futó horgászat: { all, x, y, z }
local G = 'gameplay@sports@fishing@shore@'
local MOZD = {
    dob = { G .. 'cast@release', 'base', 0 }, var = { G .. 'relaxed@idle', 'idle', 1 }, bevag = { G .. 'hooked@struggle', 'struggle_a', 0 },
    tart = { G .. 'hooked@struggle', 'struggle_b', 1 }, teker = { G .. 'reeling@med', 'reel', 1 }, gyors = { G .. 'reeling@fast', 'reel', 1 },
}
local most = nil
local function mozdul(nev)
    if most == nev then return end
    most = nev
    local a = MOZD[nev]
    if not a then return end
    CreateThread(function()
        RequestAnimDict(a[1])
        local vege = GetGameTimer() + 2000
        while not HasAnimDictLoaded(a[1]) do
            if GetGameTimer() > vege then return end
            Wait(30)
        end
        if most ~= nev or not m then return end
        TaskPlayAnim(PlayerPedId(), a[1], a[2], 4.0, -4.0, -1, a[3], 0.0, false, false, false)
    end)
end

-- Víz -----------------------------------------------------------------------------------------------------------
-- A vízszint az adott ponton, ha ott tényleg víz van, nem föld. Második: milyen mély (ha mérhető).
local function viz(x, y, z)
    local ok, van, h = pcall(GetWaterHeightNoWaves, x + 0.0, y + 0.0, z + 0.0)
    if not ok or not van or not h then return nil end
    local f, g = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, h + 30.0)
    if f and g > h - 0.35 then return nil end
    return h, f and h - g or nil
end
-- Van-e előtte víz, ahová be lehet dobni
local function elotte(ped)
    local c, e = GetEntityCoords(ped), GetEntityForwardVector(ped)
    local elozo = false
    for _, d in ipairs({ 4, 7, 10, 14, 18, 23 }) do
        local x, y = c.x + e.x * d, c.y + e.y * d
        local h = viz(x, y, c.z + 1.5)
        if h and math.abs(c.z - h) < 16 then
            if elozo then return { x = x, y = y, z = h } end
            elozo = true
        else elozo = false end
    end
end
local function arany(x, y, z, l)
    local db, ossz = 0, 0
    for _, r in ipairs(l) do
        for k = 0, 11 do
            ossz = ossz + 1
            if viz(x + r * math.sin(k * math.pi / 6), y + r * math.cos(k * math.pi / 6), z + 1.5) then db = db + 1 end
        end
    end
    return db / ossz
end
-- Milyen víz ez: a mocsár a térképről, a többi abból, milyen széles és milyen magasan van
local function fajta(v)
    for _, b in ipairs(H.mocsar) do if v.x > b[1] and v.x < b[2] and v.y > b[3] and v.y < b[4] and v.z < 6 then return 'mocsar' end end
    if v.z > 1.2 then return arany(v.x, v.y, v.z, { 25, 50, 90 }) > 0.5 and 'to' or 'folyo' end
    return arany(v.x, v.y, v.z, { 60, 120, 200 }) > 0.35 and 'tenger' or 'folyo'
end

-- Kézben van-e a bot. Ilyenkor a játék saját horgászata ne induljon el az egérre.
local function bot() return InventoryKez() == 'fishingrod' end
CreateThread(function()
    while true do
        if En and bot() then
            Wait(0)
            for _, g in ipairs({ 'INPUT_ATTACK', 'INPUT_AIM', 'INPUT_ATTACK2', 'INPUT_MELEE_ATTACK1' }) do DisableControlAction(0, g, true) end
        else Wait(400) end
    end
end)

local hol, holIdo = nil, 0
Helyzet(function(ped)
    if m or not bot() or IsPedInAnyVehicle(ped, false) or IsPedSwimming(ped) then return end
    if GetGameTimer() - holIdo > 600 then hol, holIdo = elotte(ped), GetGameTimer() end
    if not hol then return end
    return 'Bedobom', function()
        local v = elotte(ped)
        if not v then return Uzenet('Fordulj a víz felé.', 'hiba') end
        m = { all = 'keres', x = v.x, y = v.y, z = v.z, kezd = GetGameTimer() }
        TriggerServerEvent('rr:horgKezd', fajta(v))
    end
end)

local function vege()
    if not m then return end
    m, most = nil, nil
    Lap({ r = 'horg' })
    if Nyitva == 'horg' then Nyitva = nil SetNuiFocus(false, false) end
    if not Halott then ClearPedTasks(PlayerPedId()) end
end
RegisterNetEvent('rr:horg', function(d)
    if not d then return vege() end
    if not m then return end
    if d.all == 'var' then
        if Nyitva then Zar() end
        Nyitva = 'horg'
        SetNuiFocus(true, true)
        mozdul('dob')
        SetTimeout(2100, function() if m and m.all == 'var' then mozdul('var') end end)
    elseif d.all == 'harc' then
        mozdul('bevag')
        SetTimeout(900, function() if m and m.all == 'harc' and most == 'bevag' then mozdul('tart') end end)
    elseif d.all == 'dont' then mozdul('var') end
    m.all = d.all
    d.r, d.rk = 'horg', d.r
    Lap(d)
end)
RegisterNUICallback('horgMozd', function(d, cb)
    if m and m.all == 'harc' and MOZD[d.a or ''] then mozdul(d.a) end
    cb({})
end)

-- Az úszó a víz fölött látszik: a felület mindig a víz képernyőn lévő pontját követi
CreateThread(function()
    while true do
        if not m then Wait(300)
        else
            Wait(40)
            if m and m.all == 'keres' then
                if GetGameTimer() - m.kezd > 3000 then m = nil end
            elseif m then
                if Halott or Nyitva ~= 'horg' then
                    TriggerServerEvent('rr:horgMegse')
                    vege()
                else
                    local ok, van, x, y = pcall(GetScreenCoordFromWorldCoord, m.x + 0.0, m.y + 0.0, m.z + 0.25)
                    if ok and van and x then Lap({ r = 'horgHol', x = x, y = y }) end
                end
            end
        end
    end
end)

-- Megbízás ---------------------------------------------------------------------------------------------------------
local megb, megbJel = nil, nil
RegisterNetEvent('rr:horgMegb', function(d)
    if megbJel then JelTorol(megbJel) megbJel = nil end
    megb = d or nil
    if megb then megbJel = TerkepJel(megb.x, megb.y, nil, CEL_JEL, megb.nev .. ': ' .. megb.hova) end
end)
Helyzet(function(ped)
    if not megb or IsPedInAnyVehicle(ped, false) then return end
    local c = GetEntityCoords(ped)
    if tav2(c.x, c.y, megb.x, megb.y) < 24 then return 'Halak átadása', function() TriggerServerEvent('rr:horgAtad') end end
end)

-- Merülés -------------------------------------------------------------------------------------------------------------
local mer, merJel = nil, nil
local function merEl()
    if merJel then JelTorol(merJel) merJel = nil end
    if mer and mer.lada and DoesEntityExist(mer.lada) then DeleteEntity(mer.lada) end
    mer = nil
end
RegisterNetEvent('rr:horgMerul', function(d)
    merEl()
    if not d then return UtvonalTorol() end
    mer = d
    merJel = TerkepJel(d.x, d.y, nil, CEL_JEL, 'Merülés: ' .. d.nev)
    Utvonal(d.x, d.y)
end)
RegisterNetEvent('rr:buvar', function(mp)
    SetPedMaxTimeUnderwater(PlayerPedId(), mp and mp + 0.0 or 20.0)
end)
CreateThread(function()
    while true do
        Wait(800)
        if mer and not mer.lada then
            local c = GetEntityCoords(PlayerPedId())
            if tav2(c.x, c.y, mer.x, mer.y) < 70 then
                -- A fenék csak a közelben van betöltve, ezért itt méri meg. Ha nem méri, öt méter mélyen lebeg.
                local van, h = GetWaterHeightNoWaves(mer.x + 0.0, mer.y + 0.0, c.z + 20.0)
                local f, g = GetGroundZFor_3dCoord(mer.x + 0.0, mer.y + 0.0, (van and h or 0.0) + 5.0)
                mer.proba = (mer.proba or 0) + 1
                if f or mer.proba > 8 then
                    mer.z = f and g or (van and h or 0.0) - 5.0
                    local ok, o = pcall(CreateObject, 'prop_am_con_chest_lockup_01a', mer.x + 0.0, mer.y + 0.0, mer.z + 0.0, false, false, false)
                    mer.lada = ok and o ~= 0 and o or -1
                    if mer.lada == -1 then print('RealRPG: a merülés ládája nem rakható ki') else FreezeEntityPosition(mer.lada, true) end
                end
            end
        end
    end
end)
Helyzet(function(ped)
    if not mer or not mer.lada or IsPedInAnyVehicle(ped, false) then return end
    if #(GetEntityCoords(ped) - vector3(mer.x, mer.y, mer.z)) < 4.0 then return 'Láda felnyitása', function() TriggerServerEvent('rr:horgKincs') end end
end)

-- Vízi pontot keres a kikötő körül: a nyílt vízen, ahová a parttól végig víz vezet
local function nyiltViz(tol, ig, melyseg)
    local c = GetEntityCoords(PlayerPedId())
    local l = {}
    for r = tol, ig, 30 do
        for k = 0, 23 do
            local a = k * math.pi / 12
            local x, y = c.x + r * math.sin(a), c.y + r * math.cos(a)
            local h, mely = viz(x, y, c.z + 2.0)
            if h and (not mely or mely > melyseg) then
                local jo = 0
                for j = 0, 3 do if viz(x + 9 * math.sin(j * math.pi / 2), y + 9 * math.cos(j * math.pi / 2), c.z + 2.0) then jo = jo + 1 end end
                if jo == 4 then l[#l + 1] = { x = x, y = y, z = h, fok = math.deg(-a) % 360 } end
            end
        end
        if #l > 0 and ig < 260 then return l[1] end   -- csónaknak a legközelebbi jó
        Wait(0)
    end
    return l[1] and l[math.random(#l)]
end
RegisterNUICallback('horgViz', function(d, cb)
    cb({})
    CreateThread(function()
        if d.mit == 'merul' then
            local p = nyiltViz(H.merules.tav[1], H.merules.tav[2], 3.0)
            TriggerServerEvent('rr:horgMerul', d.hely, d.id, p and p.x, p and p.y)
        else
            local p = nyiltViz(8, 180, 1.2)
            TriggerServerEvent('rr:horgCsonak', d.hely, p and p.x, p and p.y, p and p.z, p and p.fok)
        end
    end)
end)
RegisterNetEvent('rr:horgCsonak', function(d)
    CreateThread(function()
        if Nyitva then Zar() end
        local v = CreateVehicle(GetModelKey(d.modell), d.x + 0.0, d.y + 0.0, d.z + 0.6, d.fok + 0.0, d.r)
        if v == 0 then return Uzenet('A csónakot most nem tudják vízre tenni.', 'hiba') end
        AutoTank(d.r, 100)
        TaskWarpPedIntoVehicle(PlayerPedId(), v, -1)
    end)
end)
-- Horgony: a csónak ne sodródjon el, amíg a fedélzetről horgászol
Helyzet(function(ped)
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 or GetPedInVehicleSeat(v, -1) ~= ped or GetEntitySpeed(v) > 1.5 or not IsThisModelABoat(GetEntityModel(v)) then return end
    local all = IsBoatAnchored(v)
    return all and 'Horgony felhúzása' or 'Horgony ledobása', function() SetBoatAnchor(v, not all) end
end)

-- Kincsesláda: a nyitás alatt ott térdel a láda előtt, a többiek is látják
RegisterNetEvent('rr:lap', function(nev) if nev == 'kincs' then CreateThread(function() Mozog('kincs') end) end end)
RegisterNetEvent('rr:kincsVege', function() MozogVege() end)

RegisterNetEvent('rr:horgVerseny', function(d)
    if d and d.ut then return Utvonal(d.x, d.y) end
    Lap({ r = 'horgVerseny', v = d or nil })
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    merEl()
    if megbJel then JelTorol(megbJel) end
end)
