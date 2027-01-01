-- A RealCity HUD adatai. Csak azt küldi el, ami változott.
local elozo = {}
local latszik = true

local function kuld(action, d)
    local kulcs = json.encode(d)
    if elozo[action] == kulcs then return end
    elozo[action] = kulcs
    d.action = action
    Lap(d)
end

function HudIndul(d)
    elozo = {}
    Lap({ r = 'targyak', targyak = Targyak })
    Lap({ r = 'kamionAdat', kocsik = Kamion.kocsik, potkocsik = Kamion.potkocsik, javitas = Kamion.javitas, hitelek = Kamion.hitelek, sofor = Kamion.sofor, eladas = Kamion.eladas, tavolsag = Kamion.tavolsag })
    Lap({ r = 'adat', autok = Autok, hely = Config.taska.hely, max = Config.taska.suly })
    Lap({ action = 'init', logo = { 'Real', 'RPG' }, logoSzin = '#f5c451', speedUnit = 'kmh', currency = { elol = '$' },
        modules = { status = true, money = true, server = true, voice = true } })
    Lap({ action = 'server', players = 1, maxPlayers = d.max, serverId = d.sorszam })
    Lap({ action = 'money', cash = Penzem.cash, bank = Penzem.bank })
end

RegisterCommand('hud', function() latszik = not latszik end, false)

CreateThread(function()
    while true do
        Wait(250)
        if En then
            local ped = PlayerPedId()
            local rejt = not latszik or Halott or IsPauseMenuActive() or not IsScreenFadedIn() or (Nyitva and Nyitva ~= 'taska')
            kuld('visibility', { visible = not rejt })
            local max, maxS = GetEntityMaxHealth(ped, false), GetPedMaxStamina(ped)
            kuld('status', {
                health = max > 0 and math.floor(GetEntityHealth(ped) / max * 100 + 0.5) or 0, hunger = Ehseg, thirst = Szomj,
                stamina = maxS > 0 and math.floor(GetPedStamina(ped) / maxS * 100 + 0.5) or 100,
            })
            kuld('voice', { talking = NetworkIsPlayerTalking(PlayerId()) and true or false })
        end
    end
end)

CreateThread(function()
    while true do
        Wait(12000)
        if En and not Halott and (Ehseg <= 0 or Szomj <= 0) then
            local ped = PlayerPedId()
            local elet, max = GetEntityHealth(ped), GetEntityMaxHealth(ped, false)
            if elet > max * 0.2 then SetEntityHealth(ped, math.max(math.floor(max * 0.2), elet - math.max(1, math.floor(max * 0.02))), 0, false, false) end
            Uzenet(Szomj <= 0 and 'Kiszáradsz. Igyál valamit!' or 'Éhezel. Egyél valamit!', 'hiba')
        end
    end
end)
