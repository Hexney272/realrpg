-- Szolgálat, segélyhívások, bilincs, kísérés, börtön a játékos oldalán
Szolg = nil                -- { frakcio, nev, rang, szolgalat }
Bilincsben = false
local kiserek, kisernek = nil, nil
local bortonben = nil
local jelek, ut = {}, nil  -- hívás -> térképjel ; melyikhez megy

RegisterNetEvent('rr:frakcio', function(d)
    Szolg = d or nil
    Lap({ r = 'frakcioAdat', btk = Btk })
    Lap({ r = 'muhelyAdat', csoportok = Muhely.csoportok })
    Lap({ r = 'horgAdat', halak = Horgasz.halak, fel = Horgasz.felszereles, ladak = Horgasz.ladak, ritkasag = Horgasz.ritkasag, vizek = Horgasz.vizek, csonak = Horgasz.csonak, esely = { Horgasz.esely[0], table.unpack(Horgasz.esely) } })
    Lap({ action = 'job', nev = d and d.nev, rang = d and d.rang, szolgal = d and d.szolgalat or false })
    if not d or not d.szolgalat then
        for id, h in pairs(jelek) do JelTorol(h) jelek[id] = nil end
        ut = nil
    end
end)

-- Hívások a térképen
local STILUS = { rendor = { 'blip_style_crime' }, mento = { 'blip_style_incapacitated' } }
RegisterNetEvent('rr:hivas', function(h)
    if jelek[h.id] then JelTorol(jelek[h.id]) end
    jelek[h.id] = TerkepJel(h.x, h.y, nil, STILUS[h.fr] or CEL_JEL, h.szoveg)
    if h.csendes then return end
    Lap({ r = 'hivas', szoveg = h.szoveg, hol = h.hol, fr = h.fr, gomb = Config.billentyu.szolgalat })
end)
RegisterNetEvent('rr:hivasVege', function(id)
    if jelek[id] then JelTorol(jelek[id]) jelek[id] = nil end
    if ut == id then ut = nil UtvonalTorol() end
end)
RegisterNetEvent('rr:hivasUt', function(id, x, y)
    ut = id
    Utvonal(x, y)
    Uzenet('Az útvonalat a térképen látod.')
end)

RegisterCommand('rr_szolgalat', function()
    if not En or Nyitva or Dolgozik or Bilincsben or Halott then return end
    TriggerServerEvent('rr:tablet')
end, false)
RegisterKeyMapping('rr_szolgalat', 'RealRPG: tablet, segélyhívó', 'keyboard', Config.billentyu.szolgalat)
RegisterCommand('112', function(_, args)
    if not En or Bilincsben then return end
    if #args == 0 then return TriggerServerEvent('rr:tablet') end
    local fr, l = 'rendor', { table.unpack(args) }
    local elso = l[1]:lower()
    if elso:find('^ment') then fr = 'mento' table.remove(l, 1) elseif elso:find('^rend') then table.remove(l, 1) end
    TriggerServerEvent('rr:segelyhivas', fr, table.concat(l, ' '))
end, false)

RegisterNetEvent('rr:lapZar', function(nev) if Nyitva == nev then Zar() end end)

-- Kéz fel
local felveve = false
RegisterCommand('kezfel', function()
    if not En or Halott or Nyitva or Dolgozik or Bilincsben or IsPedInAnyVehicle(PlayerPedId(), false) then return end
    felveve = not felveve
    if felveve then
        TaskHandsUp(PlayerPedId(), -1, 0, -1, 0)
        SetTimeout(1500, function() if felveve then UpdateTaskHandsUpDuration(PlayerPedId(), 0) end end)
    else ClearPedTasks(PlayerPedId()) end
end, false)
RegisterKeyMapping('kezfel', 'RealRPG: kéz fel', 'keyboard', Config.billentyu.kezfel)

-- Bilincs: hátratett kéz, nincs ütés, fegyver, beszállás
local TILOS = { 'INPUT_ATTACK', 'INPUT_ATTACK2', 'INPUT_AIM', 'INPUT_MELEE_ATTACK', 'INPUT_ENTER', 'INPUT_JUMP', 'INPUT_COVER', 'INPUT_VEH_EXIT' }
RegisterNetEvent('rr:bilincs', function(be)
    if be and Nyitva and Nyitva ~= 'karakter' then Zar() end
    Bilincsben, felveve = be, false
    local ped = PlayerPedId()
    pcall(SetEnableHandcuffs, ped, be, false)
    if not be then MozogVege() if not Halott then ClearPedTasks(ped) end return end
    CreateThread(function()
        local kovetkezo = 0
        while Bilincsben do
            for _, g in ipairs(TILOS) do DisableControlAction(0, g, true) end
            if GetGameTimer() > kovetkezo then
                kovetkezo = GetGameTimer() + 4000
                if not Halott and not IsPedInAnyVehicle(PlayerPedId(), false) then CreateThread(function() Mozog('bilincs') end) end
            end
            Wait(0)
        end
    end)
end)

-- Akit visznek, az a saját játékában kapcsolódik a másikhoz: így mindenki látja
RegisterNetEvent('rr:kisernek', function(id)
    kisernek = id or nil
    local ped = PlayerPedId()
    if not id then
        DetachEntity(ped, true, true)
        if not Halott then FreezeEntityPosition(ped, Fagyasztva) end
        return
    end
    CreateThread(function()
        while kisernek == id do
            local i = GetPlayerFromServerId(id)
            local o = i ~= -1 and GetPlayerPed(i) or 0
            ped = PlayerPedId()
            if o ~= 0 and not IsEntityAttached(ped) then
                FreezeEntityPosition(ped, false)
                AttachEntityToEntity(ped, o, -1, 0.35, 0.5, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
            end
            Wait(500)
        end
    end)
end)
RegisterNetEvent('rr:kiserek', function(d) kiserek = d or nil end)

RegisterNetEvent('rr:kocsiba', function(r)
    local ped = PlayerPedId()
    if not r then
        local v = GetVehiclePedIsIn(ped, false)
        if v ~= 0 then TaskLeaveVehicle(ped, v, 16) end
        return
    end
    CreateThread(function()
        Wait(300)
        r = r:gsub('%s', ''):upper()
        local en, leg, d0 = GetEntityCoords(ped), nil, 15.0
        for _, v in ipairs(GetGamePool('CVehicle')) do
            local d = #(GetEntityCoords(v) - en)
            if d < d0 and (GetVehicleNumberPlateText(v) or ''):gsub('%s', ''):upper() == r then leg, d0 = v, d end
        end
        if not leg then return end
        FreezeEntityPosition(ped, false)
        for _, ules in ipairs({ 1, 2, 0 }) do
            if IsVehicleSeatFree(leg, ules) then
                TaskWarpPedIntoVehicle(ped, leg, ules)
                return
            end
        end
    end)
end)

-- Börtön: a szerver számolja az időt, itt csak a határt őrzi
RegisterNetEvent('rr:borton', function(d)
    bortonben = d or nil
    Lap({ r = 'borton', mp = d and d.mp, ok = d and d.ok })
end)
RegisterNetEvent('rr:bortonIdo', function(mp) Lap({ r = 'borton', mp = mp, ok = bortonben and bortonben.ok }) end)
CreateThread(function()
    while true do
        Wait(2000)
        if bortonben and not Halott then
            local c = GetEntityCoords(PlayerPedId())
            if tav2(c.x, c.y, bortonben.x, bortonben.y) > bortonben.sugar then
                Vidd({ x = bortonben.x, y = bortonben.y })
                Uzenet('Innen nem mehetsz el, amíg nem telt le az időd.', 'hiba')
            end
        end
    end
end)

-- Amit az [E] ilyenkor csinál
local function sajatHivo(s) return function() TriggerServerEvent(s) end end
Helyzet(function(ped)
    if kiserek then
        local hol = 'Elengedés: ' .. kiserek.nev
        if Szolg and Szolg.frakcio == 'mento' and KozelHely('klinika') then hol = 'Átadás a kórháznak'
        else
            local en = GetEntityCoords(ped)
            for _, v in ipairs(GetGamePool('CVehicle')) do if #(GetEntityCoords(v) - en) < 4.0 then hol = 'Beültetés az autóba' break end end
        end
        return hol, sajatHivo('rr:kiseresE')
    end
    if bortonben then return 'Söprögetés (kevesebb idő)', sajatHivo('rr:bortonMunka') end
    if Szolg and Szolg.szolgalat and Szolg.frakcio == 'mento' and not IsPedInAnyVehicle(ped, false) then
        local en = GetEntityCoords(ped)
        for _, i in ipairs(GetActivePlayers()) do
            local id = GetPlayerServerId(i)
            local o = i ~= PlayerId() and GetPlayerPed(i) or 0
            if o ~= 0 and id ~= 0 and Player(id).state.rrHalott and #(GetEntityCoords(o) - en) < 3.0 then
                return 'Újraélesztés: ' .. (Player(id).state.rrNev or ''), function() TriggerServerEvent('rr:ujraeleszt', id) end
            end
        end
    end
end)
