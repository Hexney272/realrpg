-- Halál: ott ébred, ahol elesett, eszméletlenül. Vagy megjön a segítség, vagy a klinikán tér magához.
local function eleszt()
    ResurrectPed(PlayerPedId())
    local vege = GetGameTimer() + 1500
    while IsEntityDead(PlayerPedId()) do
        if GetGameTimer() > vege then return false end
        Wait(50)
    end
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped, false), 0, false, false)
    ClearPedTasksImmediately(ped, false, false)
    return true
end

local varj, felad, kezd = Config.halal.mp, Config.halal.mp, 0
local ker = false
-- A szerver mondja meg, meddig vár: ha van mentős szolgálatban, tovább
RegisterNetEvent('rr:halalIdo', function(mp, feladas)
    varj, felad = mp, feladas
    if not Halott then return end
    Lap({ r = 'halal', mp = math.max(1, mp - (GetGameTimer() - kezd) // 1000), ar = Config.halal.ar, mento = mp > Config.halal.mp, felad = feladas, gomb = Config.billentyu.hasznal })
end)
function FeladE() if GetGameTimer() - kezd > (felad + 1) * 1000 then ker = true end end

local function szabad()
    Halott = false
    SetEntityInvincible(PlayerPedId(), false)
    FreezeEntityPosition(PlayerPedId(), Fagyasztva)
    SetNuiFocus(false, false)
    Lap({ r = 'halal' })
end

CreateThread(function()
    while true do
        Wait(150)
        if En and not Halott and PlayerPedId() ~= 0 and IsEntityDead(PlayerPedId()) then
            if Nyitva then Zar() end
            Halott = true
            TriggerServerEvent('rr:meghalt')
            Lap({ r = 'halal', mp = Config.halal.mp, ar = Config.halal.ar })
            kezd, varj, felad, ker = GetGameTimer(), Config.halal.mp, Config.halal.mp, false
            Wait(2000)
            -- Még a játék saját kórháza előtt (az kb. 6 másodperc)
            for _ = 1, 25 do
                local ped = PlayerPedId()
                if not Halott or IsPedInAnyVehicle(ped, false) or GetEntitySpeed(ped) < 3.0 then break end
                Wait(100)
            end
            if Halott and eleszt() then
                local ped = PlayerPedId()
                SetEntityInvincible(ped, true)
                FreezeEntityPosition(ped, true)
                Mozog('fekszik')
            end
            while Halott do
                Wait(200)
                if ker or GetGameTimer() - kezd > (varj + 1) * 1000 then
                    TriggerServerEvent('rr:klinika')
                    Wait(1500)
                end
            end
        end
    end
end)

RegisterNetEvent('rr:feleled', function(hova, elet)
    if IsEntityDead(PlayerPedId()) then eleszt() end
    if hova then Vidd(hova) end
    szabad()
    MozogVege()
    if elet then
        local ped = PlayerPedId()
        SetEntityHealth(ped, math.max(1, GetEntityMaxHealth(ped, false) * elet // 100), 0, false, false)
    end
end)
