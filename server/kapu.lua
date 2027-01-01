-- Minden, amit a játékos játéka kér, ezen a kapun jön be: csak belépett játékostól, és nem sűrűbben a megadottnál.
Jatekos = {}  -- szerver id -> játékos

-- Amit megbilincselve nem lehet
local KOTVE = {}
for n in ([[mozgat eldob felvesz torol hasznal gyorsHasznal atad csereKer csereValasz bolt vesz bank bankMuvelet autok autovesz garazs garazsKi garazsElad zaras tankol
    munkak munkaKezd munkaKesz stilus kamion kamionKezd szolgalat oltozek taroloNyit horgKezd horgasz horgVesz horgAtad horgCsonak halpiac halElad horgKincs]]):gmatch('%S+') do KOTVE['rr:' .. n] = true end

-- Tárgyak, amiket a táskából használva külön dolog történik: név -> fn(p)
Hasznalat = {}

function Kapu(nev, szunet, fn)
    RegisterNetEvent(nev, function(...)
        local p = Jatekos[source]
        if not p or (p.bilincs and KOTVE[nev]) then return end
        local most = GetGameTimer()
        if (p.kapu[nev] or -1e9) + szunet > most then return end
        p.kapu[nev] = most
        fn(p, ...)
    end)
end

function Uzen(p, szoveg, fajta) TriggerClientEvent('rr:uzen', p.id, szoveg, fajta) end

-- A közelben álló játékosok, magát kivéve
function Kozelben(p, tav)
    local hol, l = GetEntityCoords(GetPlayerPed(p.id)), {}
    local vodor = GetPlayerRoutingBucket(p.id)
    for id, q in pairs(Jatekos) do
        if q ~= p and GetPlayerRoutingBucket(id) == vodor and #(GetEntityCoords(GetPlayerPed(id)) - hol) <= tav then l[#l + 1] = q end
    end
    return l
end

-- A hely, ha a játékos ott áll és az adott fajta. A magasság a térképes helyeknél nem ismert.
function Ottvan(p, id, fajta)
    local h = type(id) == 'string' and HelyId[id]
    if not h or p.halott then return nil end
    if fajta and h.fajta ~= fajta and not (fajta == 'bolt' and h.kinalat) then return nil end
    local c = GetEntityCoords(GetPlayerPed(p.id))
    if tav2(c.x, c.y, h.x, h.y) > (h.z and (h.sugar and 15.0 or Config.sugar) or h.sugar or Config.sugarTerkep) + 4.0 then return nil end
    return h
end
