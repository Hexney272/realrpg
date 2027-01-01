-- Autók: vásárlás, garázs, zár, benzin. Az autót a tulaj játéka hozza létre, a rendszám köti az adatbázishoz.
Auto = { nyitott = {}, tank = {} }  -- rendszám -> nincs bezárva ; rendszám -> üzemanyag

local ModellId = {}
for _, f in ipairs(Autok) do for _, a in ipairs(f.lista) do ModellId[a.modell] = a end end

local BETU = 'ABCDEFGHJKLMNPRSTUVXYZ'
local function ujRendszam()
    for _ = 1, 50 do
        local r = ''
        for _ = 1, 3 do local i = math.random(#BETU) r = r .. BETU:sub(i, i) end
        r = r .. ('%04d'):format(math.random(0, 9999))
        if not Db.sor('SELECT 1 AS van FROM rr_jarmu WHERE rendszam = ?', { r }) then return r end
    end
end

local function tomor(s) return type(s) == 'string' and s:gsub('%s', ''):upper() or nil end

-- Az a kocsi, amelyiken ez a rendszám van. A rendszámot a szerver látja, nem a játékos mondja.
function Auto.keres(rendszam)
    for _, v in ipairs(GetAllVehicles()) do
        if tomor(GetVehicleNumberPlateText(v)) == rendszam then return v end
    end
end

function Auto.tulaj(p, rendszam)
    local s = type(rendszam) == 'string' and Db.sor('SELECT * FROM rr_jarmu WHERE rendszam = ?', { rendszam })
    if s and s.tulaj == p.licenc then return s end
    if p.kamion and p.kamion.rendszam == rendszam then return { rendszam = rendszam, nev = 'Kamion', ceges = true } end
    if p.adminAutok and p.adminAutok[rendszam] then return { rendszam = rendszam, nev = 'Admin autó', ceges = true } end
    if p.szolgAuto == rendszam then return { rendszam = rendszam, nev = 'Szolgálati autó', ceges = true } end
    if p.munka and p.munka.rendszam == rendszam then return { rendszam = rendszam, nev = 'Céges autó', ceges = true } end
end

local function olvas(s)
    local ok, t = pcall(json.decode, s or 'null')
    return ok and type(t) == 'table' and t or nil
end

-- Amit a játékos játékának vissza kell raknia a kocsira
function Auto.allapot(s)
    if not s.allapot and not s.hangolas then return nil end
    return { a = olvas(s.allapot), h = olvas(s.hangolas), alak = s.alak }
end

-- Állapot: a sofőr játéka küldi. A motort és a kasznit a szerver a saját adatából veszi, nem a játékostól.
local function bit6(x) return egesz(x, 0, 63) or 0 end
local function eges(szerver, kliens)
    kliens = tonumber(kliens)
    if not kliens or kliens ~= kliens then kliens = 1 end
    return kozt(math.min(tonumber(szerver) or 1, kliens), 0, 1)
end
local function hash32(x) return egesz(x, 0, 4294967295) end
Kapu('rr:allapot', 150, function(p, r, a, h, alak)
    r = tomor(r)
    if not r or #r > 12 or type(a) ~= 'table' then return end
    local sor = Db.sor('SELECT hangolas FROM rr_jarmu WHERE rendszam = ?', { r })
    if not sor then return TriggerClientEvent('rr:allapotNem', p.id, r) end
    local v = Auto.keres(r)
    if not v then return end
    -- Csak az, aki vezeti, vagy épp most szállt ki belőle
    local ped, jo = GetPlayerPed(p.id), false
    if GetPedInVehicleSeat(v, -1) == ped then
        p.vezette, jo = { r = r, mikor = GetGameTimer() }, true
    elseif p.vezette and p.vezette.r == r and GetGameTimer() - p.vezette.mikor < 8000 and GetPedInVehicleSeat(v, -1) == 0 then jo = true end
    if not jo then return end
    local kosz = tonumber(a.kosz) or 0
    if kosz ~= kosz then kosz = 0 end
    VimpDbQuery('UPDATE rr_jarmu SET allapot = ? WHERE rendszam = ?', { json.encode({ motor = eges(GetVehicleEngineHealth(v), a.motor), kaszni = eges(GetVehicleBodyHealth(v), a.kaszni), kosz = kozt(kosz, 0, 15), ajto = bit6(a.ajto), gumi = bit6(a.gumi), ablak = bit6(a.ablak) }), r })
    if type(h) == 'table' and type(h.s) == 'table' and #h.s <= 256 then
        local t = { kit = hash32(h.kit), preset = hash32(h.preset), f1 = hash32(h.f1) or 0, f2 = hash32(h.f2) or 0, s = {} }
        for _, s in ipairs(h.s) do
            local hely, mi = type(s) == 'table' and hash32(s[1]), type(s) == 'table' and hash32(s[2])
            if hely and mi then t.s[#t.s + 1] = { hely, mi } end
        end
        -- Az első mérés a gyári kinézet; utána csak az változhat, amit műhelyben kifizettek
        local regi = olvas(sor.hangolas)
        if regi then t = Auto.tuningSzur(p, r, regi, t) end
        if t and t.kit then VimpDbQuery('UPDATE rr_jarmu SET hangolas = ? WHERE rendszam = ?', { json.encode(t), r }) end
    end
    -- VDF1: legfeljebb 24 + 2 * 256 + 12 * 2048 bájt
    if type(alak) == 'string' and #alak >= 48 and #alak <= 50224 and #alak % 2 == 0 and alak:sub(1, 8) == '56444631' and not alak:find('%X') then
        VimpDbQuery('UPDATE rr_jarmu SET alak = ? WHERE rendszam = ?', { alak, r })
    end
end)

function Auto.kihoz(p, s)
    Auto.tank[s.rendszam] = s.tank
    Auto.nyitott[s.rendszam] = true
    TriggerClientEvent('rr:autoki', p.id, { rendszam = s.rendszam, modell = s.modellnev or '0x' .. s.modell:upper(), tank = s.tank, nev = s.nev, all = Auto.allapot(s) })
    TriggerClientEvent('rr:zar', -1, s.rendszam, false)
end

function Auto.zarak(id)
    local l = {}
    for r, ny in pairs(Auto.nyitott) do if ny == false then l[#l + 1] = r end end
    TriggerClientEvent('rr:zarak', id, l)
end

-- Kereskedés -----------------------------------------------------------------------------------------------
Kapu('rr:autok', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'autok')
    if h then TriggerClientEvent('rr:lap', p.id, 'autok', { hely = h.id, nev = h.nev, bank = p.bank, cash = Taska.db(p, 'money') }) end
end)

Kapu('rr:autovesz', 1500, function(p, helyId, modell, hol)
    local h, a = Ottvan(p, helyId, 'autok'), ModellId[modell]
    if not h or not a or (hol ~= 'cash' and hol ~= 'bank') then return end
    local van = Db.sor('SELECT COUNT(*) AS db FROM rr_jarmu WHERE tulaj = ?', { p.licenc }).db
    if van >= Config.jarmu.legtobb then return Uzen(p, ('Legfeljebb %d autód lehet.'):format(Config.jarmu.legtobb), 'hiba') end
    if Penz.van(p, hol) < a.ar then return Uzen(p, hol == 'bank' and 'Nincs ennyi pénz a számládon.' or 'Nincs nálad ennyi készpénz.', 'hiba') end
    local r = ujRendszam()
    if not r or not Penz.el(p, hol, a.ar, 'Autóvásárlás') then return end
    VimpDbQuery('INSERT INTO rr_jarmu (rendszam, tulaj, nev, modell, ar, tank, kint) VALUES (?, ?, ?, ?, ?, 60, 1)', { r, p.licenc, a.nev, a.modell, a.ar })
    Ment(p)
    Parkolas.ki(r)
    Auto.kihoz(p, { rendszam = r, modell = a.modell, tank = 60, nev = a.nev })
    Uzen(p, ('Tiéd: %s, rendszáma %s'):format(a.nev, r))
end)

-- Garázs -----------------------------------------------------------------------------------------------------
local function garazslap(p, h)
    local l = {}
    for i, s in ipairs(Db.sorok('SELECT * FROM rr_jarmu WHERE tulaj = ? ORDER BY nev', { p.licenc })) do
        local a = olvas(s.allapot)
        l[i] = { ep = a and math.floor((a.motor + a.kaszni) * 50 + 0.5) or 100, foglalt = s.foglalt ~= nil, r = s.rendszam, nev = s.nev, tank = math.floor(Auto.tank[s.rendszam] or s.tank), kint = s.kint == 1, ar = math.floor(s.ar * Config.jarmu.eladas) }
    end
    TriggerClientEvent('rr:lap', p.id, 'garazs', { hely = h.id, nev = h.nev, autok = l, vontatas = Config.jarmu.vontatas })
end

Kapu('rr:garazs', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'garazs')
    if not h then return end
    local v = GetVehiclePedIsIn(GetPlayerPed(p.id))
    if v == 0 then return garazslap(p, h) end
    -- Autóval jött: beállítja
    local r = tomor(GetVehicleNumberPlateText(v))
    p.vezette = r and { r = r, mikor = GetGameTimer() }
    local s = r and Auto.kulcs(p, r)
    if not s or s.ceges then return Uzen(p, 'Ide csak a saját autódat állíthatod be.', 'hiba') end
    if GetPedInVehicleSeat(v, -1) ~= GetPlayerPed(p.id) then return end
    Parkolas.be(r)
    VimpDbQuery('UPDATE rr_jarmu SET tank = ? WHERE rendszam = ?', { Auto.tank[r] or s.tank, r })
    Auto.nyitott[r], Auto.tank[r] = nil, nil
    TriggerClientEvent('rr:autobe', p.id)
    SetTimeout(1200, function() DeleteEntity(v) end)
    Uzen(p, ('%s beállítva a garázsba.'):format(s.nev))
end)

Kapu('rr:garazsKi', 1500, function(p, helyId, r)
    local h = Ottvan(p, helyId, 'garazs')
    local s = h and Auto.tulaj(p, r)
    if not s or s.ceges or GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then return end
    if s.foglalt then return Uzen(p, 'Lefoglalta a rendőrség. Az őrsön válthatod ki.', 'hiba') end
    if s.kint == 1 then
        local hol, v = Parkolas.keres(r)
        if hol then  -- ha már nincs sehol, ingyen visszakapja
            if not Penz.el(p, 'bank', Config.jarmu.vontatas, 'Vontatás') then return Uzen(p, 'A vontatásra nincs elég pénz a számládon.', 'hiba') end
            if v then DeleteEntity(v) end
        end
        s.tank = Auto.tank[r] or s.tank
    end
    Parkolas.ki(r)
    Auto.kihoz(p, s)
end)

Kapu('rr:garazsElad', 1500, function(p, helyId, r)
    local h = Ottvan(p, helyId, 'garazs')
    local s = h and Auto.tulaj(p, r)
    if not s or s.ceges then return end
    if s.kint == 1 then return Uzen(p, 'Előbb állítsd be a garázsba.', 'hiba') end
    if s.foglalt then return Uzen(p, 'Lefoglalta a rendőrség, előbb váltsd ki.', 'hiba') end
    if not Tarolo.ures(r) then return Uzen(p, 'Előbb pakold ki a csomagtartót és a kesztyűtartót.', 'hiba') end
    VimpDbQuery('DELETE FROM rr_jarmu WHERE rendszam = ?', { r })
    VimpDbQuery('DELETE FROM rr_kulcs WHERE rendszam = ?', { r })
    local kap = math.floor(s.ar * Config.jarmu.eladas)
    Penz.ad(p, 'bank', kap, 'Autóeladás')
    Ment(p)
    Uzen(p, ('Eladtad: %s, %s a számládon.'):format(s.nev, penz(kap)))
    garazslap(p, h)
end)

-- Zár ---------------------------------------------------------------------------------------------------------
Kapu('rr:zaras', 600, function(p, r)
    r = tomor(r)
    if not r or not Auto.kulcs(p, r) then return Uzen(p, 'Ehhez nincs kulcsod.', 'hiba') end
    local v = Parkolas.keres(r)
    if v and #(v - GetEntityCoords(GetPlayerPed(p.id))) > 25.0 then return end
    local zar = Auto.nyitott[r] ~= false
    Auto.nyitott[r] = not zar
    TriggerClientEvent('rr:zar', -1, r, zar)
    Uzen(p, zar and 'Bezártad az autót.' or 'Kinyitottad az autót.')
end)

-- Benzin: a sofőr játéka méri, de csak csökkenteni tudja ----------------------------------------------------------
Kapu('rr:tank', 4000, function(p, r, t)
    r, t = tomor(r), tonumber(t)
    if not r or not t or t ~= t or not Auto.tank[r] or not Auto.kulcs(p, r) then return end
    Auto.tank[r] = kozt(t, 0, Auto.tank[r])
end)

local function tolt(p, r, meddig)
    if Auto.tank[r] then Auto.tank[r] = meddig end
    TriggerClientEvent('rr:tele', p.id, r, meddig)
end

Kapu('rr:tankol', 800, function(p, helyId, r, mostT)
    local h = Ottvan(p, helyId, 'kut')
    r, mostT = tomor(r), tonumber(mostT)
    if not h or not r or not mostT then return end
    local t = Auto.tank[r] or kozt(mostT, 0, 100)
    local kell = math.ceil(100 - t)
    if kell <= 0 then return Uzen(p, 'Tele van a tank.') end
    local hol = Taska.db(p, 'money') >= Config.benzin.liter and 'cash' or 'bank'
    local db = math.min(kell, Penz.van(p, hol) // Config.benzin.liter)
    if db < 1 then return Uzen(p, 'Nincs pénzed benzinre.', 'hiba') end
    Penz.el(p, hol, db * Config.benzin.liter, 'Benzin')
    tolt(p, r, math.min(100, t + db))
    Uzen(p, ('Tankoltál: %d liter, %s'):format(db, penz(db * Config.benzin.liter)))
end)

Kapu('rr:kannaKesz', 2000, function(p, r, mostT)
    r, mostT = tomor(r), tonumber(mostT)
    if not r or not mostT or not Taska.elvesz(p, 'jerrycan', 1) then return end
    tolt(p, r, math.min(100, (Auto.tank[r] or kozt(mostT, 0, 100)) + Targyak.jerrycan.tankol))
end)

Kapu('rr:javitva', 2000, function(p, r)
    if not Taska.elvesz(p, 'repairkit', 1) then return end
    r = tomor(r)
    local hol, v = nil, nil
    if r then hol, v = Parkolas.keres(r) end
    if v or not hol then TriggerClientEvent('rr:javitas', p.id) end
    if hol and #(hol - GetEntityCoords(GetPlayerPed(p.id))) < 9.0 then
        -- Csak annyira, hogy elguruljon a műhelyig: motor és gumik. A kaszni marad, amilyen volt.
        local s = Db.sor('SELECT allapot FROM rr_jarmu WHERE rendszam = ?', { r })
        local a = s and olvas(s.allapot)
        if a then
            a.motor, a.gumi = math.max(a.motor, Config.jarmu.javitokeszlet), 0
            VimpDbQuery('UPDATE rr_jarmu SET allapot = ? WHERE rendszam = ?', { json.encode(a), r })
        end
        if not v then Parkolas.ujra(r) Uzen(p, 'Elindul, a műhelyig elviszed.') end
    end
end)

CreateThread(function()
    while true do
        Wait(60000)
        for r, t in pairs(Auto.tank) do VimpDbQuery('UPDATE rr_jarmu SET tank = ? WHERE rendszam = ?', { t, r }) end
    end
end)
