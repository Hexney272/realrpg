-- Fegyverek: tárgyként vannak az inventoryban. Egyszerre egy lehet kézben, a többi csak a táskában létezik.
Fegyver = {}

local function kuld(p)
    local f = p.fegyver
    TriggerClientEvent('rr:fegyver', p.id, f and { n = f, hash = Targyak[f].fegyver, loszer = Targyak[f].loszer ~= nil, db = Fegyver.loszer(p) } or false)
end

function Fegyver.loszer(p)
    local l = p.fegyver and Targyak[p.fegyver].loszer
    return l and Targyak[l] and Taska.db(p, l) or 0
end

-- Elővesz, vagy ha már ez van kézben, elrak
function Fegyver.elo(p, n)
    if p.fegyver == n then p.fegyver = nil else p.fegyver = n end
    p.fegyverLoszer = Fegyver.loszer(p)
    kuld(p)
end

function Fegyver.el(p)
    if not p.fegyver then return end
    p.fegyver = nil
    kuld(p)
end

-- A táska változott: megvan-e még, és mennyi lőszere maradt
function Fegyver.nez(p)
    if not p.fegyver then return end
    if Taska.db(p, p.fegyver) < 1 then return Fegyver.el(p) end
    local db = Fegyver.loszer(p)
    if db ~= p.fegyverLoszer then
        p.fegyverLoszer = db
        TriggerClientEvent('rr:toltenyek', p.id, db, p.loves or 0)
    end
end

-- A játékos játéka szól, hány lövés ment el. Ezzel csak fogyni tud a lőszer.
Kapu('rr:loves', 200, function(p, db, sor)
    db, sor = egesz(db, 1, 300), egesz(sor, 1, 1000000000)
    local l = p.fegyver and Targyak[p.fegyver].loszer
    if not db or not sor or not l then return end
    p.loves = sor
    Nyom.huvely(p, math.min(db, 30))
    db = math.min(db, Taska.db(p, l))
    if db < 1 then return end
    -- Szándékosan nem Taska.elvesz: lövésenként ne ugráljon jelzés a képernyőn
    for i = Config.taska.hely, 1, -1 do
        local v = p.taska[i]
        if v and v.n == l and db > 0 then
            local innen = math.min(db, v.db)
            v.db, db = v.db - innen, db - innen
            if v.db == 0 then p.taska[i] = nil end
        end
    end
    Taska.valtozott(p)
end)

-- Az első belépéskor a játékban nála lévő fegyverek egyszer átkerülnek tárgynak
function Fegyver.atvesz(p, lista)
    if p.egyeb.atvett then return end
    p.egyeb.atvett = true
    if not Config.fegyver.atvesz or type(lista) ~= 'table' then return end
    local kapott, loszer = 0, {}
    for i = 1, math.min(#lista, 8) do
        local n = lista[i]
        local d = type(n) == 'string' and Targyak[n]
        if d and d.fegyver and Taska.db(p, n) == 0 and Taska.berak(p, n, 1) then
            kapott = kapott + 1
            if d.loszer then loszer[d.loszer] = true end
        end
    end
    for l in pairs(loszer) do Taska.berak(p, l, Config.fegyver.atveszLoszer) end
    if kapott == 0 then return end
    Taska.valtozott(p)
    Uzen(p, ('A nálad lévő fegyverek a táskádba kerültek: %d db'):format(kapott))
end
