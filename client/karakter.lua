-- Karakter: a készítő képernyő, a kamera, és a kinézet felvétele a játékosra.
-- A test és az arc egy valódi leonidai járókelőé (shared/emberek.lua); a ruhák és színek darabonként kerülnek rá.
-- A részek listája az XEL karakterkészítőjéből való (LGPL-3.0-or-later): shared/kinezet*.lua
local SZEM = { m = 0.655, f = 0.535 }       -- a test közepétől a szemig, méterben
local NEZET = {                              -- milyen messze, milyen magasan a szemhez képest, mit néz, látószög
    face = { tav = 1.55, fel = 0.02, cel = -0.03, fov = 26.0 },
    body = { tav = 2.6, fel = -0.3, cel = -0.72, fov = 50.0 },
}
local rajta = nil       -- { sex, look, levett, alap }: ahogy a szerver szerint kinéz
local ember = nil       -- melyik arcban van most a játékos ('modell#sorszám')
local sajat = {}        -- amit az az ember eleve visel: { hash, variant, category }
local mienk = {}        -- [azonosító] = igaz: amit mi adtunk rá
local alapok = {}       -- 'modell#sorszám' -> pillanatkép, hogy ugyanaz az arc jöjjön vissza
local szerk = nil       -- a nyitott készítő: { sex, look, elso, nezet, kozel, szog, cam }
local dolgozik = false
local kovetkezo = nil

local function szam(h) return math.tointeger(tonumber(h, 16)) end
local function kulcs(face) return ('0x%016X'):format(GetModelKey(Pieces.ember(face))) end

-- Hol van a testen (0: a játék nem tudja). Két darab ugyanott nem fér meg, az új leváltja a régit.
local function hely(h) return (N_0xdd880d8f2b9452e2(h) or 0) & 0xFFFFFFFF end

-- Egy ruhafajta helye: az első darabjából, amit a játék ismer
local helyek = { m = {}, f = {} }
local function fajtaHely(sex, resz)
    if not helyek[sex][resz] then
        local n = 0
        for _, o in ipairs(Looks[sex].parts[resz] or {}) do
            local h = Pieces.hash(o)
            if #h == 8 then
                n = n + 1
                local x = hely(szam(h))
                if x ~= 0 then helyek[sex][resz] = x break end
                if n > 12 then break end
            end
        end
    end
    return helyek[sex][resz]
end

local function mostRajta()
    for _ = 1, 8 do
        local sorok = GetPlayerOutfitNow()
        if sorok then return sorok end
        Wait(120)
    end
end

-- busy: épp egy másik darab töltődik
local function ujra(fn, ms)
    local vege, ok, miert = GetGameTimer() + ms, nil, nil
    repeat
        ok, miert = fn()
        if ok or miert ~= 'busy' then break end
        Wait(100)
    until GetGameTimer() > vege
    return ok, miert
end

local function naplo(sor)
    print('RealRPG: ' .. sor)
    TriggerServerEvent('rr:naplo', sor)
end

-- Más ember lesz belőle. Igaz, ha sikerült.
local function atvaltoz(face)
    local k = kulcs(face)
    if not IsModelAPed(math.tointeger(tonumber(k))) then return false, 'nincs ilyen ember ebben a játékverzióban' end
    ember, mienk, sajat = nil, {}, {}
    -- Ugyanannak a típusnak egy másik arcához is új test kell: a játék csak akkor sorsol
    if not Modell(k, true) then return false, 'nem tölthető be' end
    if szerk then FreezeEntityPosition(PlayerPedId(), true) end
    Wait(500)
    if alapok[face] then
        for _ = 1, 3 do
            local ok = ujra(function() return SetPlayerOutfitRefs(alapok[face]) end, 3000)
            local vege = GetGameTimer() + 16000
            while ok and GetPlayerOutfitRefsState() == 1 and GetGameTimer() < vege do Wait(100) end
            if ok and GetPlayerOutfitRefsState() == 2 then break end
            Wait(300)
        end
        Wait(500)
    else
        local kep
        for _ = 1, 8 do
            kep = GetPlayerOutfitRefs()
            if kep then break end
            Wait(200)
        end
        alapok[face] = kep
        if not kep then naplo('ennek az arcnak nincs pillanatképe, belépéskor változhat: ' .. face) end
    end
    sajat = mostRajta() or {}
    ember = face
    return true
end

local RUHA = Pieces.oltozek

-- Ami végül rajta kell legyen: { [azonosító] = { stílus, név } }, és a sorrend
local function terv(k)
    local sex, look, levett = k.sex, k.look, k.levett or {}
    local cel, sor, foglalt = {}, {}, {}
    local function be(h, stilus, resz)
        if not cel[h] then sor[#sor + 1] = h end
        cel[h] = { stilus, resz }
    end
    local cseres = Pieces.csere[sex]
    local van = {}
    for _, d in ipairs(Pieces.list(sex, look)) do van[d[3]] = d end
    for resz, d in pairs(cseres) do if levett[resz] and not van.dress then van[resz] = { d } end end
    for resz, d in pairs(van) do
        if not levett[resz] or cseres[resz] == d[1] then
            local h = szam(d[1])
            be(h, d[2] and szam(d[2]) or 0, resz)
            local x = hely(h)
            if x ~= 0 then foglalt[x] = true end
        end
    end
    -- Az ember saját ruhái: ami nincs lecserélve vagy levéve
    local le = {}
    for _, resz in ipairs(RUHA) do
        local x = fajtaHely(sex, resz)
        if x and (levett[resz] or ((resz == 'jacket' or resz == 'dress') and (look.top or look.dress))) and not look[resz] then le[x] = true end
        if x and levett[resz] then le[x] = true end
    end
    if look.dress and not levett.dress then
        for _, resz in ipairs({ 'top', 'legs' }) do local x = fajtaHely(sex, resz) if x then le[x] = true end end
    end
    for _, s in ipairs(sajat) do
        local x = (s.category or 0) & 0xFFFFFFFF
        if x == 0 or not (foglalt[x] or le[x]) then be(s.hash & 0xFFFFFFFF, s.variant, nil) end
    end
    return cel, sor
end

local function feladat(k, elavult)
    if ember ~= k.look.face then
        if k.alap then alapok[k.look.face] = k.alap end
        local ok, miert = atvaltoz(k.look.face)
        if not ok then
            naplo(('%s: %s'):format(k.look.face, miert))
            if szerk then Lap({ r = 'kk', action = 'note', text = 'Ez az ember most nem tölthető be. Válassz másikat.' }) end
            return
        end
    end
    if elavult() then return end
    local cel, sor = terv(k)
    local hibas = {}
    local function hianyzik()
        local sorok = mostRajta()
        if not sorok then return nil end
        local van, l = {}, {}
        for _, s in ipairs(sorok) do van[s.hash & 0xFFFFFFFF] = s end
        for _, h in ipairs(sor) do if not van[h] then l[#l + 1] = h end end
        return l, van
    end
    local hi, van = hianyzik()
    if not hi then return naplo('a játék most nem engedi olvasni a ruhákat') end
    for kor = 1, 2 do
        if #hi == 0 then break end
        for _, h in ipairs(hi) do
            if elavult() then return end
            local ok, miert = ujra(function() return SetPlayerOutfitPiece(h, cel[h][1], false) end, 9000)
            if ok then mienk[h] = true else hibas[h] = miert end
        end
        local vege = GetGameTimer() + 5000
        repeat
            Wait(150)
            hi, van = hianyzik()
            hi = hi or {}
            local varhato = 0
            for _, h in ipairs(hi) do if not hibas[h] then varhato = varhato + 1 end end
        until varhato == 0 or elavult() or GetGameTimer() > vege
        if elavult() then return end
        if kor == 1 then for _, h in ipairs(hi) do hibas[h] = nil end end
    end
    -- Ami fölösleges: csak a ruhák és amit mi adtunk rá. A fejhez, a hajhoz és a rejtett rétegekhez nem nyúlunk.
    local ruhaHely = {}
    for _, resz in ipairs(RUHA) do local x = fajtaHely(k.sex, resz) if x then ruhaHely[x] = true end end
    for h, s in pairs(van or {}) do
        if not cel[h] and (mienk[h] or ruhaHely[(s.category or 0) & 0xFFFFFFFF]) then
            ujra(function() return SetPlayerOutfitPiece(h, s.variant, true) end, 1500)
            mienk[h] = nil
        end
    end
    if #hi > 0 then
        local t = {}
        for i, h in ipairs(hi) do t[i] = ('%08x %s (%s)'):format(h, cel[h][2] or 'saját', hibas[h] or 'nem jelent meg') end
        naplo(('%s, %d darab nem került fel: %s'):format(k.look.face, #hi, table.concat(t, ', ')))
    end
end

-- Mindig a legutolsó kért kinézet felé halad; egyszerre egy öltöztetés fut
local function oltozz(k)
    kovetkezo = k
    if dolgozik then return end
    dolgozik = true
    CreateThread(function()
        while kovetkezo do
            local most = kovetkezo
            kovetkezo = nil
            if szerk then Lap({ r = 'kk', action = 'look', waiting = 'face' }) end
            feladat(most, function() return kovetkezo ~= nil end)
        end
        dolgozik = false
        if szerk then Lap({ r = 'kk', action = 'look' }) end
        InventoryOltozek()
    end)
end

function KarakterKinezet(k)
    rajta = k
    if k then oltozz(k) end
end
RegisterNetEvent('rr:kinezet', function(k) if not szerk then KarakterKinezet(k) end end)

-- Az inventory öltözéke: a választott ruhák, és ami az emberen eleve volt
function KarakterOltozek()
    local l = {}
    if not rajta then return l end
    local eleve = {}
    for _, s in ipairs(sajat) do eleve[(s.category or 0) & 0xFFFFFFFF] = true end
    for _, resz in ipairs(RUHA) do
        local x = fajtaHely(rajta.sex, resz)
        local alatta = (resz == 'jacket' or resz == 'dress') and (rajta.look.top or rajta.look.dress) or (resz == 'top' or resz == 'legs') and rajta.look.dress
        if rajta.look[resz] and not ((resz == 'top' or resz == 'legs') and rajta.look.dress) or (x and eleve[x] and not alatta) then
            l[#l + 1] = { id = resz, nev = KinezetSzoveg[resz], rajta = not rajta.levett[resz] }
        end
    end
    return l
end

-- Ha a játék visszatette a saját testébe (kórház, letartóztatás), újra a karakteré
CreateThread(function()
    while true do
        Wait(4000)
        if En and rajta and ember and not szerk and not Halott and not dolgozik and not IsPedInAnyVehicle(PlayerPedId(), false)
            and GetEntityModel(PlayerPedId()) ~= GetModelKey(Pieces.ember(ember)) then
            ember = nil
            KarakterKinezet(rajta)
        end
    end
end)

-- A készítő ---------------------------------------------------------------------------------------------------
local function kamera()
    if not szerk or not szerk.cam then return end
    local n, c = NEZET[szerk.nezet], GetEntityCoords(PlayerPedId())
    local szem = c.z + SZEM[szerk.sex]
    local a = GetEntityHeading(PlayerPedId()) - math.rad(szerk.szog)
    local fx, fy = -math.sin(a), math.cos(a)
    local fov = kozt(n.fov * szerk.kozel, 14.0, 60.0)
    -- A lap szabad része kicsit jobbra van a képernyő közepétől
    local oldal = 0.076 * 2 * n.tav * math.tan(math.rad(fov / 2)) * 16 / 9
    local sx, sy = fy * oldal, -fx * oldal
    SetCamCoord(szerk.cam, vector3(c.x + fx * n.tav + sx, c.y + fy * n.tav + sy, szem + n.fel), false)
    PointCamAtCoord(szerk.cam, vector3(c.x + sx, c.y + sy, szem + n.cel))
    SetCamFov(szerk.cam, fov + 0.0)
end

local function mutat()
    local e = szerk
    if not e then return end
    local look = e.elotte and e.elso or e.look
    local levett = {}
    if e.konnyu then for _, resz in ipairs(RUHA) do levett[resz] = true end end
    oltozz({ sex = e.sex, look = look, levett = levett })
end

local function becsuk()
    local e = szerk
    if not e then return end
    szerk = nil
    Nyitva = nil
    SetNuiFocus(false, false)
    Lap({ r = 'kk', action = 'close' })
    if e.cam then
        RenderScriptCams(false, false, 0, true, false, 0)
        DestroyCam(e.cam, false)
    end
    FreezeEntityPosition(PlayerPedId(), false)
end
RegisterNetEvent('rr:karakterZar', becsuk)
RegisterNetEvent('rr:karakterSzol', function(szoveg) Lap({ r = 'kk', action = 'note', text = szoveg }) end)

RegisterNetEvent('rr:karakter', function(d)
    if szerk or Halott then return end
    if Nyitva then Zar() end
    if IsPedInAnyVehicle(PlayerPedId(), false) then
        Uzenet('Előbb szállj ki.', 'hiba')
        return TriggerServerEvent('rr:karakterMegse')
    end
    Nyitva = 'karakter'
    -- Előbb érjen földet, különben zuhanás közben merevedne meg
    local z, all, vege = nil, 0, GetGameTimer() + 4000
    while all < 4 and GetGameTimer() < vege do
        Wait(100)
        local uj = GetEntityCoords(PlayerPedId()).z
        all = z and math.abs(uj - z) < 0.01 and all + 1 or 0
        z = uj
    end
    Wait(400)
    FreezeEntityPosition(PlayerPedId(), true)
    if d.alap then alapok[d.look.face] = d.alap end
    szerk = { sex = d.sex, look = d.look, elso = d.look, nezet = 'face', kozel = 1.0, szog = 0.0 }
    local cam = CreateCamera(GetHashKey('DEFAULT_SCRIPTED_CAMERA'), false)
    if cam and cam ~= 0 then
        szerk.cam = cam
        kamera()
        SetCamActive(cam, true)
        RenderScriptCams(true, false, 0, true, false, 0)
    end
    local lapok, nevek = Pieces.lapok(d.sex, d.csak)
    for _, adag in ipairs(Pieces.stock(d.sex, nevek)) do Lap({ r = 'kk', action = 'stock', parts = adag }) end
    Lap({ r = 'kk', action = 'open', catalogue = lapok, look = d.look, name = d.nev, ready = d.uj and KinezetSzoveg.ready or 'Mentés',
        leave = not d.uj and KinezetSzoveg.leave or nil, pay = d.csak and KinezetSzoveg.pay or nil, strings = KinezetSzoveg.page, bolt = d.csak ~= nil })
    SetNuiFocus(true, true)
    mutat()
end)

local function hall(nev, fn)
    RegisterNUICallback('kk_' .. nev, function(a, cb)
        cb({})
        if szerk and type(a) == 'table' then fn(szerk, a) end
    end)
end
hall('change', function(e, a)
    local resz = a.part
    e.look = Pieces.checked(e.sex, a.look, nil, resz)
    -- Egy ruha levette a másikat, mert együtt nem hordhatók: a lapnak tudnia kell
    if type(a.look) == 'table' and (e.look.dress ~= a.look.dress or e.look.jacket ~= a.look.jacket) then Lap({ r = 'kk', action = 'look', look = e.look }) end
    local oldal = type(resz) == 'string' and e.look[resz] and Pieces.sideOf(e.sex, resz, e.look[resz])
    if oldal and oldal ~= e.szog then e.szog = oldal kamera() end
    mutat()
end)
hall('before', function(e, a) e.elotte = a.on == true mutat() end)
hall('turn', function(e, a) e.szog = (e.szog + (tonumber(a.by) or 0)) % 360 kamera() end)
hall('zoom', function(e, a) e.kozel = kozt(e.kozel * (tonumber(a.by) == 1 and 1.12 or 0.89), 0.5, 1.4) kamera() end)
hall('focus', function(e, a)
    e.nezet, e.kozel, e.szog = NEZET[a.on] and a.on or 'face', 1.0, tonumber(a.side) or 0
    e.konnyu = a.light == true
    kamera()
    mutat()
end)
hall('leave', function() TriggerServerEvent('rr:karakterMegse') end)
hall('done', function(e, a)
    if e.kesz then return end
    e.kesz = true
    CreateThread(function()
        -- Előbb legyen kész: az arc pillanatképe is kell a mentéshez
        local vege = GetGameTimer() + 20000
        while dolgozik and GetGameTimer() < vege do Wait(100) end
        local look = Pieces.checked(e.sex, a.look)
        TriggerServerEvent('rr:karakterKesz', look, alapok[look.face])
        Wait(1500)
        e.kesz = nil
    end)
end)
