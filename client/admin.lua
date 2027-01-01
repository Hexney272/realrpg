-- Admin: noclip, teleport a jelölésre, láthatatlanság, megfigyelés. A jogot a szerver adja, és minden műveletnél újra ellenőrzi.
local jog = false
local repul, lathatatlan, serthetetlen = false, false, false
local figyel = nil          -- { id, nev, x, y, z, cam }
local B = Config.adminBillentyu

local function allapot() Lap({ r = 'adminAllapot', noclip = repul, lathatatlan = lathatatlan, halhatatlan = serthetetlen }) end

local function jogot(van)
    jog = van and true or false
    if not jog then return end
    local h = {}
    for i, x in ipairs(HelyLista()) do h[i] = { id = x.id, nev = x.nev, tipus = x.tipus } end
    local cim = {}
    for t, f in pairs(Config.helyFajtak) do cim[t] = f.cim end
    Lap({ r = 'adminAdat', helyek = h, fajtak = cim, nevek = JarmuNevek })
    allapot()
end
RegisterNetEvent('rr:adminJog', jogot)
RegisterNetEvent('rr:belepes', function(d) jogot(d.admin) end)

-- Amit mozgatni kell: ő maga, vagy az autó, amit vezet
local function test()
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    return v ~= 0 and GetPedInVehicleSeat(v, -1) == ped and v or ped
end

local function latszik() SetEntityVisible(PlayerPedId(), not (lathatatlan or repul)) end

-- A játék radiánban adja a kamera szögét. Ha egyszer fokban jönne, abból látszik, hogy nagyobb egy teljes körnél.
local fokban = false
local function irany()
    local r = GetFinalRenderedCamRot(2)
    if math.abs(r.x) > 1.6 or math.abs(r.z) > 6.4 then fokban = true end
    local x, z = r.x, r.z
    if fokban then x, z = math.rad(x), math.rad(z) end
    return x, z
end

local function le(vk) return IsRawKeyDown(vk) end

local function noclipVege(e)
    local c = GetEntityCoords(e)
    SetEntityCollision(e, true, true, false)
    -- Ha a levegőben vagy a föld alatt hagyta abba, a talajra teszi
    local van, g = GetGroundZFor_3dCoord(c.x, c.y, c.z + 1.5)
    if not van then van, g = GetGroundZFor_3dCoord(c.x, c.y, 400.0) end
    if van then SetEntityCoords(e, c.x, c.y, g + 0.1) end
    FreezeEntityPosition(e, Fagyasztva and e == PlayerPedId())
    if e ~= PlayerPedId() then
        SetEntityVisible(e, true)
        SetVehicleOnGroundProperly(e)
    end
    latszik()
    SetTimeout(2500, function() if not repul and not serthetetlen and not Halott then SetEntityInvincible(PlayerPedId(), false) end end)
end

local function noclip()
    if repul then repul = false return end
    if not En or Halott or figyel or Nyitva == 'karakter' or Nyitva == 'reg' then return end
    if Nyitva then Zar() end
    repul = true
    allapot()
    Lap({ r = 'adminSav', cim = 'Noclip', gombok = { { 'W A S D', 'repülés' }, { 'SPACE', 'fel' }, { 'CTRL', 'le' }, { 'SHIFT', 'gyors' }, { 'ALT', 'lassú' }, { B.noclip, 'vége' } } })
    CreateThread(function()
        local e = test()
        local hol, elozo = GetEntityCoords(e), GetGameTimer()
        local x, y, z = hol.x, hol.y, hol.z
        FreezeEntityPosition(e, true)
        SetEntityCollision(e, false, false, false)
        SetEntityInvincible(PlayerPedId(), true)
        latszik()
        if e ~= PlayerPedId() then SetEntityVisible(e, false) end
        while repul and not Halott and DoesEntityExist(e) do
            local most = GetGameTimer()
            local dt = math.min(0.1, (most - elozo) / 1000)
            elozo = most
            -- Közben máshová vitték (teleport): onnan folytatja
            local c = GetEntityCoords(e)
            if #(c - vector3(x, y, z)) > 60.0 then x, y, z = c.x, c.y, c.z end
            local dol, ford = irany()
            local ex, ey, ez = -math.sin(ford) * math.cos(dol), math.cos(ford) * math.cos(dol), math.sin(dol)
            local elore = (le(0x57) and 1 or 0) - (le(0x53) and 1 or 0)
            local jobb = (le(0x44) and 1 or 0) - (le(0x41) and 1 or 0)
            local fel = (le(0x20) and 1 or 0) - (le(0x11) and 1 or 0)
            local v = (le(0x10) and 110.0 or le(0x12) and 3.0 or 22.0) * dt
            x = x + (ex * elore + math.cos(ford) * jobb) * v
            y = y + (ey * elore + math.sin(ford) * jobb) * v
            z = z + (ez * elore + fel) * v
            SetEntityCoordsNoOffset(e, vector3(x, y, z), false, false, false, 0.0)
            SetEntityHeading(e, ford)
            Wait(0)
        end
        repul = false
        Lap({ r = 'adminSav' })
        allapot()
        if DoesEntityExist(e) then noclipVege(e) else latszik() end
    end)
end

local viszi = false
local function odavisz(h)
    if viszi then return end
    viszi = true
    if Nyitva then Zar() end
    CreateThread(function()
        if repul then repul = false Wait(150) end
        Vidd(h)
        viszi = false
    end)
end

local TESZ = { noclip = noclip }
function TESZ.jeloles()
    if not IsWaypointActive() then return Uzenet('Nincs jelölés. Nyisd meg a térképet, és tegyél ki egyet.', 'hiba') end
    local c = GetWaypointCoords()
    if not c or (c.x == 0 and c.y == 0) then return Uzenet('A jelölés helyét nem adta meg a játék.', 'hiba') end
    odavisz({ x = c.x, y = c.y, auto = true })
end
function TESZ.vissza()
    if not ElozoHely then return Uzenet('Még nem vittek sehová.', 'hiba') end
    odavisz({ x = ElozoHely.x, y = ElozoHely.y, z = ElozoHely.z, auto = true })
end
function TESZ.lathatatlan()
    lathatatlan = not lathatatlan
    latszik()
    allapot()
    Uzenet(lathatatlan and 'Láthatatlan vagy.' or 'Újra látnak.')
end
function TESZ.halhatatlan()
    serthetetlen = not serthetetlen
    SetEntityInvincible(PlayerPedId(), serthetetlen or repul)
    allapot()
    Uzenet(serthetetlen and 'Halhatatlan vagy.' or 'Újra sérülhetsz.')
end
local function kozeli()
    local v = GetVehiclePedIsIn(PlayerPedId(), false)
    if v ~= 0 then return v end
    local en, d0 = GetEntityCoords(PlayerPedId()), 8.0
    for _, x in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(x) - en)
        if d < d0 then v, d0 = x, d end
    end
    if v == 0 then Uzenet('Nincs autó a közelben.', 'hiba') end
    return v
end
function TESZ.javit()
    local v = kozeli()
    if v == 0 then return end
    CreateThread(function()
        local vege = GetGameTimer() + 1500
        while not NetworkHasControlOfEntity(v) and GetGameTimer() < vege do NetworkRequestControlOfEntity(v) Wait(50) end
        SetVehicleFixed(v)
        SetVehicleDirtLevel(v, 0.0)
        Uzenet('Megjavítva.')
    end)
end
function TESZ.forgat()
    local v = kozeli()
    if v == 0 then return end
    local c = GetEntityCoords(v)
    SetEntityCoords(v, c.x, c.y, c.z + 0.5)
    SetEntityHeading(v, GetEntityHeading(v))
    SetVehicleOnGroundProperly(v)
end
-- Kirak egy pótkocsit magad elé, hogy meg lehessen nézni; az F8-ban látszik, miből áll
function TESZ.pottest(fajta)
    local d = Kamion.potkocsik[fajta]
    if not d then return end
    CreateThread(function()
        local ped = PlayerPedId()
        local c, e = GetEntityCoords(ped), GetEntityForwardVector(ped)
        local v = PotKirak('0x' .. d.modell:upper(), d.alak, c.x + e.x * 10, c.y + e.y * 10, c.z + 0.8, math.deg(GetEntityHeading(ped)) % 360)
        Uzenet(v ~= 0 and ('%s pótkocsi. Eltüntetni: /torolauto'):format(d.nev) or 'Itt nem fér el.', v == 0 and 'hiba' or nil)
    end)
end
RegisterNetEvent('rr:adminKliens', function(mit, a) if jog and TESZ[mit] then TESZ[mit](a) end end)

-- A gombok is a szerveren át mennek, így csak adminnak működnek
local function gomb(nev, leiras, mit, bill)
    RegisterCommand(nev, function()
        if not jog or not En or Halott then return end
        if figyel then return TriggerServerEvent('rr:figyelVege') end
        if Nyitva and Nyitva ~= 'admin' then return end
        if mit then TriggerServerEvent('rr:adminTedd', mit) elseif Nyitva then Zar() else TriggerServerEvent('rr:adminMenu') end
    end, false)
    RegisterKeyMapping(nev, 'RealRPG admin: ' .. leiras, 'keyboard', bill)
end
gomb('rr_admin', 'menü', nil, B.menu)
gomb('rr_noclip', 'noclip', 'noclip', B.noclip)
gomb('rr_jeloles', 'teleport a jelölésre', 'jeloles', B.jeloles)

RegisterNetEvent('rr:fagyaszt', function(be)
    Fagyasztva = be and true or false
    FreezeEntityPosition(test(), Fagyasztva)
end)

-- A halál és az új test alaphelyzetbe teszi ezeket, ezért időnként újra beállítja
CreateThread(function()
    while true do
        Wait(1000)
        if En and not Halott then
            if serthetetlen or repul then SetEntityInvincible(PlayerPedId(), true) end
            if lathatatlan then latszik() end
            if Fagyasztva then FreezeEntityPosition(test(), true) end
        end
    end
end)

-- Megfigyelés: kamera a másik mögött, a saját test közben áll -------------------------------------------------------
RegisterNetEvent('rr:figyel', function(id, nev, h)
    if figyel then return end
    if repul then repul = false Wait(200) end
    if Nyitva then Zar() end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) or Halott then
        Uzenet('Előbb szállj ki az autóból.', 'hiba')
        return TriggerServerEvent('rr:figyelVege')
    end
    local f = { id = id, x = h.x, y = h.y, z = h.z, hallott = GetGameTimer(), otthon = GetEntityCoords(ped) }
    f.cam = CreateCamera(GetHashKey('DEFAULT_SCRIPTED_CAMERA'), false)
    figyel = f
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    Lap({ r = 'adminSav', cim = 'Megfigyelés: ' .. nev, gombok = { { B.noclip, 'vége' } } })
    CreateThread(function()
        local kesz, szog = false, 0.0
        while figyel == f and not Halott do
            if GetGameTimer() - f.hallott > 5000 then TriggerServerEvent('rr:figyelVege') break end
            local p = GetPlayerFromServerId(f.id)
            local q = p and p >= 0 and GetPlayerPed(p) or 0
            local x, y, z, hatra = f.x, f.y, f.z, 4.5
            if q ~= 0 and DoesEntityExist(q) then
                local c = GetEntityCoords(q)
                x, y, z = c.x, c.y, c.z
                if IsPedInAnyVehicle(q, false) then hatra = 8.0 end
                local d = (GetEntityHeading(q) - szog + math.pi) % (2 * math.pi) - math.pi
                szog = szog + d * 0.06
            end
            SetFocusPosAndVel(vector3(x, y, z), vector3(0.0, 0.0, 0.0))
            SetCamCoord(f.cam, vector3(x + hatra * math.sin(szog), y - hatra * math.cos(szog), z + hatra * 0.35), false)
            PointCamAtCoord(f.cam, vector3(x, y, z + 0.6))
            if not kesz then
                kesz = true
                SetCamFov(f.cam, 50.0)
                SetCamActive(f.cam, true)
                RenderScriptCams(true, false, 0, true, false, 0)
            end
            Wait(0)
        end
        if figyel == f then figyel = nil end
        RenderScriptCams(false, false, 0, true, false, 0)
        SetCamActive(f.cam, false)
        DestroyCam(f.cam, false)
        ClearFocus()
        Lap({ r = 'adminSav' })
        for _ = 1, 15 do RequestCollisionAtCoord(f.otthon.x, f.otthon.y, f.otthon.z) Wait(100) end
        if not Halott then
            FreezeEntityPosition(PlayerPedId(), Fagyasztva)
            SetEntityInvincible(PlayerPedId(), serthetetlen)
        end
    end)
end)
RegisterNetEvent('rr:figyelHol', function(h)
    if figyel then figyel.x, figyel.y, figyel.z, figyel.hallott = h.x, h.y, h.z, GetGameTimer() end
end)
RegisterNetEvent('rr:figyelVege', function() figyel = nil end)

RegisterNetEvent('rr:kozlemeny', function(s) Lap({ r = 'kozlemeny', szoveg = s }) end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    if repul then
        local e = test()
        SetEntityCollision(e, true, true, false)
        FreezeEntityPosition(e, false)
        SetEntityVisible(e, true)
    end
    if figyel then
        RenderScriptCams(false, false, 0, true, false, 0)
        ClearFocus()
        FreezeEntityPosition(PlayerPedId(), false)
    end
    if repul or lathatatlan then SetEntityVisible(PlayerPedId(), true) end
end)
