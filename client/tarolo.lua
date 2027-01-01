-- Csomagtartó a kocsi végénél [E]-vel, kesztyűtartó az elöl ülőknek az inventoryval együtt
local nyitva = nil     -- { cim, t }
local kocsi = 0

function TaroloNyitva() return nyitva end

RegisterNetEvent('rr:tarolo', function(d)
    if not d then
        if not nyitva then return end
        nyitva = nil
        TaroloZar()
        MozogVege()
        if Nyitva == 'taska' then InventoryFold() end
        return
    end
    nyitva = d
    if Nyitva == 'taska' then return InventoryFold() end
    TaskaNyit()
    if Nyitva ~= 'taska' then return TaroloZar() end
    if kocsi ~= 0 and DoesEntityExist(kocsi) then pcall(SetVehicleDoorOpen, kocsi, 5, false, false) end
    if not IsPedInAnyVehicle(PlayerPedId(), false) then CreateThread(function() Mozog('asztalnal') end) end
end)

function TaroloZar()
    if kocsi ~= 0 and DoesEntityExist(kocsi) then pcall(SetVehicleDoorShut, kocsi, 5, false) end
    kocsi = 0
    if not nyitva then return end
    nyitva = nil
    TriggerServerEvent('rr:taroloVege')
    MozogVege()
end

-- Az inventory nyitásakor autóban elöl ülve a kesztyűtartó is kinyílik
function KesztyuNyit()
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 then return end
    if GetPedInVehicleSeat(v, -1) == ped or GetPedInVehicleSeat(v, 0) == ped then TriggerServerEvent('rr:taroloNyit', 'kesztyu') end
end

local hossz = {}
local function vege(v)
    local m = GetEntityModel(v)
    if not hossz[m] then
        local ok, a = pcall(GetModelDimensions, m)
        hossz[m] = ok and a and a.y and a.y < -1 and a.y > -9 and -a.y or 2.4
    end
    local c, h = GetEntityCoords(v), GetEntityHeading(v)
    return vector3(c.x + math.sin(h) * hossz[m], c.y - math.cos(h) * hossz[m], c.z)
end

Helyzet(function(ped)
    if IsPedInAnyVehicle(ped, false) or MunkaTipp() or KamionTipp() then return end
    local en, leg, d0 = GetEntityCoords(ped), nil, 1.5
    for _, v in ipairs(GetGamePool('CVehicle')) do
        if #(GetEntityCoords(v) - en) < 10.0 then
            local t = vege(v)
            local d = tav2(t.x, t.y, en.x, en.y)
            if d < d0 and math.abs(t.z - en.z) < 2.5 and GetEntitySpeed(v) < 0.5 then leg, d0 = v, d end
        end
    end
    local r = leg and Rendszam(leg)
    if not r then return end
    local rendor = Szolg and Szolg.szolgalat and Szolg.frakcio == 'rendor'
    if AutoZart(r) and not rendor then return end
    return 'Csomagtartó', function()
        kocsi = leg
        TriggerServerEvent('rr:taroloNyit', 'csomag', r)
    end
end)
