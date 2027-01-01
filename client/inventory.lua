-- Inventory: táska, a földön lévő tárgyak, gyorssáv, öltözék, csere. A szerver dönt, itt csak a kép és a kérések vannak.
local tasak, suly = {}, 0
local gyors, kezben = {}, nil
local cserel = false
local kerdes = nil      -- { mit, meddig }: igen / nem kérdés a képernyőn

local function kozeliJatekosok()
    local en, l = GetEntityCoords(PlayerPedId()), {}
    for _, i in ipairs(GetActivePlayers()) do
        if i ~= PlayerId() then
            local ped, id = GetPlayerPed(i), GetPlayerServerId(i)
            local nev = ped ~= 0 and id ~= 0 and Player(id).state.rrNev
            if nev and #(GetEntityCoords(ped) - en) < 4.0 then l[#l + 1] = { id = id, nev = nev } end
        end
    end
    return l
end

function TaskaNyit()
    if Nyitva or Halott or not En or Bilincsben or Dolgozik then return end
    Nyit('taska', { taska = tasak, suly = suly, fold = FoldiKozel(), foldCim = TaroloNyitva() and TaroloNyitva().cim, kozel = kozeliJatekosok(), wear = KarakterOltozek(), gyors = gyors, kezben = kezben })
end

-- A lap bezárult
function InventoryZarva()
    if cserel then TriggerServerEvent('rr:csereVege') end
    TaroloZar()
end

function InventoryFold() if Nyitva == 'taska' then Lap({ r = 'fold', fold = FoldiKozel(), cim = TaroloNyitva() and TaroloNyitva().cim }) end end
function InventoryOltozek() if Nyitva == 'taska' then Lap({ r = 'oltozek', wear = KarakterOltozek() }) end end

RegisterNetEvent('rr:taska', function(l, s)
    tasak, suly = l, s
    Lap({ r = 'taska', taska = l, suly = s })
end)

RegisterNetEvent('rr:gyors', function(l, jelolt)
    gyors = l
    Lap({ r = 'gyors', gyors = l, n = jelolt, kezben = kezben })
end)

function InventoryKez() return kezben end
function InventoryKezben(n)
    kezben = n
    Lap({ r = 'kezben', kezben = n })
end

RegisterNetEvent('rr:csere', function(d)
    cserel = d.open == true
    if cserel then TaskaNyit() end
    if cserel and Nyitva ~= 'taska' then return TriggerServerEvent('rr:csereVege') end
    d.r = 'csere'
    Lap(d)
end)

RegisterCommand('taska', function()
    if Nyitva == 'taska' then InventoryZarva() Zar() else TaskaNyit() if Nyitva == 'taska' then KesztyuNyit() end end
end, false)
RegisterKeyMapping('taska', 'RealRPG: inventory', 'keyboard', Config.billentyu.taska)

for n = 1, 5 do
    RegisterCommand('gyors' .. n, function()
        if not En or Halott or Nyitva or Dolgozik or Bilincsben then return end
        TriggerServerEvent('rr:gyorsHasznal', n)
    end, false)
    RegisterKeyMapping('gyors' .. n, 'RealRPG: gyorssáv ' .. n, 'keyboard', tostring(n))
end

-- Nyitott inventory közben követi, ki áll mellette
CreateThread(function()
    while true do
        Wait(1000)
        if Nyitva == 'taska' then Lap({ r = 'kozel', kozel = kozeliJatekosok(), fold = FoldiKozel(), cim = TaroloNyitva() and TaroloNyitva().cim }) end
        if kerdes and GetGameTimer() > kerdes.vege then
            kerdes = nil
            Lap({ r = 'kerdes' })
        end
    end
end)

-- Igen / nem kérdés: Y és N, vagy kattintás, ha épp nyitva van egy lap
RegisterNetEvent('rr:kerdes', function(mit, szoveg, mp)
    kerdes = { mit = mit, vege = GetGameTimer() + mp * 1000 }
    Lap({ r = 'kerdes', szoveg = szoveg, mit = mit, igen = Config.billentyu.igen, nem = Config.billentyu.nem })
end)
local function felel(igen)
    if not kerdes or Halott then return end
    TriggerServerEvent('rr:' .. kerdes.mit, igen)
    kerdes = nil
    Lap({ r = 'kerdes' })
end
RegisterCommand('rr_igen', function() felel(true) end, false)
RegisterCommand('rr_nem', function()
    if Dolgozik then CsikLeall = true return end
    felel(false)
end, false)
RegisterKeyMapping('rr_igen', 'RealRPG: igen', 'keyboard', Config.billentyu.igen)
RegisterKeyMapping('rr_nem', 'RealRPG: nem', 'keyboard', Config.billentyu.nem)
