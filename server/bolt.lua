-- Boltok és bank
Kapu('rr:bolt', 300, function(p, helyId)
    local h = Ottvan(p, helyId, 'bolt')
    if not h then return end
    if Rablas.fut(h.id) then return Uzen(p, 'Most nem szolgálnak ki.', 'hiba') end
    local l = {}
    for i, a in ipairs(Config.boltok[h.kinalat]) do l[i] = { n = a[1], ar = a[2] } end
    TriggerClientEvent('rr:lap', p.id, 'bolt', { hely = h.id, nev = h.nev, aruk = l })
end)

-- kosar: { [sorszám] = darab }
Kapu('rr:vesz', 500, function(p, helyId, kosar, hol)
    local h = Ottvan(p, helyId, 'bolt')
    if not h or type(kosar) ~= 'table' or (hol ~= 'cash' and hol ~= 'bank') then return end
    local ossz, suly, vett = 0, Taska.suly(p.taska), {}
    for i, a in ipairs(Config.boltok[h.kinalat]) do
        local db = egesz(kosar[i] or kosar[tostring(i)] or 0, 0, Targyak[a[1]].tolteny and 200 or 20) or 0
        if db > 0 then
            ossz, suly = ossz + a[2] * db, suly + Targyak[a[1]].suly * db
            vett[#vett + 1] = { a[1], db, a[2] }
        end
    end
    if #vett == 0 then return end
    if suly > Config.taska.suly then return Uzen(p, 'Ez már túl nehéz lenne.', 'hiba') end
    if Penz.van(p, hol) < ossz then return Uzen(p, hol == 'bank' and 'Nincs ennyi pénz a számládon.' or 'Nincs nálad ennyi készpénz.', 'hiba') end
    Penz.el(p, hol, ossz, 'Boltok')
    local vissza = 0
    for _, v in ipairs(vett) do
        if Targyak[v[1]].fegyver then
            for _ = 1, v[2] do
                local sz = GyariSzam()
                if Taska.ad(p, v[1], 1, { sz = sz }) then Nyom.bejegyez(p, sz, v[1]) else vissza = vissza + v[3] end
            end
        elseif not Taska.ad(p, v[1], v[2]) then vissza = vissza + v[2] * v[3] end
    end
    if vissza > 0 then
        Penz.ad(p, hol, vissza, 'Boltok')
        Uzen(p, 'Nem fért be minden a táskádba, a többit visszakaptad.', 'hiba')
    end
    TriggerClientEvent('rr:vette', p.id)
end)

-- Bank -------------------------------------------------------------------------------------------------------
local function banklap(p, h)
    TriggerClientEvent('rr:lap', p.id, 'bank', { hely = h.id, nev = h.nev, tulaj = p.nev, szamla = p.szam, bank = p.bank, cash = Taska.db(p, 'money') })
end

Kapu('rr:bank', 300, function(p, helyId)
    local h = Ottvan(p, helyId, 'bank')
    if h then banklap(p, h) end
end)

Kapu('rr:bankMuvelet', 500, function(p, helyId, mit, db, kinek)
    local h = Ottvan(p, helyId, 'bank')
    db = egesz(db, 1, 100000000)
    if not h or not db then return end
    if mit == 'be' then
        if not Penz.el(p, 'cash', db, false) then return Uzen(p, 'Nincs nálad ennyi készpénz.', 'hiba') end
        Penz.ad(p, 'bank', db, false)
    elseif mit == 'ki' then
        if p.bank < db then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
        if not Penz.ad(p, 'cash', db, false) then return Uzen(p, 'Nincs hely a táskádban.', 'hiba') end
        Penz.el(p, 'bank', db, false)
    elseif mit == 'utal' then
        local q = Jatekos[egesz(kinek, 1, 65535) or 0]
        if not q or q == p then return Uzen(p, 'Nincs ilyen számú játékos a városban.', 'hiba') end
        if not Penz.el(p, 'bank', db, false) then return Uzen(p, 'Nincs ennyi pénz a számládon.', 'hiba') end
        Penz.ad(q, 'bank', db, false)
        Uzen(p, ('Elutaltad: %s, címzett: %s'):format(penz(db), q.nev))
        Uzen(q, ('%s utalt neked: %s'):format(p.nev, penz(db)))
    else
        return
    end
    banklap(p, h)
end)
