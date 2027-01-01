-- Munka: célpont a térképen, iránymutató, átadás
local m, jel, nyilt = nil, nil, 0

RegisterNetEvent('rr:munka', function(d)
    if jel then JelTorol(jel) jel = nil UtvonalTorol() end
    m = d or nil
    Lap({ r = 'munka', munka = m })
    if m then
        jel = TerkepJel(m.x, m.y, nil, CEL_JEL, m.cim)
        Utvonal(m.x, m.y)
        if Nyitva == 'munka' then Zar() end
        Uzenet(('Következő cím: %s'):format(m.cim))
    end
end)

local function tavolsag()
    local en = GetEntityCoords(PlayerPedId())
    return tav2(en.x, en.y, m.x, m.y), en
end

function MunkaTipp()
    if not m or tavolsag() > 18.0 then return nil end
    if IsPedInAnyVehicle(PlayerPedId(), false) then return nil end
    return m.tett
end

function MunkaE()
    CreateThread(function()
        if Csik(m.tett, m.ido) then TriggerServerEvent('rr:munkaKesz') end
    end)
end

-- Távolság és irány a képernyő tetején: a nyíl a kamera irányához képest mutat
CreateThread(function()
    while true do
        if not m or not En then
            Wait(500)
        else
            local d, en = tavolsag()
            local cel = math.atan(m.x - en.x, m.y - en.y)            -- észak 0, kelet pozitív
            local kam = -GetFinalRenderedCamRot(2).z                  -- a játék iránya balra nő
            Lap({ r = 'irany', tav = math.floor(d), fok = math.floor(math.deg(cel - kam) + 0.5) })
            Wait(120)
        end
    end
end)
