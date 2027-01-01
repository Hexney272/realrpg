-- Mozdulatok kellékekkel, és a szerver által vezetett többlépéses műveletek eljátszása.
local kellek = {}          -- a kézben és a földön lévő kellékek
local most = nil           -- a futó mozdulat
CsikLeall = false          -- igaz: a várakozás szakadjon meg

local function probal(fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok then print('RealRPG: ' .. tostring(a)) return nil end
    return a, b
end

function KellekTorol()
    for _, o in ipairs(kellek) do if DoesEntityExist(o) then DeleteEntity(o) end end
    kellek = {}
end

-- A jobb kéz csontja. Nem minden test nevezi ugyanúgy.
local function kez(ped)
    for _, n in ipairs({ 'ph_r_hand', 'skel_r_hand', 'SKEL_R_Hand' }) do
        local i = probal(GetEntityBoneIndexByName, ped, n)
        if i and i >= 0 then return i end
    end
    local i = probal(GetPedBoneIndex, ped, 28422)
    return i and i >= 0 and i or nil
end

local function kellekek(m)
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    if m.kez then
        local b = kez(ped)
        local o = b and probal(CreateObject, m.kez, c.x, c.y, c.z - 3.0, true, false, false) or 0
        if o ~= 0 then
            kellek[#kellek + 1] = o
            probal(SetEntityCollision, o, false, false, false)
            probal(AttachEntityToEntity, o, ped, b, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1)
        end
    end
    if m.fold then
        local e = GetEntityForwardVector(ped)
        local x, y = c.x + e.x * 0.7, c.y + e.y * 0.7
        local van, g = GetGroundZFor_3dCoord(x, y, c.z + 0.5)
        local o = probal(CreateObject, m.fold, x, y, van and g or c.z - 1.0, true, false, false) or 0
        if o ~= 0 then
            kellek[#kellek + 1] = o
            probal(SetEntityCollision, o, false, false, false)
        end
    end
end

-- Elindítja a mozdulatot. Ha a játék nem ismeri az animációt, a művelet attól még megy, csak állva.
function Mozog(nev, kellekNelkul)
    local m = Mozdulatok[nev or '']
    if most == nev and m and m.flag ~= 0 then return true end
    MozogVege(true)
    if not m then return false end
    most = nev
    if not kellekNelkul then kellekek(m) end
    if DoesAnimDictExist and probal(DoesAnimDictExist, m.dict) == false then return false end
    RequestAnimDict(m.dict)
    local vege = GetGameTimer() + 2500
    while not HasAnimDictLoaded(m.dict) do
        if GetGameTimer() > vege then return false end
        Wait(30)
    end
    if most ~= nev then return false end
    local ok, miert = TaskPlayAnim(PlayerPedId(), m.dict, m.clip or 'base', 4.0, -4.0, -1, m.flag or 1, 0.0, false, false, false)
    if ok == false then print(('RealRPG: %s mozdulat: %s'):format(nev, tostring(miert))) end
    return ok ~= false
end
function MozogVege(csendben)
    if not most and #kellek == 0 then return end
    most = nil
    KellekTorol()
    if not csendben and PlayerPedId() ~= 0 and not IsEntityDead(PlayerPedId()) then ClearPedTasks(PlayerPedId()) end
end

-- Ügyességi próba: a mutatót a sávban kell megállítani. A lap méri, itt csak az [E] megy tovább neki.
local proba = nil
function JatekE()
    if not proba then return false end
    Lap({ r = 'jatekE' })
    return true
end
RegisterNUICallback('jatekKesz', function(d, cb)
    if proba then proba.kesz, proba.jo = true, d.jo == true end
    cb({})
end)
local function jatek(j)
    proba = {}
    local p, vege = proba, GetGameTimer() + 25000
    Lap({ r = 'jatek', kor = j.kor or 3, gomb = Config.billentyu.hasznal })
    while not p.kesz and GetGameTimer() < vege and not CsikLeall and not Halott do Wait(30) end
    proba = nil
    Lap({ r = 'jatek' })
    return p.jo == true
end

local fut = nil
RegisterNetEvent('rr:folyamat', function(id, lepesek)
    fut = id
    CsikLeall = false
    if Nyitva then Zar() end
    CreateThread(function()
        for i, l in ipairs(lepesek) do
            CreateThread(function() if fut == id then Mozog(l[3]) end end)
            local jo = Csik(l[1], l[2], true)
            if fut ~= id then break end
            if not jo then
                TriggerServerEvent('rr:lepesVege', id)
                break
            end
            local ered = true
            if l[4] then ered = jatek(l[4]) end
            if fut ~= id then break end
            TriggerServerEvent('rr:lepes', id, i, ered)
            if not ered then break end
        end
        if fut == id then fut = nil end
        if not fut then MozogVege() end
    end)
end)
RegisterNetEvent('rr:folyamatVege', function()
    if not fut then return end
    fut = nil
    CsikLeall = true
    MozogVege()
end)

-- Lerakás a világba: egy lépéssel maga elé, sík talajra
RegisterNetEvent('rr:lerak', function(mit)
    if Nyitva then Zar() end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return Uzenet('Szállj ki hozzá.', 'hiba') end
    local c, e = GetEntityCoords(ped), GetEntityForwardVector(ped)
    local tav = mit == 'asztal' and 1.4 or 0.9
    local x, y = c.x + e.x * tav, c.y + e.y * tav
    local van, g = GetGroundZFor_3dCoord(x, y, c.z + 0.6)
    if not van or math.abs(g - (c.z - 1.0)) > 1.2 then return Uzenet('Ide nem fér el. Keress egy sík helyet.', 'hiba') end
    if mit == 'asztal' then TriggerServerEvent('rr:asztalLe', x, y, g, math.deg(GetEntityHeading(ped)) % 360) else TriggerServerEvent('rr:ultet', x, y, g) end
end)

AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() then MozogVege() end
end)
