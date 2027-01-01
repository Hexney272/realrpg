-- Kinézet: a karakterkészítő, az öltözék, a ruhabolt, a fodrász és a tetováló szerveroldala.
-- A kinézet { rész = darab azonosítója }; ami a játékostól jön, azt a Pieces.checked olvassa be, másképp nem kerül mentésbe.
Kinezet = {}
local valaszt = {}   -- játékos id -> { csak = { rész = ár } vagy nil, uj = első alkalom }

local function neme(p) return p.nem == 'no' and 'f' or 'm' end

-- alap: az arc pillanatképe a játéktól, enélkül minden belépéskor más arcot adna ugyanannak a típusnak
local function joAlap(a) return type(a) == 'string' and #a < 700 and a:match('^v1:%x+:%x+:%x+$') and a or nil end

function Kinezet.adat(p)
    local k, sex = p.egyeb.kinezet, neme(p)
    if not Pieces.ismert(sex, k) then return nil end
    return { sex = sex, look = Pieces.checked(sex, k), levett = p.egyeb.levett, alap = p.egyeb.alap }
end

function Kinezet.kuld(p) TriggerClientEvent('rr:kinezet', p.id, Kinezet.adat(p)) end

-- csak: nil a teljes készítőhöz, vagy { rész = ár } egy boltban
function Kinezet.nyit(p, cim, csak)
    if valaszt[p.id] or p.halott then return end
    Csere.vege(p)
    Fegyver.el(p)
    local uj = not Kinezet.adat(p)
    valaszt[p.id] = { csak = csak, uj = uj }
    if not csak then SetPlayerRoutingBucket(p.id, 5000 + p.id) end  -- a készítőben senki ne sétáljon a képbe
    TriggerClientEvent('rr:karakter', p.id, { sex = neme(p), look = Pieces.checked(neme(p), p.egyeb.kinezet), alap = p.egyeb.alap, nev = cim or p.nev, csak = csak, uj = uj })
end

function Kinezet.vege(p)
    local v = valaszt[p.id]
    valaszt[p.id] = nil
    if v and not v.csak then SetPlayerRoutingBucket(p.id, 0) end
end

Kapu('rr:stilus', 400, function(p, helyId)
    local h = Ottvan(p, helyId, 'stilus')
    if not h then return end
    if not Kinezet.adat(p) then return Kinezet.nyit(p) end
    Kinezet.nyit(p, h.nev, Config.stilus[h.stilus])
end)

Kapu('rr:karakterKesz', 600, function(p, look, alap)
    local v = valaszt[p.id]
    if not v then return end
    local sex = neme(p)
    local uj = Pieces.checked(sex, look)
    if v.csak then
        -- Boltban csak az változhat, amit ott árulnak, és minden új darab pénzbe kerül
        local elott, ar = Pieces.checked(sex, p.egyeb.kinezet), 0
        local lett, fel = {}, {}
        for resz, d in pairs(elott) do lett[resz] = d end
        for resz, mennyi in pairs(v.csak) do
            if uj[resz] ~= elott[resz] then
                lett[resz] = uj[resz]
                if uj[resz] then ar = ar + mennyi end
                fel[#fel + 1] = resz
            end
        end
        if ar > 0 and not (Penz.el(p, 'cash', ar, 'Ruha, fodrász') or Penz.el(p, 'bank', ar, 'Ruha, fodrász')) then
            return TriggerClientEvent('rr:karakterSzol', p.id, ('Ez %s, és nincs nálad ennyi.'):format(penz(ar)))
        end
        for _, resz in ipairs(fel) do p.egyeb.levett[resz] = nil end
        uj = Pieces.checked(sex, lett)
    else
        p.egyeb.levett, p.egyeb.alap = {}, joAlap(alap)
    end
    p.egyeb.kinezet = uj
    Kinezet.vege(p)
    Ment(p)
    TriggerClientEvent('rr:karakterZar', p.id)
    Kinezet.kuld(p)
    if v.uj then
        Uzen(p, ('Üdv Vice Cityben, %s!'):format(p.nev))
        Uzen(p, 'Munkát a városházánál találsz, a térképen Munkaközvetítő néven.')
        Uzen(p, ('Inventory: %s, gyorssáv: 1-5'):format(Config.billentyu.taska))
    end
end)

-- Kilépés változtatás nélkül. Az első alkalommal nem lehet: arc nélkül nem indul játék.
Kapu('rr:karakterMegse', 600, function(p)
    local v = valaszt[p.id]
    if not v or v.uj then return end
    Kinezet.vege(p)
    TriggerClientEvent('rr:karakterZar', p.id)
    Kinezet.kuld(p)
end)

-- Öltözék az inventoryban: le és fel
local LEVEHETO = {}
for _, resz in ipairs(Pieces.oltozek) do LEVEHETO[resz] = true end
Kapu('rr:oltozek', 700, function(p, resz)
    local k = Kinezet.adat(p)
    if not k or p.halott or type(resz) ~= 'string' or not LEVEHETO[resz] then return end
    p.egyeb.levett[resz] = not p.egyeb.levett[resz] or nil
    p.mentendo = true
    Kinezet.kuld(p)
end)

-- Ha egy ruhadarabot a játékos játéka nem tud feltenni, a szerver ablakában is látszik
Kapu('rr:naplo', 2000, function(p, szoveg)
    if type(szoveg) == 'string' and #szoveg <= 1500 then print(('[RealRPG] %s kinézete: %s'):format(p.nev, szoveg:gsub('%c', ' '))) end
end)
