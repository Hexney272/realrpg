-- Belépés, a felület és a szerver közti híd
En = nil            -- a belépett karakter: { nev, nem, ... }
Tasak, Suly = {}, 0
Penzem = { cash = 0, bank = 0 }
Ehseg, Szomj = 100, 100
Halott = false
Fagyasztva = false  -- admin fagyasztotta
ElozoHely = nil
Nyitva = nil        -- a nyitott lap neve, vagy nil

function Lap(adat) SendNUIMessage(adat) end
function Uzenet(szoveg, fajta) Lap({ r = 'uzen', szoveg = szoveg, fajta = fajta }) end
RegisterNetEvent('rr:uzen', Uzenet)

function Nyit(nev, adat)
    if Halott or not En then return end
    Nyitva = nev
    SetNuiFocus(true, true)
    Lap({ r = 'nyit', lap = nev, adat = adat })
end

function Zar()
    if Nyitva == 'taska' then TaroloZar() end
    if Nyitva == 'muhely' then MuhelyZar() end
    Nyitva = nil
    SetNuiFocus(false, false)
    Lap({ r = 'zar' })
end

RegisterNUICallback('zar', function(_, cb)
    if Nyitva == 'taska' then InventoryZarva() end
    if Nyitva == 'kamion' then TriggerServerEvent('rr:kamionZar') end
    if Nyitva == 'kincs' then TriggerServerEvent('rr:kincsKesz') end
    if Nyitva == 'muhely' then MuhelyZar() end
    if Nyitva ~= 'karakter' then
        Nyitva = nil
        SetNuiFocus(false, false)
    end
    cb({})
end)
RegisterNetEvent('rr:lap', function(nev, adat)
    -- Frissítés olyan laphoz, amit közben bezárt: nem nyitja vissza
    if adat.friss and Nyitva ~= nev then return end
    Nyit(nev, adat)
end)

-- Amit a felületen kattintanak, a szerver dönti el. Csak ezek a nevek mehetnek tovább.
local TOVABB = {}
for n in ([[mozgat eldob felvesz atad hasznal torol rendez gyors oltozek csereKer csereValasz csereBe csereKi csereKesz csereVege
    vesz bankMuvelet autovesz garazsKi garazsElad munkaKezd munkaVege regisztral
    kamionKi kamionKezd kamionVesz kamionElad kamionAktiv kamionJavit kamionKepesseg soforFelvesz soforElkuld soforKamion kamionBank kamionHitel kamionTorleszt
    adminTedd raktar labor
    muhelyFizet muhelyHozat kulcsok kulcsAd kulcsEl autoHol rendszam lefoglal kivalt
    horgBevag horgVeg horgDont horgMegse horgVesz horgFel horgKep horgMegbizas horgMerul horgNevez halElad kincsKesz
    bolt segelyhivas hivasElfogad hivasLezar szolgalatba szolgalatAuto birsagFizet tablet tag koroz intezkedes szefProba
    novenyTedd keszit asztalFel elad csempeszVesz mosas kerdezoskodik]]):gmatch('%S+') do TOVABB[n] = true end
RegisterNUICallback('kuld', function(d, cb)
    if TOVABB[d.mit] then TriggerServerEvent('rr:' .. d.mit, table.unpack(d.adat or {}, 1, 5)) end
    cb({})
end)

-- A játék saját útvonala a térképen és a radaron, mintha a játékos tette volna ki a jelölést.
-- A SetNewWaypoint név a VI:MP 0.4.0-beta.3 után jött, addig csak a száma él.
function Utvonal(x, y, z)
    local fn = SetNewWaypoint or N_0x43d5f41aed047ff0
    if not fn then return false end
    local ok, hiba = pcall(fn, x + 0.0, y + 0.0, (z or 0.0) + 0.0, 0)
    if not ok then print('RealRPG: az útvonal nem ment ki: ' .. tostring(hiba)) end
    return ok
end
function UtvonalTorol() pcall(SetWaypointOff) end

-- Modell és hely -------------------------------------------------------------------------------------------
local function vilagKesz()
    local ped = PlayerPedId()
    return ped ~= 0 and not GetIsLoadingScreenActive() and IsScreenFadedIn()
end

-- Igaz, ha a játékos ebben a testben van
function Modell(m, ujat)
    if not ujat and GetEntityModel(PlayerPedId()) == math.tointeger(tonumber(m)) then return true end
    local vege = GetGameTimer() + 10000
    while not SetPlayerModel(PlayerId(), m) do
        if GetGameTimer() > vege then return false end
        Wait(50)
    end
    while GetPlayerModelChangeState() == 1 and GetGameTimer() < vege do Wait(50) end
    return GetPlayerModelChangeState() == 2
end

-- A térképes pontok az épületek közepén vannak, ott a talaj a tető. Az utca a környék alacsony szintje: a legközelebbi
-- olyan pontot adja, ami azon van. A víz alatti mérést kihagyja.
function Utca(x, y)
    local l = {}
    for _, r in ipairs({ 0.0, 8.0, 14.0, 20.0, 27.0, 35.0 }) do
        for k = 0, (r == 0 and 0 or 11) do
            local a = k * math.pi / 6
            local px, py = x + r * math.sin(a), y + r * math.cos(a)
            local van, g = GetGroundZFor_3dCoord(px, py, 400.0)
            if van and g > 0.4 then l[#l + 1] = { x = px, y = py, z = g, r = r } end
        end
    end
    if #l < 8 then return nil end
    local z = {}
    for i, p in ipairs(l) do z[i] = p.z end
    table.sort(z)
    local szint = z[math.max(1, #z // 5)]
    for _, p in ipairs(l) do if math.abs(p.z - szint) < 0.8 then return p end end
end

-- A megadott helyre teszi a játékost, és megtartja, míg betölt alatta a talaj. z nélkül a legközelebbi utcaszintre.
function Vidd(h)
    local x, y, z = h.x + 0.0, h.y + 0.0, h.z
    local ped = PlayerPedId()
    local e = GetVehiclePedIsIn(ped, false)
    -- auto: a kocsival együtt, ha ő vezeti
    if e == 0 or not h.auto or GetPedInVehicleSeat(e, -1) ~= ped then
        if e ~= 0 then ClearPedTasksImmediately(ped, false, false) end
        e = ped
    end
    ElozoHely = GetEntityCoords(ped)
    local fent = (z or 60.0) + 0.0
    RequestCollisionAtCoord(x, y, fent)
    SetEntityCoords(e, x, y, fent)
    if h.h then SetEntityHeading(e, math.rad(h.h)) end
    FreezeEntityPosition(e, true)
    local vege, elozo = GetGameTimer() + (z and 1800 or 12000), nil
    while GetGameTimer() < vege do
        RequestCollisionAtCoord(x, y, fent)
        if not z then
            local p = Utca(x, y)
            -- Kétszer egymás után ugyanaz: betöltött a környék
            if p and elozo and math.abs(p.z - elozo.z) < 0.05 and p.x == elozo.x and p.y == elozo.y then
                SetEntityCoords(e, p.x, p.y, p.z + 1.0)
                Wait(500)
                break
            end
            elozo = p
        end
        Wait(250)
    end
    if e ~= ped then SetVehicleOnGroundProperly(e) end
    FreezeEntityPosition(e == ped and PlayerPedId() or e, Fagyasztva and e == ped or false)
end
RegisterNetEvent('rr:vidd', Vidd)

CreateThread(function()
    local ota
    while true do
        if vilagKesz() then
            ota = ota or GetGameTimer()
            if GetGameTimer() - ota > 4500 then break end  -- a VI:MP eddig maga is mozgathatja a játékost
        else
            ota = nil
        end
        Wait(100)
    end
    while not En and not Nyitva do
        TriggerServerEvent('rr:kesz')
        Wait(4000)
    end
end)

RegisterNetEvent('rr:regisztracio', function()
    if En or Nyitva == 'reg' then return end
    Nyitva = 'reg'
    FreezeEntityPosition(PlayerPedId(), true)
    SetNuiFocus(true, true)
    Lap({ r = 'nyit', lap = 'reg' })
end)
RegisterNetEvent('rr:regHiba', function(mezo, szoveg) Lap({ r = 'regHiba', mezo = mezo, szoveg = szoveg }) end)

RegisterNetEvent('rr:belepes', function(d)
    En = d
    Zar()
    if SetGameInterfaceOption then  -- a 0.4.0-beta.3 utáni VI:MP-ben: a játék saját pénz- és életjelzője helyett a mi HUD-unk
        for _, o in ipairs({ 'money', 'vitals', 'vehicle_info' }) do SetGameInterfaceOption(o, 'off') end
    end
    HelyekUj(d.helyek)
    local fegyverek = not d.atvett and FegyverLista() or nil   -- még a játék saját testében, váltás előtt
    FegyverUres()
    Vidd(d.hova)
    if d.kinezet then KarakterKinezet(d.kinezet) end
    local ped = PlayerPedId()
    if not d.uj and d.elet and d.elet < GetEntityHealth(ped) then SetEntityHealth(ped, math.max(math.floor(d.elet), math.floor(GetEntityMaxHealth(ped, false) * 0.2)), 0, false, false) end
    HudIndul(d)
    TriggerServerEvent('rr:bent', fegyverek)
end)

-- Pénz, táska, állapot ---------------------------------------------------------------------------------------
RegisterNetEvent('rr:penz', function(cash, bank, melyik, valt)
    Penzem.cash, Penzem.bank = cash, bank
    Lap({ action = 'money', cash = cash, bank = bank })
    if melyik and valt then Lap({ action = 'pop', acc = melyik, delta = valt }) end
    if Nyitva then Lap({ r = 'penz', cash = cash, bank = bank }) end
end)
RegisterNetEvent('rr:allapot', function(e, s) Ehseg, Szomj = e, s end)
RegisterNetEvent('rr:letszam', function(n) Lap({ action = 'server', players = n, maxPlayers = En and En.max, serverId = En and En.sorszam }) end)
RegisterNetEvent('rr:targyJel', function(n, db) Lap({ r = 'jel', n = n, db = db }) end)
RegisterNetEvent('rr:vette', function() Lap({ r = 'vette' }) end)
RegisterNetEvent('rr:igazolvany', function(m) Lap({ r = 'igazolvany', m = m }) end)

-- Egyszerű várakozás csíkkal. Igaz, ha végig egy helyben maradt.
Dolgozik = false
function Csik(szoveg, ido, lehetMegse)
    CsikLeall = false
    if Dolgozik or Halott then return false end
    Dolgozik = true
    local hol, vege = GetEntityCoords(PlayerPedId()), GetGameTimer() + ido
    Lap({ r = 'csik', szoveg = szoveg, ido = ido, megse = lehetMegse and Config.billentyu.nem or nil })
    local jo = true
    while GetGameTimer() < vege do
        Wait(50)
        if Halott or CsikLeall or #(GetEntityCoords(PlayerPedId()) - hol) > 1.5 then jo = false break end
    end
    if not jo then Lap({ r = 'csik' }) if not Halott then Uzenet('Megszakítva.', 'hiba') end end
    Dolgozik = false
    return jo
end

RegisterNetEvent('rr:gyogyit', function(szazalek)
    local ped = PlayerPedId()
    local max = GetEntityMaxHealth(ped, false)
    SetEntityHealth(ped, math.min(max, GetEntityHealth(ped) + math.floor(max * szazalek / 100)), 0, false, false)
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
    if Nyitva == 'karakter' then RenderScriptCams(false, false, 0, true, false, 0) end
    FreezeEntityPosition(PlayerPedId(), false)
end)
