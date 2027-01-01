-- Tárgyak és emberek a világban (eladók, növények, asztalok, feketepiac). A szerver tartja nyilván őket, és minden játékosnak
-- csak azt küldi el, ami a közelében van: így nem terheli a játékot, és a titkos helyek sem derülnek ki a fájlokból.
Vilag = { dolgok = {} }
local LAT, FELED = 130.0, 160.0

VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_pult (id TEXT PRIMARY KEY, x REAL, y REAL, z REAL, h REAL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_bunlap (id INTEGER PRIMARY KEY AUTOINCREMENT, mikor INTEGER NOT NULL, licenc TEXT NOT NULL, ki TEXT NOT NULL, mit TEXT NOT NULL, x INTEGER, y INTEGER)]])

-- Minden illegális lépés ide kerül. Az admin menü Napló lapján olvasható.
function Bunlap(p, mit)
    local c = GetEntityCoords(GetPlayerPed(p.id))
    VimpDbQuery('INSERT INTO rr_bunlap (mikor, licenc, ki, mit, x, y) VALUES (?, ?, ?, ?, ?, ?)', { os.time(), p.licenc, p.nev, mit, math.floor(c.x), math.floor(c.y) })
    VimpDbQuery('DELETE FROM rr_bunlap WHERE id <= (SELECT MAX(id) FROM rr_bunlap) - 5000')
end

local function latja(p, d)
    if not p.bent or d.csak and not Frakcio.szolgal(p, d.csak) then return false end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    return tav2(c.x, c.y, d.x, d.y) < (p.lat[d.id] and FELED or LAT)
end

local function kuld(p, d)
    p.lat[d.id] = true
    TriggerClientEvent('rr:vilag', p.id, d.id, d)
end

function Vilag.tesz(d)
    Vilag.dolgok[d.id] = d
    for _, p in pairs(Jatekos) do if latja(p, d) then kuld(p, d) end end
    return d
end

function Vilag.valt(id, mezok)
    local d = Vilag.dolgok[id]
    if not d then return end
    for k, v in pairs(mezok) do if v == false then d[k] = nil else d[k] = v end end
    for _, p in pairs(Jatekos) do if p.lat[id] then kuld(p, d) end end
end

function Vilag.torol(id)
    if not Vilag.dolgok[id] then return end
    Vilag.dolgok[id] = nil
    for _, p in pairs(Jatekos) do
        if p.lat[id] then
            p.lat[id] = nil
            TriggerClientEvent('rr:vilag', p.id, id, false)
        end
    end
end

-- A dolog, ha a játékos ott áll mellette
function Vilag.ott(p, id, fajta, tav)
    local d = type(id) == 'string' and Vilag.dolgok[id]
    if not d or d.fajta ~= fajta or not d.z or p.halott or p.bilincs then return nil end
    if #(GetEntityCoords(GetPlayerPed(p.id)) - vector3(d.x, d.y, d.z)) > (tav or 4.0) then return nil end
    return d
end

-- A térképes pontoknál a magasság nem ismert. Az első odaérő játéka megméri, hol van mellette az utca, és attól fogva mindenkinek ott van.
Kapu('rr:vilagHely', 300, function(p, id, x, y, z, h)
    local d = type(id) == 'string' and Vilag.dolgok[id]
    x, y, z, h = tonumber(x), tonumber(y), tonumber(z), tonumber(h)
    if not d or d.z or not x or not y or not z or not h or x ~= x or y ~= y or z ~= z or h ~= h then return end
    if tav2(x, y, d.x, d.y) > 45 or z < -5 or z > 400 or not latja(p, d) then return end
    if d.mentes then VimpDbQuery('INSERT OR REPLACE INTO rr_pult (id, x, y, z, h) VALUES (?, ?, ?, ?, ?)', { d.mentes, x, y, z, h % 360 }) end
    Vilag.valt(id, { x = x, y = y, z = z, h = h % 360 })
end)

function Vilag.pult(id) return Db.sor('SELECT * FROM rr_pult WHERE id = ?', { id }) end

CreateThread(function()
    while true do
        Wait(1500)
        for _, p in pairs(Jatekos) do
            if p.bent then
                for id, d in pairs(Vilag.dolgok) do
                    local l = latja(p, d)
                    if l and not p.lat[id] then kuld(p, d)
                    elseif not l and p.lat[id] then
                        p.lat[id] = nil
                        TriggerClientEvent('rr:vilag', p.id, id, false)
                    end
                end
            end
        end
    end
end)

-- Többlépéses műveletek --------------------------------------------------------------------------------------------
-- A játékos játéka csak eljátssza a lépéseket. Hogy melyik jön, mennyi ideig tart, ott áll-e még, és mi lesz a vége, azt a szerver nézi.
-- f: { lepesek = { { szoveg, ms, mozdulat, jatek } }, x, y, z, sugar, lepes = fn(p, i) hamis: vége, kesz = fn(p), hiba = fn(p, i), vege = fn(p) }
Folyamat = {}
local sorszam = 0

function Folyamat.indit(p, f)
    if p.folyamat or p.halott or p.bilincs then return false end
    if GetVehiclePedIsIn(GetPlayerPed(p.id)) ~= 0 then Uzen(p, 'Szállj ki hozzá.', 'hiba') return false end
    sorszam = sorszam + 1
    local c = GetEntityCoords(GetPlayerPed(p.id))
    f.id, f.i, f.mikor = sorszam, 1, GetGameTimer()
    f.x, f.y, f.z = f.x or c.x, f.y or c.y, f.z or c.z
    p.folyamat = f
    TriggerClientEvent('rr:folyamat', p.id, f.id, f.lepesek)
    return true
end

function Folyamat.vege(p)
    local f = p.folyamat
    if not f then return end
    p.folyamat = nil
    if f.vege then f.vege(p) end
    TriggerClientEvent('rr:folyamatVege', p.id)
end

Kapu('rr:lepes', 100, function(p, id, i, jo)
    local f = p.folyamat
    if not f or f.id ~= id or f.i ~= i then return end
    local l = f.lepesek[i]
    if GetGameTimer() - f.mikor < l[2] - 400 or #(GetEntityCoords(GetPlayerPed(p.id)) - vector3(f.x, f.y, f.z)) > (f.sugar or 4.0) then return Folyamat.vege(p) end
    if l[4] and jo ~= true then
        if f.hiba then f.hiba(p, i) end
        return Folyamat.vege(p)
    end
    if f.lepes and f.lepes(p, i) == false then return Folyamat.vege(p) end
    if p.folyamat ~= f then return end
    if i < #f.lepesek then
        f.i, f.mikor = i + 1, GetGameTimer()
        return
    end
    p.folyamat = nil
    if f.kesz then f.kesz(p) end
    if f.vege then f.vege(p) end
end)
Kapu('rr:lepesVege', 100, function(p, id) if p.folyamat and p.folyamat.id == id then Folyamat.vege(p) end end)
