-- Az utcán hagyott autók: a szerver mondja, mi áll a közelben, ez a gép csak kirakja, ugyanolyannak, ahogy otthagyták
local adat = {}
RegisterNetEvent('rr:parkoloAdat', function(r, d) adat[r] = d end)
local sajat = {}   -- jármű -> rendszám: amit ez a gép rakott ki

local function kozos(v) return NetworkGetEntityIsNetworked and NetworkGetEntityIsNetworked(v) or false end

-- Amit már vezet valaki, vagy a miénk benne ülünk: az a közös jármű lett, nem szabad törölni
function ParkoloMarad(v)
    sajat[v] = nil
    return kozos(v) or GetVehiclePedIsIn(PlayerPedId(), false) == v
end

function ParkoloKirak(d)
    for _, v in ipairs(GetGamePool('CVehicle')) do if Rendszam(v) == d.r then return nil end end
    adat[d.r] = nil
    TriggerServerEvent('rr:parkoloAdat', d.r)
    local vege = GetGameTimer() + 4000
    while not adat[d.r] do
        if GetGameTimer() > vege then return nil end
        Wait(50)
    end
    local a = adat[d.r]
    adat[d.r] = nil
    local v = CreateVehicle(a.modell, d.x, d.y, d.z + 0.25, d.h, d.r)
    if v == 0 then return nil end
    sajat[v] = d.r
    AutoTank(d.r, a.tank)
    SetVehicleOnGroundProperly(v)
    SetVehicleDoorsLocked(v, AutoZart(d.r) and 2 or 1)
    if a.all then AllapotVissza(v, a.all) end
    return v
end

CreateThread(function()
    while true do
        Wait(300)
        local ped = PlayerPedId()
        local v = GetVehiclePedIsIn(ped, false)
        if v ~= 0 and sajat[v] and GetPedInVehicleSeat(v, -1) == ped then
            TriggerServerEvent('rr:parkoloBeult', sajat[v])
            sajat[v] = nil
        end
    end
end)

RegisterCommand('kulcsok', function() if En and not Nyitva and not Halott and not Bilincsben then TriggerServerEvent('rr:kulcsok') end end, false)

local jel = nil
RegisterNetEvent('rr:autoHol', function(x, y, nev)
    if Nyitva then Zar() end
    if jel then JelTorol(jel) end
    jel = TerkepJel(x, y, nil, CEL_JEL, nev)
    Utvonal(x, y)
    Uzenet(('%s: bejelöltem a térképen.'):format(nev))
    local en = jel
    SetTimeout(300000, function() if jel == en then JelTorol(jel) jel = nil end end)
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and jel then JelTorol(jel) end end)
