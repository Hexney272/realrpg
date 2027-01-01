-- Boltok, bank, garázs... a térképen és a világban, és a ledobott tárgyak
local helyek = HelyLista()
local jelek = {}                  -- hely azonosító -> térképjelölő
local jelolo, jeloloId = nil, nil -- a legközelebbi hely köre a földön
local foldi = {}
local kozel, kozelF = nil, nil

local CSO = 0x94FDAE17
local NYIT = { bolt = 'rr:bolt', bank = 'rr:bank', garazs = 'rr:garazs', autok = 'rr:autok', munka = 'rr:munkak', stilus = 'rr:stilus', kamion = 'rr:kamion', kut = 'rr:bolt', szolgalat = 'rr:szolgalat', mosoda = 'rr:mosoda', muhely = 'rr:muhely', horgasz = 'rr:horgasz', halpiac = 'rr:halpiac' }

local ALAP = 'blip_style_location'
-- jel: { stílus, ikon }. kozeli: a radaron csak akkor látszik, ha tényleg ott van, a szélére nem tapad ki; a nagy térképen mindig.
function TerkepJel(x, y, z, jel, nev, kozeli)
    local function tesz(stilus) return BlipAddForCoords(GetHashKey(stilus) & 0xFFFFFFFF, x + 0.0, y + 0.0, (z or 5.0) + 0.0) end
    local h = tesz(jel[1])
    if not h or h == 0 then h = tesz(ALAP) end
    if not h or h == 0 then return nil end
    if jel[2] then SetBlipSprite(h, GetHashKey(jel[2]) & 0xFFFFFFFF, true) end
    if kozeli then BlipAddModifier(h, GetHashKey('blip_modifier_short_range') & 0xFFFFFFFF) end
    SetBlipCustomName(h, nev)
    if SetBlipInLegend then SetBlipInLegend(h, true) end
    return h
end
-- A játék mutatót vár, a puszta számot szó nélkül eldobja
function JelTorol(h) RemoveBlip(Citizen.PointerValueIntInitialized(h)) end
-- A munkák és fuvarok célja: ez a radar szélén is mutatja az irányt
CEL_JEL = { 'blip_style_objective' }

local function jelez(h, kell)
    if kell and not jelek[h.id] then
        local f = Config.helyFajtak[h.tipus]
        jelek[h.id] = TerkepJel(h.x, h.y, h.z, f.jel, f.cim, true)  -- fajtánként egy név: így a jelmagyarázat rövid marad
    elseif not kell and jelek[h.id] then
        JelTorol(jelek[h.id])
        jelek[h.id] = nil
    end
end

function HelyekUj(atirt)
    if jelolo then DeleteWorldMarker(jelolo) jelolo, jeloloId = nil, nil end
    for _, h in ipairs(helyek) do
        local a = atirt[h.id]
        if a and (h.x ~= a.x or h.y ~= a.y or h.z ~= a.z) then
            jelez(h, false)
            h.x, h.y, h.z, h.h = a.x, a.y, a.z, a.h
        end
    end
end
RegisterNetEvent('rr:helyek', function(l) if En then HelyekUj(l) end end)

-- Ami mindig látszik, és ami csak a közelben. Körönként pár darab, hogy ne akadjon meg a játék.
CreateThread(function()
    while true do
        Wait(1500)
        if En then
            local en = GetEntityCoords(PlayerPedId())
            for i, h in ipairs(helyek) do
                jelez(h, Config.helyFajtak[h.tipus].mind or tav2(en.x, en.y, h.x, h.y) < Config.kozeliJel)
                if i % 25 == 0 then Wait(0) end
            end
        end
    end
end)

RegisterNetEvent('rr:foldi', function(id, f) foldi[id] = f or nil end)

function FoldiKozel()
    if TaroloNyitva() then return TaroloNyitva().t end
    local en, l = GetEntityCoords(PlayerPedId()), {}
    for id, f in pairs(foldi) do
        if #(en - vector3(f.x, f.y, f.z)) <= Config.foldi.tav then
            for i, v in ipairs(f.t) do l[#l + 1] = { id = id, i = i, n = v.n, db = v.db, m = v.m } end
        end
    end
    return l
end

-- Kör a földön: csak a legközelebbi helynek, 40 méterről
local function kor(h, en)
    if h and h.id == jeloloId then return end
    if jelolo then DeleteWorldMarker(jelolo) jelolo, jeloloId = nil, nil end
    if not h then return end
    local van, g = GetGroundZFor_3dCoord(h.x + 0.0, h.y + 0.0, (h.z or en.z) + 2.5)
    if not van then return end
    jelolo = CreateWorldMarker(CSO, h.x + 0.0, h.y + 0.0, g + 0.05, 0.0, 0.0, 0.0, 1.6, 1.6, 0.35, 'COLOR_YELLOW', 200)
    jeloloId = jelolo and h.id or nil
end

local function felirat(h)
    if h.fajta == 'garazs' then
        return GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 and 'Autó beállítása' or h.nev
    elseif h.fajta == 'kamion' then
        return KamionBenne() and 'Kamion leadása' or h.nev
    elseif h.fajta == 'kut' then
        return GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 and 'Tankolás' or h.nev
    end
    if h.fajta == 'muhely' then return GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 and 'Javítás, tuning' or h.nev end
    return h.nev
end

function KozelHely(tipus) return kozel and kozel.tipus == tipus and kozel or nil end

-- Más részek is adhatnak dolgot az [E]-nek: fn(ped) -> felirat, tennivaló. Ami előbb ad, az nyer.
local helyzetek, akcio = {}, nil
function Helyzet(fn) helyzetek[#helyzetek + 1] = fn end
local function helyzet()
    akcio = nil
    local ped = PlayerPedId()
    for _, fn in ipairs(helyzetek) do
        local sz, mit = fn(ped)
        if sz then akcio = mit return sz end
    end
end

local mutat = nil
function Tipp(szoveg)  -- a képernyő alján: [E] szöveg
    if mutat == szoveg then return end
    mutat = szoveg
    Lap({ r = 'tipp', szoveg = szoveg, gomb = Config.billentyu.hasznal })
end

CreateThread(function()
    while true do
        Wait(200)
        if En then
            local en = GetEntityCoords(PlayerPedId())
            local leg, tav = nil, 1e9
            for _, h in ipairs(helyek) do
                local d = tav2(en.x, en.y, h.x, h.y)
                if h.z and math.abs(h.z - en.z) > 6 then d = d + 100 end
                if d < tav then leg, tav = h, d end
            end
            kor(tav < 40 and leg or nil, en)
            kozel = leg and tav <= (leg.z and (leg.sugar and 15.0 or Config.sugar) or leg.sugar or Config.sugarTerkep) and leg or nil
            kozelF = nil
            for id, f in pairs(foldi) do
                if #(en - vector3(f.x, f.y, f.z)) <= Config.foldi.tav then kozelF = id break end
            end
            local sz
            if Halott or Nyitva or Dolgozik or Bilincsben then sz = nil
            elseif helyzet() then sz = helyzet()
            elseif MunkaTipp() then sz = MunkaTipp()
            elseif KamionTipp() then sz = KamionTipp()
            elseif kozel and kozel.fajta ~= 'borton' then sz = felirat(kozel)
            elseif kozelF and not IsPedInAnyVehicle(PlayerPedId(), false) then sz = 'Tárgyak a földön' end
            Tipp(sz)
        end
    end
end)

RegisterCommand('rr_hasznal', function()
    if JatekE() then return end
    if Halott then return FeladE() end
    if not En or Nyitva or Dolgozik or Bilincsben then return end
    if helyzet() then return akcio() end
    if MunkaTipp() then return MunkaE() end
    if KamionTipp() then return KamionE() end
    if kozel and kozel.fajta == 'kamion' and KamionBenne() then return KamionLe(kozel.id) end
    if kozel then
        if kozel.fajta == 'kut' and GetVehiclePedIsIn(PlayerPedId(), false) ~= 0 then return AutoTankol(kozel.id) end
        if kozel.fajta == 'garazs' then AllapotKuld(GetVehiclePedIsIn(PlayerPedId(), false), true) end
        local szolgalatos = kozel.tipus == 'klinika' and Szolg and Szolg.frakcio == 'mento'
        local mit = szolgalatos and 'rr:szolgalat' or NYIT[kozel.fajta]
        if mit then TriggerServerEvent(mit, kozel.id) end
        return
    end
    if kozelF and not IsPedInAnyVehicle(PlayerPedId(), false) then TaskaNyit() end
end, false)
RegisterKeyMapping('rr_hasznal', 'RealRPG: használat', 'keyboard', Config.billentyu.hasznal)

RegisterNetEvent('rr:foldi', function() InventoryFold() end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for _, h in pairs(jelek) do JelTorol(h) end
end)
