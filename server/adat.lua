-- Adatbázis: a VI:MP saját adatbázisa (vimp.db a server.cfg mellett). Nem kell hozzá MySQL.
Db = {}

function Db.sorok(sql, p) return VimpDbQuery(sql, p or {}) end
function Db.sor(sql, p) return (VimpDbQuery(sql, p or {}))[1] end

VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_karakter (
    licenc TEXT PRIMARY KEY, nev TEXT NOT NULL, szul TEXT NOT NULL, nem TEXT NOT NULL, szam TEXT NOT NULL,
    bank INTEGER NOT NULL DEFAULT 0, ehseg INTEGER NOT NULL DEFAULT 100, szomj INTEGER NOT NULL DEFAULT 100,
    elet INTEGER NOT NULL DEFAULT 100, x REAL, y REAL, z REAL, h REAL,
    taska TEXT NOT NULL DEFAULT '[]', egyeb TEXT NOT NULL DEFAULT '{}', admin INTEGER NOT NULL DEFAULT 0,
    keszult INTEGER NOT NULL)]])
VimpDbQuery([[CREATE UNIQUE INDEX IF NOT EXISTS rr_karakter_nev ON rr_karakter (nev)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_jarmu (
    rendszam TEXT PRIMARY KEY, tulaj TEXT NOT NULL, nev TEXT NOT NULL, modell TEXT NOT NULL, ar INTEGER NOT NULL,
    tank REAL NOT NULL DEFAULT 100, kint INTEGER NOT NULL DEFAULT 0)]])
-- 1.7.1: az autó állapota, tuningja és horpadásai
for _, o in ipairs({ 'allapot TEXT', 'hangolas TEXT', 'alak TEXT', 'foglalt TEXT', 'x REAL', 'y REAL', 'z REAL', 'h REAL' }) do
    if not Db.sor("SELECT name FROM pragma_table_info('rr_jarmu') WHERE name = ?", { o:match('^%a+') }) then VimpDbQuery('ALTER TABLE rr_jarmu ADD COLUMN ' .. o) end
end
VimpDbQuery([[CREATE INDEX IF NOT EXISTS rr_jarmu_tulaj ON rr_jarmu (tulaj)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_hely (id TEXT PRIMARY KEY, x REAL, y REAL, z REAL, h REAL)]])

VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_tiltas (licenc TEXT PRIMARY KEY, nev TEXT NOT NULL, ok TEXT NOT NULL, meddig INTEGER NOT NULL, ki TEXT NOT NULL, mikor INTEGER NOT NULL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_naplo (id INTEGER PRIMARY KEY AUTOINCREMENT, mikor INTEGER NOT NULL, ki TEXT NOT NULL, mit TEXT NOT NULL)]])

-- Aminek nem tudjuk a helyét, az a garázsban várja a gazdáját. A többi ott áll, ahol hagyták (server/parkolas.lua).
VimpDbQuery('UPDATE rr_jarmu SET kint = 0 WHERE x IS NULL')

-- A helyek: a valódi Leonida-pontok, a játékban átállított koordinátákkal
Helyek, HelyId, Atirt = HelyLista(), {}, {}
for _, h in ipairs(Helyek) do HelyId[h.id] = h end
Kezdohely = Config.kezdohely
for _, s in ipairs(Db.sorok('SELECT * FROM rr_hely')) do
    local h = HelyId[s.id]
    if h then
        h.x, h.y, h.z, h.h = s.x, s.y, s.z, s.h
        Atirt[s.id] = { x = s.x, y = s.y, z = s.z, h = s.h }
    elseif s.id == 'kezdohely' then
        Kezdohely = { x = s.x, y = s.y, z = s.z, h = s.h }
    end
end

-- A legközelebbi hely egy fajtából
function LegkozelebbiHely(tipus, x, y)
    local leg, d0 = nil, 1e12
    for _, h in ipairs(Helyek) do
        if h.tipus == tipus then
            local d = tav2(h.x, h.y, x, y)
            if d < d0 then leg, d0 = h, d end
        end
    end
    return leg, d0
end
