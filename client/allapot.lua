-- Az autó állapota: horpadás, motor, kaszni, ajtók, gumik, ablakok, kosz, festés és tuning.
-- A sofőr játéka méri és küldi a szervernek; a garázsból kivéve ugyanaz a játék rakja vissza, és onnan a VI:MP mutatja mindenkinek.
local FESTES = { 0xFDB508CB, 0x96853611 }   -- a játék két festékhelye
local epul = {}                              -- amit épp visszaállít, azt nem méri
local nemKell = {}                           -- rendszám -> igaz: nem játékos autója, nem kell menteni
local utolso = {}                            -- rendszám -> { jel, kaszni, mikor, tuning }

local szoltunk = {}
local function probal(nev, fn, ...)
    if not fn then return nil end
    local l = table.pack(pcall(fn, ...))
    if l[1] then return table.unpack(l, 2, l.n) end
    if not szoltunk[nev] then
        szoltunk[nev] = true
        print(('RealRPG autó: %s: %s'):format(nev, tostring(l[2])))
    end
end

local function hexbe(s) return (s:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
local function hexki(s) return (s:gsub('%x%x', function(h) return string.char(tonumber(h, 16)) end)) end
local function egy(x) x = tonumber(x) or 1.0 return math.floor(kozt(x, 0.0, 1.0) * 1000 + 0.5) / 1000 end

-- Egy szám hat bitje: melyik ajtó, gumi, ablak
local function bitek(fn)
    local b = 0
    for i = 0, 5 do if fn(i) then b = b | (1 << i) end end
    return b
end

local function meres(v)
    local a = {
        motor = egy(probal('motor', GetVehicleEngineHealth, v)), kaszni = egy(probal('kaszni', GetVehicleBodyHealth, v)),
        kosz = math.floor((tonumber(probal('kosz', GetVehicleDirtLevel, v)) or 0) * 10 + 0.5) / 10,
        ajto = bitek(function(i) return probal('ajtó', IsVehicleDoorBroken, v, i) end),
        gumi = bitek(function(i) return probal('gumi', IsVehicleTyreBurst, v, i, false) end),
        ablak = 0,
    }
    -- A letekert ablakot is hiányzónak mondja a játék, ezért ép kocsinál nem számít
    if a.kaszni < 0.995 then a.ablak = bitek(function(i) return probal('ablak', IsVehicleWindowIntact, v, i) == false end) end
    return a
end

local function festek(v, hely)
    local x = probal('festés', N_0x5f92584040affa8b, v, hely)
    return x and x & 0xFFFFFFFF or 0
end

-- nil, ha a játék épp nem tudja megmondani
local function hangolas(v)
    local t = probal('tuning', GetVehicleTuning, v)
    if not t or t.pending or not t.installed or #t.installed == 0 then return nil end
    local h = { kit = t.kit, preset = t.preset, f1 = festek(v, FESTES[1]), f2 = festek(v, FESTES[2]), s = {} }
    for i, s in ipairs(t.slots or {}) do h.s[i] = { s.hash, s.item or 0 } end
    return h, t
end
local function hjel(h)
    local l = { h.kit or 0, h.preset or 0, h.f1, h.f2 }
    for _, s in ipairs(h.s) do l[#l + 1] = s[1] .. '=' .. s[2] end
    return table.concat(l, ',')
end

-- Elküldi, ha változott. mind: mindent, most (kiszálláskor, garázs előtt)
function AllapotKuld(v, mind)
    if v == 0 or MuhelyNyitva or epul[v] or not DoesEntityExist(v) then return end
    local r = Rendszam(v)
    if not r or nemKell[r] then return end
    local u, most = utolso[r] or { mikor = -1e9, tmikor = -1e9 }, GetGameTimer()
    utolso[r] = u
    if not mind and most - u.mikor < 4000 then return end
    local a = meres(v)
    local jel = ('%s %s %s %d %d %d'):format(a.motor, a.kaszni, a.kosz, a.ajto, a.gumi, a.ablak)
    local h, alak
    if mind or most - u.tmikor > 20000 then
        u.tmikor = most
        h = hangolas(v)
        if h then
            local hj = hjel(h)
            if hj == u.hjel then h = nil else u.hjel = hj end
        end
    end
    -- Változás után pár mp-cel még egyszer: addigra a szerver is a friss értékeket látja
    local ujra = u.ujra and most > u.ujra
    if jel == u.jel and not h and not mind and not ujra then return end
    u.ujra = not ujra and jel ~= u.jel and most + 5000 or nil
    if a.kaszni ~= u.kaszni or mind then
        local s = probal('horpadás', GetVehicleDeformationData, v)
        if type(s) == 'string' and #s >= 24 and s ~= u.alak then u.alak = s alak = hexbe(s) end
    end
    u.jel, u.kaszni, u.mikor = jel, a.kaszni, most
    TriggerServerEvent('rr:allapot', r, a, h or false, alak or false)
end
-- A műhely után: a tuningot akkor is küldi, ha a méréskor már ilyennek látta
function AllapotUjra(v) local r = Rendszam(v) if r and utolso[r] then utolso[r].hjel = nil end end
RegisterNetEvent('rr:allapotNem', function(r) nemKell[r] = true end)

CreateThread(function()
    local elozo = 0
    while true do
        Wait(1000)
        if En then
            local ped = PlayerPedId()
            local v = GetVehiclePedIsIn(ped, false)
            if v ~= 0 and GetPedInVehicleSeat(v, -1) ~= ped then v = 0 end
            if elozo ~= 0 and v ~= elozo then AllapotKuld(elozo, true) end
            if v ~= 0 then AllapotKuld(v) end
            elozo = v
        end
    end
end)

-- Visszaállítás ----------------------------------------------------------------------------------------------------
function AllapotNyugton(v, ms) local vege = GetGameTimer() + ms repeat Wait(200) until not DoesEntityExist(v) or hangolas(v) or GetGameTimer() > vege end
local function nyugton(v, ms)
    local vege = GetGameTimer() + ms
    while GetGameTimer() < vege do
        Wait(200)
        if not DoesEntityExist(v) then return nil end
        local h, t = hangolas(v)
        if h then return h, t end
    end
end

local function hangol(v, cel)
    -- Frissen létrejött kocsinál a készlet csak pár tized mp múlva ismert
    local h, vege = nil, GetGameTimer() + 6000
    repeat h = nyugton(v, 2000) until not DoesEntityExist(v) or h and h.kit == cel.kit or GetGameTimer() > vege
    if not h or h.kit ~= cel.kit then return print('RealRPG autó: a tuning nem állítható vissza, más a készlet') end
    -- Előbb az alapkinézet: a VI:MP is ezzel adja át a kocsit a többieknek
    if cel.preset and cel.preset ~= 0 and h.preset ~= cel.preset then
        probal('alapkinézet', N_0x6641a3e95c5a9bcf, v, cel.preset)
        Wait(900)
        h = nyugton(v, 4000) or h
    end
    local van, valt = {}, false
    for _, s in ipairs(h.s) do van[s[1]] = s[2] end
    for _, s in ipairs(cel.s or {}) do
        if van[s[1]] and van[s[1]] ~= s[2] then
            probal('alkatrész', SetVehicleTuningPart, v, s[1], s[2])
            valt = true
        end
    end
    if valt then Wait(800) nyugton(v, 6000) end
    for i, kell in ipairs({ cel.f1 or 0, cel.f2 or 0 }) do
        local most = festek(v, FESTES[i])
        if kell ~= 0 and most ~= kell then
            if most ~= 0 then probal('festék le', N_0xbaf45734dd937c4e, v, most) end
            probal('festék fel', N_0xf8d9720ab9633c40, v, kell, false)
            Wait(400)
        end
    end
end

-- d: { a = mérés, h = hangolás, alak = hex }
function AllapotVissza(v, d)
    epul[v] = true
    CreateThread(function()
        if d.h then hangol(v, d.h) end
        local a = d.a
        if a and DoesEntityExist(v) then
            for i = 0, 5 do
                if a.ajto & (1 << i) ~= 0 then probal('ajtó le', SetVehicleDoorBroken, v, i, true) end
                if a.gumi & (1 << i) ~= 0 then probal('gumi ki', SetVehicleTyreBurst, v, i, true, 1000.0) end
                if a.ablak & (1 << i) ~= 0 then probal('ablak ki', SmashVehicleWindow, v, i) end
            end
            probal('kosz fel', SetVehicleDirtLevel, v, (a.kosz or 0) + 0.0)
            if d.alak then
                for _ = 1, 8 do
                    local ok, miert = probal('horpadás vissza', SetVehicleDeformationData, v, hexki(d.alak))
                    if ok then break end
                    if _ == 8 then print('RealRPG autó: a horpadás nem ment vissza: ' .. tostring(miert)) end
                    Wait(400)
                    if not DoesEntityExist(v) then break end
                end
            end
            Wait(300)
            if DoesEntityExist(v) then
                probal('kaszni be', SetVehicleBodyHealth, v, a.kaszni + 0.0)
                probal('motor be', SetVehicleEngineHealth, v, a.motor + 0.0)
            end
        end
        Wait(1000)
        epul[v] = nil
    end)
end
