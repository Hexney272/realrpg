-- Könyvelés: honnan jön és hová megy el a pénz. Az admin menü Gazdaság lapja mutatja.
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_gazdasag (nap INTEGER NOT NULL, forras TEXT NOT NULL, be INTEGER NOT NULL DEFAULT 0, ki INTEGER NOT NULL DEFAULT 0, db INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (nap, forras))]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_verzio (mi TEXT PRIMARY KEY, mikor INTEGER NOT NULL)]])
local gyujt = {}    -- forrás -> { be, ki, db }

-- db pozitív: új pénz kerül a városba; negatív: pénz tűnik el belőle. A játékosok közti mozgás nem számít.
function Gazdasag.konyvel(forras, db)
    local g = gyujt[forras] or { 0, 0, 0 }
    gyujt[forras] = g
    if db > 0 then g[1] = g[1] + db else g[2] = g[2] - db end
    g[3] = g[3] + 1
end
function Gazdasag.ment()
    local nap = os.time() // 86400
    for f, g in pairs(gyujt) do
        VimpDbQuery('INSERT INTO rr_gazdasag (nap, forras, be, ki, db) VALUES (?, ?, ?, ?, ?) ON CONFLICT (nap, forras) DO UPDATE SET be = be + excluded.be, ki = ki + excluded.ki, db = db + excluded.db',
            { nap, f, math.floor(g[1]), math.floor(g[2]), g[3] })
    end
    gyujt = {}
end

function Gazdasag.ber(n) return math.floor(n * Gazdasag.szorzo + 0.5) end

-- Mozog-e még. A játékosok ciklusa másodpercenként hívja.
function Gazdasag.figyel(p)
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if not p.afkHol or #(c - p.afkHol) > 2.5 then p.afkHol, p.mozgott = c, os.time() end
end
function Gazdasag.afk(p) return p.mozgott ~= nil and os.time() - p.mozgott > Gazdasag.afkPerc * 60 end

-- Óránként egyszer, játékban töltött idő után
function Gazdasag.ado(p)
    local s = Db.sor('SELECT COALESCE(SUM(ar), 0) AS db FROM rr_jarmu WHERE tulaj = ? AND foglalt IS NULL', { p.licenc }).db
    local ado = math.min(p.bank, math.floor(s * Gazdasag.adoResz + 0.5))
    if ado < 1 or not Penz.el(p, 'bank', ado, 'Gépjárműadó') then return end
    Uzen(p, ('Gépjárműadó: %s'):format(penz(ado)))
end

-- Mennyi pénz van most a városban
function Gazdasag.lap()
    Gazdasag.ment()
    local d = { bank = 0, kp = 0, fekete = 0, ceg = Db.sor('SELECT COALESCE(SUM(penz), 0) AS db FROM rr_kamion_ceg').db, autok = Db.sor('SELECT COALESCE(SUM(ar), 0) AS db FROM rr_jarmu').db, emberek = {} }
    local bent = {}
    for _, p in pairs(Jatekos) do bent[p.licenc] = p end
    for _, s in ipairs(Db.sorok('SELECT licenc, nev, bank, taska FROM rr_karakter')) do
        local p = bent[s.licenc]
        local kp, fk = 0, 0
        if p then s.bank, kp, fk = p.bank, Taska.db(p, 'money'), Taska.db(p, 'black_money')
        else
            local ok, t = pcall(json.decode, s.taska or '[]')
            for _, v in ipairs(ok and type(t) == 'table' and t or {}) do if v.n == 'money' then kp = kp + v.db elseif v.n == 'black_money' then fk = fk + v.db end end
        end
        d.bank, d.kp, d.fekete = d.bank + s.bank, d.kp + kp, d.fekete + fk
        d.emberek[#d.emberek + 1] = { nev = s.nev, ossz = s.bank + kp + fk }
    end
    table.sort(d.emberek, function(a, b) return a.ossz > b.ossz end)
    for i = #d.emberek, 9, -1 do d.emberek[i] = nil end
    d.forrasok = Db.sorok('SELECT forras, SUM(be) AS be, SUM(ki) AS ki, SUM(db) AS db FROM rr_gazdasag WHERE nap > ? GROUP BY forras', { os.time() // 86400 - 7 })
    return d
end

CreateThread(function()
    while true do
        Wait(60000)
        Gazdasag.ment()
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then Gazdasag.ment() end end)
