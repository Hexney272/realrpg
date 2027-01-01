-- Fegyver a kézben, és a játék saját fegyverkerekének kikapcsolása.
local URES = GetHashKey('WEAPON_UNARMED') & 0xFFFFFFFF
local KEZEK = { [URES] = true, [0] = true, [0x5595784F] = true }  -- amit a játék üres kézre mond
local elo = nil        -- { n, hash, tipus, utolso } ami most kézben van
local sor, fuggo = 0, {}

local function szam(h) return math.tointeger(tonumber(h)) & 0xFFFFFFFF end

-- A kerék, a fegyverváltás és a karakterváltó: ezek helyett van az inventory és a gyorssáv
local TILTOTT = { 'INPUT_OPEN_WHEEL_MENU', 'INPUT_SELECT_NEXT_WHEEL', 'INPUT_SELECT_ITEM_WHEEL', 'INPUT_CHARACTER_WHEEL',
    'INPUT_SELECT_NEXT_WEAPON', 'INPUT_SELECT_PREV_WEAPON', 'INPUT_NEXT_WEAPON', 'INPUT_PREV_WEAPON', 'INPUT_TOGGLE_HOLSTER', 'INPUT_QUICK_USE_ITEM',
    'INPUT_SELECT_WEAPON_UNARMED', 'INPUT_SELECT_WEAPON_MELEE', 'INPUT_SELECT_WEAPON_HANDGUN', 'INPUT_SELECT_WEAPON_SHOTGUN', 'INPUT_SELECT_WEAPON_SMG',
    'INPUT_SELECT_WEAPON_AUTO_RIFLE', 'INPUT_SELECT_WEAPON_SNIPER', 'INPUT_SELECT_WEAPON_HEAVY', 'INPUT_SELECT_WEAPON_SPECIAL' }
CreateThread(function()
    while true do
        Wait(0)
        for _, g in ipairs(TILTOTT) do DisableControlAction(0, g, true) end
    end
end)

-- Mit visel most a játék szerint: { nevek }. Az első belépéskor ebből lesznek tárgyak.
function FegyverLista()
    local ped, l = PlayerPedId(), {}
    for n, d in pairs(Targyak) do
        if d.fegyver and HasPedGotWeapon(ped, szam(d.fegyver), 0, true) then l[#l + 1] = n end
    end
    table.sort(l)
    return l
end

function FegyverUres()
    elo = nil
    RemoveAllPedWeapons(PlayerPedId(), true)
    InventoryKezben(nil)
end

local function kezben()
    local _, h = GetCurrentPedWeapon(PlayerPedId(), true)
    return h and h & 0xFFFFFFFF or 0
end

local function loszer(ped)
    if not elo or not elo.tipus then return nil end
    return GetPedAmmoByType(ped, elo.tipus)
end

local function varj(h, ms)
    local vege = GetGameTimer() + ms
    while GetGameTimer() < vege do
        if kezben() == h then return true end
        Wait(50)
    end
    return false
end

local munka = 0
RegisterNetEvent('rr:fegyver', function(d)
    munka = munka + 1
    local en, ped = munka, PlayerPedId()
    local regi = elo
    elo, fuggo = nil, {}
    if regi then
        SetCurrentPedWeapon(ped, URES, true, 0, false, false)
        Wait(250)
        RemoveWeaponFromPed(ped, regi.hash)
    end
    InventoryKezben(d and d.n or nil)
    if not d or en ~= munka then return end
    local h = szam(d.hash)
    if not HasPedGotWeapon(ped, h, 0, true) then
        local ok, miert = GiveWeaponToPed(ped, h, d.db)
        if not ok then
            print(('RealRPG: a játék nem adta oda ezt a fegyvert: %s (%s)'):format(d.n, miert or '?'))
            return Uzenet('Ezt a fegyvert a játék most nem adja a kezedbe.', 'hiba')
        end
        Wait(200)
    end
    if en ~= munka then return end
    local uj = { n = d.n, hash = h }
    SetCurrentPedWeapon(ped, h, true, 0, false, false)
    if not varj(h, 700) then
        DrawPedWeapon(ped, h)
        varj(h, 1000)
    end
    if en ~= munka then return end
    elo = uj
    if not d.loszer then return end
    local tipus = GetPedAmmoTypeFromWeapon(ped, h)
    if not tipus or tipus == 0 then return end
    SetPedAmmoByType(ped, tipus, d.db, 0)
    Wait(150)
    local van = GetPedAmmoByType(ped, tipus)
    -- Ha a játék nem azt mondja, amit beállítottunk, a számlálásra nem lehet építeni: akkor nem fogyasztunk
    if van == d.db then uj.tipus, uj.utolso = tipus, van else print(('RealRPG: a lőszer nem mérhető (%s, %s helyett %s)'):format(d.n, d.db, tostring(van))) end
end)

-- Új lőszer került a táskába, vagy a szerver levonta az ellőttet. kesz: eddig a jelentésig számolt.
RegisterNetEvent('rr:toltenyek', function(db, kesz)
    if not elo or not elo.tipus then return end
    local uton = 0
    for s, n in pairs(fuggo) do if s <= kesz then fuggo[s] = nil else uton = uton + n end end
    local cel, ped = math.max(0, db - uton), PlayerPedId()
    if cel ~= loszer(ped) then SetPedAmmoByType(ped, elo.tipus, cel, 0) end
    elo.utolso = cel
end)

CreateThread(function()
    local idegen = 0
    while true do
        Wait(400)
        if En and not Halott then
            local ped, most = PlayerPedId(), kezben()
            if elo and elo.tipus then
                local van = loszer(ped)
                if van < elo.utolso then
                    sor = sor + 1
                    fuggo[sor] = elo.utolso - van
                    TriggerServerEvent('rr:loves', elo.utolso - van, sor)
                end
                elo.utolso = van
            end
            -- A mentésből maradt fegyver, ami nincs az inventoryban: ne lehessen elővenni
            if not KEZEK[most] and (not elo or most ~= elo.hash) and munka >= 0 then
                idegen = idegen + 1
                if idegen > 3 then
                    idegen = 0
                    if elo then SetCurrentPedWeapon(ped, elo.hash, true, 0, false, false)
                    else
                        SetCurrentPedWeapon(ped, URES, true, 0, false, false)
                        RemoveWeaponFromPed(ped, most)
                    end
                end
            else
                idegen = 0
            end
        end
    end
end)
