-- Nyomok: töltényhüvely, vér, ujjlenyomat. A szerver teszi le őket, és csak a szolgálatban lévő rendőrök látják.
Nyom = {}
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_fegyver (sz TEXT PRIMARY KEY, licenc TEXT NOT NULL, nev TEXT NOT NULL, n TEXT NOT NULL, mikor INTEGER NOT NULL)]])
VimpDbQuery([[CREATE TABLE IF NOT EXISTS rr_labor (id INTEGER PRIMARY KEY AUTOINCREMENT, fajta TEXT NOT NULL, kod TEXT NOT NULL, adat TEXT NOT NULL, hol TEXT NOT NULL, mikor INTEGER NOT NULL, ki TEXT NOT NULL, kesz INTEGER NOT NULL)]])
local C, sorszam, lista = Config.nyom, 0, {}
local NEV = { huvely = 'Töltényhüvely', ver = 'Vérnyom', ujj = 'Ujjlenyomat' }

-- Emberenként állandó kód: ismeretlen tettesnél is látszik, ha ugyanaz volt két helyszínen
local function kod(licenc)
    local s = 5381
    for i = 1, #licenc do s = (s * 33 + licenc:byte(i)) % 4294967296 end
    return ('%04X-%04X'):format(s // 65536, s % 65536)
end

local function tesz(fajta, kulcs, d, c)
    for _, x in ipairs(lista) do
        if x.fajta == fajta and x.kulcs == kulcs and tav2(x.x, x.y, c.x, c.y) < C.kupac and math.abs(x.z - c.z) < 3 then
            x.db, x.mikor = x.db + (d.db or 1), os.time()
            return
        end
    end
    while #lista >= C.legtobb do Vilag.torol(lista[1].id) table.remove(lista, 1) end
    sorszam = sorszam + 1
    local x = { id = 'nyom:' .. sorszam, fajta = fajta, kulcs = kulcs, d = d, db = d.db or 1, x = c.x, y = c.y, z = c.z - 1.0, mikor = os.time() }
    lista[#lista + 1] = x
    Vilag.tesz({ id = x.id, fajta = 'nyom', mi = fajta, x = x.x, y = x.y, z = x.z, h = 0, csak = 'rendor' })
end
local function hely(p) return GetEntityCoords(GetPlayerPed(p.id)) end

function Nyom.huvely(p, db)
    if not p.fegyverSz or GetPlayerRoutingBucket(p.id) ~= 0 then return end
    tesz('huvely', p.fegyverSz, { sz = p.fegyverSz, n = p.fegyver, db = db }, hely(p))
end
function Nyom.ver(p) if GetPlayerRoutingBucket(p.id) == 0 then tesz('ver', p.licenc, { licenc = p.licenc }, hely(p)) end end
function Nyom.ujj(licenc, x, y, z) tesz('ujj', licenc, { licenc = licenc }, { x = x, y = y, z = z + 1.0 }) end

-- Bolti vásárláskor a fegyver a vevő nevére kerül
function Nyom.bejegyez(p, sz, n) VimpDbQuery('INSERT OR REPLACE INTO rr_fegyver (sz, licenc, nev, n, mikor) VALUES (?, ?, ?, ?, ?)', { sz, p.licenc, p.nev, n, os.time() }) end

Kapu('rr:nyomFel', 600, function(p, id)
    if not Frakcio.szolgal(p, 'rendor') then return end
    local v = Vilag.ott(p, id, 'nyom', 3.5)
    if not v then return end
    if Taska.db(p, 'empty_evidence_bag') < 1 then return Uzen(p, 'Nincs üres bizonyítéktasakod. Az őrsön, szolgálatba álláskor kapsz.', 'hiba') end
    Folyamat.indit(p, { lepesek = { { 'Nyom rögzítése', 2500, 'ir' }, { 'Tasakba zárás', 2500, 'letesz' } }, x = v.x, y = v.y, z = v.z, kesz = function()
        for i, x in ipairs(lista) do
            if x.id == id then
                if not Taska.elvesz(p, 'empty_evidence_bag', 1) then return end
                local h = LegkozelebbiHely('rendorseg', x.x, x.y)
                local m = { f = x.fajta, db = x.db, hol = h and h.kornyek or '', mikor = x.mikor, d = { licenc = x.d.licenc, sz = x.d.sz, n = x.d.n } }
                if not Taska.ad(p, 'evidence_bag', 1, m) then Taska.ad(p, 'empty_evidence_bag', 1) return Uzen(p, 'Nem fér el nálad.', 'hiba') end
                table.remove(lista, i)
                Vilag.torol(id)
                return Uzen(p, ('Begyűjtötted: %s. Az őrsön add le a laborba.'):format(NEV[x.fajta]))
            end
        end
    end })
end)

Kapu('rr:labor', 1000, function(p, helyId)
    local h = Ottvan(p, helyId)
    if not h or h.tipus ~= 'rendorseg' or not Frakcio.szolgal(p, 'rendor') then return end
    local db = 0
    for i = 1, Config.taska.hely do
        local v = p.taska[i]
        if v and v.n == 'evidence_bag' and v.m and v.m.f then
            local m = v.m
            VimpDbQuery('INSERT INTO rr_labor (fajta, kod, adat, hol, mikor, ki, kesz) VALUES (?, ?, ?, ?, ?, ?, ?)',
                { m.f, m.f == 'huvely' and m.d.sz or kod(m.d.licenc), json.encode({ licenc = m.d.licenc, n = m.d.n, db = m.db }), m.hol, m.mikor, p.nev, os.time() + C.labor })
            p.taska[i] = nil
            db = db + 1
        end
    end
    if db == 0 then return Uzen(p, 'Nincs nálad begyűjtött nyom.', 'hiba') end
    Taska.valtozott(p, 'evidence_bag', -db)
    Ment(p)
    Uzen(p, ('Leadtál %d nyomot. Az eredmény %d perc múlva a tabletben lesz.'):format(db, math.ceil(C.labor / 60)))
end)

-- A tablet lapja. Vér és ujjlenyomat csak akkor ad nevet, ha az illető már szerepel a nyilvántartásban.
function Nyom.lista()
    local l = {}
    for i, s in ipairs(Db.sorok('SELECT * FROM rr_labor ORDER BY id DESC LIMIT 60')) do
        local a, x = json.decode(s.adat), { nev = NEV[s.fajta], hol = s.hol, mikor = s.mikor, ki = s.ki }
        if s.kesz > os.time() then x.var = s.kesz - os.time()
        elseif s.fajta == 'huvely' then
            local f = Db.sor('SELECT nev FROM rr_fegyver WHERE sz = ?', { s.kod })
            x.kod, x.mit = s.kod, ('%s, %d lövés'):format(Targyak[a.n] and Targyak[a.n].nev or a.n, a.db)
            x.kie = f and f.nev or s.kod:find('^RK') and 'Rendőrségi fegyver' or nil
        else
            local f = Db.sor('SELECT nev FROM rr_birsag WHERE licenc = ? UNION SELECT nev FROM rr_korozes WHERE licenc = ? LIMIT 1', { a.licenc, a.licenc })
            x.kod, x.mit, x.kie = s.kod, s.fajta == 'ver' and 'DNS-kód' or 'Lenyomatkód', f and f.nev or nil
        end
        l[i] = x
    end
    return l
end

CreateThread(function()
    local mp = 0
    while true do
        Wait(1000)
        mp = mp + 1
        for _, p in pairs(Jatekos) do
            if p.bent and not p.halott then
                local e = GetEntityHealth(GetPlayerPed(p.id))
                if p.verElet and p.verElet - e >= C.verEsik and e > 0 then Nyom.ver(p) end
                p.verElet = e
            else
                if p.halott and p.verElet then Nyom.ver(p) end
                p.verElet = nil
            end
        end
        if mp % 30 == 0 then
            for i = #lista, 1, -1 do if os.time() - lista[i].mikor > C.perc * 60 then Vilag.torol(lista[i].id) table.remove(lista, i) end end
        end
    end
end)
