-- Eladók, növények, munkaasztalok, feketepiac: a szerver küldi, mi van a közelben, a játékos játéka csak kirakja.
local dolgok = {}          -- azonosító -> { d = adat, e = { név -> tárgy vagy ember } }
local C, T = Illegal.rablas, Illegal.termesztes
local riasztoHang = nil

local function torolE(v)
    for _, o in pairs(v.e) do if DoesEntityExist(o) and not (v.d.fajta == 'parkolo' and ParkoloMarad(o)) then DeleteEntity(o) end end
    v.e, v.all = {}, nil
end

local function targy(modell, x, y, z, h, szilard)
    local ok, o = pcall(CreateObject, modell, x + 0.0, y + 0.0, z + 0.0, false, false, false)
    if not ok or not o or o == 0 then
        print(('RealRPG: ez a tárgy nem rakható ki: %s'):format(modell))
        return nil
    end
    SetEntityHeading(o, math.rad(h or 0))
    if szilard == false then SetEntityCollision(o, false, false, false) end
    return o
end

-- Mindenkinek ugyanaz az ember áll ott: az azonosítóból jön, melyik
local function emberke(id, x, y, z, h)
    local s = 7
    for i = 1, #id do s = (s * 31 + id:byte(i)) % 1000003 end
    local l = s % 2 == 0 and Emberek.m or Emberek.f
    local ped = CreatePed(4, l[s % math.min(30, #l) + 1][1], x + 0.0, y + 0.0, z + 1.0, math.rad(h))
    if not ped or ped == 0 then return nil end
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    return ped
end

local function elott(d, elore, jobbra)
    local r = math.rad(d.h)
    return d.x - math.sin(r) * elore + math.cos(r) * jobbra, d.y + math.cos(r) * elore + math.sin(r) * jobbra
end

local function magas(modell, alap)
    local ok, a, b = pcall(GetModelDimensions, modell)
    return ok and b and b.z and b.z > 0.2 and b.z < 2.0 and b.z or alap
end

local KIRAK = {}
-- Az eladó a pult mögött, a kassza a pulton, a széf mögötte a földön
function KIRAK.bolt(d, v)
    v.e.elado = emberke(d.id, d.x, d.y, d.z, d.h)
    local x, y = elott(d, 0.75, 0.0)
    v.e.pult = targy('prop_am_desk_wood_01a', x, y, d.z, d.h)
    local kx, ky = elott(d, 0.7, 0.35)
    v.e.kassza = targy('prop_am_till_01a', kx, ky, d.z + magas('prop_am_desk_wood_01a', 0.76), d.h + 180, false)
    local sx, sy = elott(d, -0.6, 0.9)
    v.e.szef = targy('prop_am_rob_safe_small_keypad_01a', sx, sy, d.z, d.h)
end
function KIRAK.vevo(d, v) v.e.ember = emberke(d.id, d.x, d.y, d.z, d.h) end
KIRAK.csempesz = function(d, v)
    v.e.ember = emberke(d.id, d.x, d.y, d.z, d.h)
    local x, y = elott(d, 0.2, 0.9)
    v.e.taska = targy('prop_am_con_bag_player_duffle_01a', x, y, d.z, d.h, false)
end
function KIRAK.noveny(d, v)
    v.e.cserep = targy(d.fazis == 0 and T.elszaradt or T.fazisok[d.fazis][2], d.x, d.y, d.z, (d.x * 37) % 360, false)
    v.all = d.fazis
end
function KIRAK.parkolo(d, v) v.e.auto = ParkoloKirak(d) end
function KIRAK.nyom(d, v) v.e.jel = targy('prop_am_police_evidencemarkers_01a', d.x, d.y, d.z, 0, false) end
function KIRAK.asztal(d, v) v.e.asztal = targy(Illegal.asztal.modell, d.x, d.y, d.z, d.h) end

-- Az eladó azt csinálja, amit a rablás állapota mond
local function eladoAllapot(v)
    local ped = v.e.elado
    if not ped or v.all == (v.d.allapot or '') then return end
    v.all = v.d.allapot or ''
    ClearPedTasks(ped)
    if v.all == 'kez' then
        TaskHandsUp(ped, -1, PlayerPedId(), -1, 0)
        SetTimeout(1500, function() if v.e.elado == ped and v.all == 'kez' then UpdateTaskHandsUpDuration(ped, 0) end end)
    elseif v.all == 'utana' then TaskCower(ped, 240000) end
end

RegisterNetEvent('rr:vilag', function(id, d)
    local v = dolgok[id]
    if not d then
        if v then dolgok[id] = nil torolE(v) end
        return
    end
    if not v then dolgok[id] = { d = d, e = {} } return end
    local regi = v.d
    v.d = d
    if d.fajta == 'noveny' and v.all and v.all ~= d.fazis or regi.x ~= d.x or regi.y ~= d.y or regi.h ~= d.h then torolE(v) v.kint = nil end
end)

-- Hol van az utca a térképes pont mellett. Az első odaérő méri meg, kétszer egymás után ugyanazt.
local function megmer(id, v)
    local p = Utca(v.d.x, v.d.y)
    if p and v.mert and math.abs(p.z - v.mert.z) < 0.05 and p.x == v.mert.x and p.y == v.mert.y then
        local kifele = math.deg(-math.atan(p.x - v.d.x, p.y - v.d.y)) % 360
        TriggerServerEvent('rr:vilagHely', id, p.x, p.y, p.z, kifele)
        v.mert = nil
        return
    end
    v.mert = p
end

CreateThread(function()
    while true do
        Wait(700)
        if En then
            local en, szol = GetEntityCoords(PlayerPedId()), false
            for id, v in pairs(dolgok) do
                local d = v.d
                local tav = tav2(en.x, en.y, d.x, d.y)
                if not d.z then
                    if tav < 90 then megmer(id, v) end
                elseif tav < 70 and not v.kint then
                    v.kint = true
                    KIRAK[d.fajta](d, v)
                elseif tav > 90 and v.kint then
                    v.kint = nil
                    torolE(v)
                end
                if d.fajta == 'bolt' then
                    if v.kint then eladoAllapot(v) end
                    if d.riaszt and tav < 80 then szol = math.max(szol or 0, 1 - tav / 80) end
                end
                if dolgok[id] ~= v then torolE(v) end  -- kirakás közben törölték
            end
            if szol ~= riasztoHang then
                riasztoHang = szol
                Lap({ r = 'riaszto', ero = szol or 0 })
            end
        end
    end
end)

-- Fegyvert fogott az eladóra
CreateThread(function()
    local ota = nil
    while true do
        Wait(150)
        local jo = false
        if En and C.be and not Halott and not Dolgozik and InventoryKez() and not C.nemFegyver[InventoryKez()] and not IsPedInAnyVehicle(PlayerPedId(), false) then
            local en = GetEntityCoords(PlayerPedId())
            for id, v in pairs(dolgok) do
                local d = v.d
                if d.fajta == 'bolt' and v.e.elado and not d.allapot and #(en - vector3(d.x, d.y, d.z)) < 7.5 and IsPlayerFreeAimingAtEntity(PlayerId(), v.e.elado) then
                    jo = true
                    ota = ota or GetGameTimer()
                    if GetGameTimer() - ota > 900 then
                        ota = nil
                        TriggerServerEvent('rr:rablas', id)
                        Wait(2500)
                    end
                    break
                end
            end
        end
        if not jo then ota = nil end
    end
end)

Helyzet(function(ped)
    if IsPedInAnyVehicle(ped, false) then return end
    local en, leg, d0 = GetEntityCoords(ped), nil, 2.6
    for _, v in pairs(dolgok) do
        local d = v.d
        if d.z and v.kint then
            local t = #(en - vector3(d.x, d.y, d.z + 1.0))
            if d.fajta == 'bolt' and d.allapot == 'kez' and t < 3.4 then
                -- A kassza és a széf közül az, amelyikhez közelebb áll
                local kx, ky = elott(d, 0.7, 0.35)
                local sx, sy = elott(d, -0.6, 0.9)
                local szefnel = tav2(en.x, en.y, sx, sy) < tav2(en.x, en.y, kx, ky)
                if szefnel and d.szef ~= 'ures' and d.szef ~= 'zar' or d.kasszaUres and d.szef ~= 'ures' and d.szef ~= 'zar' then
                    return d.szef == 'nyitva' and 'Széf kiürítése' or 'Széf kinyitása', function() TriggerServerEvent('rr:szef', d.id) end
                elseif not d.kasszaUres then
                    return d.nyitva and 'Pénz kiszedése' or 'Kassza kinyitása', function() TriggerServerEvent('rr:kassza', d.id) end
                end
            elseif d.fajta ~= 'bolt' and d.fajta ~= 'parkolo' and t < d0 then leg, d0 = d, t end
        end
    end
    if not leg then return end
    local id = leg.id
    if leg.fajta == 'noveny' then return leg.fazis == 0 and 'Elszáradt növény' or 'Növény gondozása', function() TriggerServerEvent('rr:noveny', tonumber(id:match('%d+'))) end end
    if leg.fajta == 'nyom' then return ({ huvely = 'Töltényhüvely', ver = 'Vérnyom', ujj = 'Ujjlenyomat' })[leg.mi] .. ' begyűjtése', function() TriggerServerEvent('rr:nyomFel', id) end end
    if leg.fajta == 'asztal' then return 'Munkaasztal', function() TriggerServerEvent('rr:asztal', tonumber(id:match('%d+'))) end end
    if leg.fajta == 'vevo' then return 'Beszélgetés', function() TriggerServerEvent('rr:vevo', id) end end
    if leg.fajta == 'csempesz' then return 'Beszélgetés', function() TriggerServerEvent('rr:csempesz', id) end end
end)

-- A megvett tipp: hol találja a vevőt vagy a csempészt
local talalkozo = nil
RegisterNetEvent('rr:talalkozo', function(d)
    if talalkozo then JelTorol(talalkozo) end
    talalkozo = TerkepJel(d.x, d.y, nil, CEL_JEL, d.nev)
    Utvonal(d.x, d.y)
end)
CreateThread(function()
    while true do
        Wait(3000)
        -- Ha odaért és látja, akit keres, a jelölés lekerül
        if talalkozo then
            local en = GetEntityCoords(PlayerPedId())
            for _, v in pairs(dolgok) do
                if (v.d.fajta == 'vevo' or v.d.fajta == 'csempesz') and v.d.z and #(en - vector3(v.d.x, v.d.y, v.d.z)) < 12 then
                    JelTorol(talalkozo)
                    talalkozo = nil
                    UtvonalTorol()
                    break
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for _, v in pairs(dolgok) do torolE(v) end
    if talalkozo then JelTorol(talalkozo) end
end)
