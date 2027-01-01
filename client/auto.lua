-- Autók: létrehozás, zár, öv, benzin, sebességmérő
local zart = {}                 -- rendszám -> igaz
local tank = {}                 -- rendszám (vagy jármű) -> üzemanyag
local ov = false

local function rendszam(v)
    local r = v ~= 0 and GetVehicleNumberPlateText(v)
    return r and r ~= '' and r:gsub('%s', ''):upper() or nil
end

function Rendszam(v) return rendszam(v) end
function AutoTank(r, t) tank[r] = t end
function AutoZart(r) return zart[r] == true end

-- A sofőr autója (utasként 0)
local function vezet()
    local ped = PlayerPedId()
    if IsEntityDead(ped) or not IsPedInAnyVehicle(ped, false) then return 0 end
    local v = GetVehiclePedIsUsing(ped, false)
    if not v or v == 0 then return 0 end
    for ules = 0, 7 do if GetPedInVehicleSeat(v, ules) == ped then return 0, v end end
    return v, v
end

RegisterNetEvent('rr:autoki', function(d)
    CreateThread(function()
        Zar()
        local ped = PlayerPedId()
        local e, irany = GetEntityForwardVector(ped), math.deg(GetEntityHeading(ped)) % 360
        local c = GetEntityCoords(ped)
        local v = CreateVehicle(d.modell:match('^0x') and d.modell or GetModelKey(d.modell), c.x + e.x * 4.5, c.y + e.y * 4.5, c.z + 0.6, irany, d.rendszam)
        if v == 0 then return Uzenet('Itt nem fér el az autó. Állj szabad helyre, és kérd ki a garázsból.', 'hiba') end
        tank[d.rendszam] = d.tank
        SetVehicleOnGroundProperly(v)
        if d.all then AllapotVissza(v, d.all) end
        -- Beülteti: a VI:MP attól fogva osztja meg a többiekkel, hogy vezetik
        TaskWarpPedIntoVehicle(PlayerPedId(), v, -1)
    end)
end)

RegisterNetEvent('rr:autobe', function()
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 then return end
    TaskLeaveVehicle(ped, v, 0)
end)

RegisterNetEvent('rr:cegesVissza', function(r)
    local _, v = vezet()
    if v and rendszam(v) == r then
        TaskLeaveVehicle(PlayerPedId(), v, 0)
        Uzenet('A céges autót elviszik.')
    end
end)

-- Zár -------------------------------------------------------------------------------------------------------
RegisterNetEvent('rr:zar', function(r, zar) zart[r] = zar or nil end)
RegisterNetEvent('rr:zarak', function(l) zart = {} for _, r in ipairs(l) do zart[r] = true end end)

CreateThread(function()
    local allitott = {}
    while true do
        Wait(700)
        if En then
            local uj = {}
            local en = GetEntityCoords(PlayerPedId())
            for _, v in ipairs(GetGamePool('CVehicle')) do
                if #(GetEntityCoords(v) - en) < 30.0 then
                    local r = rendszam(v)
                    if r and (zart[r] or allitott[v]) then
                        SetVehicleDoorsLocked(v, zart[r] and 2 or 1)
                        if zart[r] then uj[v] = true end
                    end
                end
            end
            allitott = uj
        end
    end
end)

local function kozeliAuto(tav)
    local en, leg, d0 = GetEntityCoords(PlayerPedId()), 0, tav
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(v) - en)
        if d < d0 then leg, d0 = v, d end
    end
    return leg
end

RegisterCommand('rr_zar', function()
    if not En or Halott or Nyitva then return end
    local _, v = vezet()
    v = v or kozeliAuto(8.0)
    local r = v ~= 0 and rendszam(v)
    if r then TriggerServerEvent('rr:zaras', r) end
end, false)
RegisterKeyMapping('rr_zar', 'RealRPG: autó zárása, nyitása', 'keyboard', Config.billentyu.zar)

RegisterCommand('rr_motor', function()
    local v = vezet()
    if v == 0 or Halott or Nyitva then return end
    local jar = GetIsVehicleEngineRunning(v)
    if not jar and (tank[rendszam(v) or v] or 50) <= 0 then return Uzenet('Üres a tank.', 'hiba') end
    SetVehicleEngineOn(v, not jar, false, true)
end, false)
RegisterKeyMapping('rr_motor', 'RealRPG: motor', 'keyboard', Config.billentyu.motor)

-- Öv ----------------------------------------------------------------------------------------------------------
RegisterCommand('rr_ov', function()
    local _, v = vezet()
    if not v or Halott or Nyitva then return end
    ov = not ov
    Lap({ hang = ov and 'be' or 'ki', ero = 0.35 })
    TriggerServerEvent('rr:ov', ov)
end, false)
RegisterKeyMapping('rr_ov', 'RealRPG: biztonsági öv', 'keyboard', Config.billentyu.ov)

-- Benzin -------------------------------------------------------------------------------------------------------
RegisterNetEvent('rr:tele', function(r, t)
    tank[r] = t
    local v = vezet()
    if v ~= 0 and rendszam(v) == r then SetVehicleEngineOn(v, true, true, false) end
end)

function AutoTankol(helyId)
    local v = vezet()
    local r = v ~= 0 and rendszam(v)
    if not r then return end
    if GetEntitySpeed(v) > 1.0 then return Uzenet('Előbb állj meg.', 'hiba') end
    if (tank[r] or 0) > 99 then return Uzenet('Tele van a tank.') end
    CreateThread(function()
        SetVehicleEngineOn(v, false, false, true)
        if Csik('Tankolás', 4000) then TriggerServerEvent('rr:tankol', helyId, r, tank[r] or 50) end
    end)
end

RegisterNetEvent('rr:kannabol', function()
    Zar()
    local v = kozeliAuto(5.0)
    local r = v ~= 0 and rendszam(v)
    if not r then return Uzenet('Nincs autó a közelben.', 'hiba') end
    CreateThread(function()
        if Csik('Betöltöd a kannát', 5000) then TriggerServerEvent('rr:kannaKesz', r, tank[r] or 50) end
    end)
end)

local javul = 0
RegisterNetEvent('rr:javit', function()
    Zar()
    javul = kozeliAuto(5.0)
    if javul == 0 then return Uzenet('Nincs autó a közelben.', 'hiba') end
    CreateThread(function()
        if Csik('Javítod az autót', 8000) then TriggerServerEvent('rr:javitva', rendszam(javul)) end
    end)
end)
RegisterNetEvent('rr:javitas', function()
    if javul == 0 or not DoesEntityExist(javul) then return end
    -- Csak az javíthatja, akinek a játéka mozgatja: elkéri, és vár rá
    CreateThread(function()
        for _ = 1, 20 do
            if NetworkHasControlOfEntity(javul) then break end
            NetworkRequestControlOfEntity(javul)
            Wait(150)
        end
        if GetVehicleEngineHealth(javul) < Config.jarmu.javitokeszlet then SetVehicleEngineHealth(javul, Config.jarmu.javitokeszlet) end
        for i = 0, 5 do pcall(SetVehicleTyreFixed, javul, i) end
        Uzenet('Elindul, a műhelyig elviszed.')
    end)
end)

-- Sebességmérő, fogyasztás, ütközés -----------------------------------------------------------------------------
CreateThread(function()
    local elozo, volt, jelentett, utKm, seb0 = GetGameTimer(), false, 0, 0, 0
    while true do
        local v, benne = 0, nil
        if En then v, benne = vezet() end
        local most = GetGameTimer()
        local dt = (most - elozo) / 1000
        elozo = most
        if not benne then
            if volt then
                volt, ov, seb0 = false, false, 0
                Lap({ action = 'vehicle', inVehicle = false })
            end
            Wait(300)
        else
            volt = true
            local seb = GetEntitySpeed(benne)
            -- Hirtelen megállás öv nélkül
            if seb0 - seb > 11.0 and dt < 0.4 then
                local ero = kozt((seb0 - seb - 11.0) / 25.0, 0.1, 1.0)
                Lap({ utes = ero * (ov and 0.35 or 0.9) })
                if not ov then
                    local ped = PlayerPedId()
                    local max = GetEntityMaxHealth(ped, false)
                    SetEntityHealth(ped, math.max(0, math.floor(GetEntityHealth(ped) - max * 0.6 * ero)), 0, false, false)
                end
            end
            seb0 = seb
            local r = rendszam(benne)
            local kulcs = r or benne
            if not tank[kulcs] then tank[kulcs] = math.random(35, 85) end
            if v ~= 0 and dt < 2 then
                local jar = GetIsVehicleEngineRunning(v)
                if jar then
                    tank[kulcs] = math.max(0, tank[kulcs] - seb * dt / 1000 * Config.benzin.fogyasztas - dt / 600 * Config.benzin.alapjarat)
                    if tank[kulcs] <= 0 then
                        SetVehicleEngineOn(v, false, true, true)
                        Uzenet('Kifogyott a benzin.', 'hiba')
                    end
                end
                if r and most - jelentett > 15000 then
                    jelentett = most
                    TriggerServerEvent('rr:tank', r, tank[kulcs])
                end
                local kor, sor = GetVehicleCurrentRpm and GetVehicleCurrentRpm(v), GetVehicleCurrentGear and GetVehicleCurrentGear(v)
                Lap({ action = 'vehicle', inVehicle = true, kind = 'car', speed = math.floor(seb * 3.6 + 0.5),
                    rpm = kor and math.floor(kor * 100) or false, gear = sor or false, fuel = math.floor(tank[kulcs] + 0.5),
                    engine = jar and true or false, body = math.floor(kozt(GetVehicleBodyHealth(v) or 1, 0, 1) * 100), van = true, belt = ov })
            end
            Wait(60)
        end
    end
end)
