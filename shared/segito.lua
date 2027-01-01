-- Közös segédfüggvények (szerver és kliens)
function penz(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local elo, szam = s:match('^(-?)(%d+)$')
    szam = szam:reverse():gsub('(%d%d%d)', '%1 '):reverse():gsub('^ ', '')
    return elo .. '$' .. szam
end

function kozt(v, a, b) return math.max(a, math.min(b, v)) end

function tav2(x1, y1, x2, y2)
    local dx, dy = x1 - x2, y1 - y2
    return math.sqrt(dx * dx + dy * dy)
end

-- Egész szám a és b között, vagy nil. A klienstől jövő számokra.
function egesz(v, a, b)
    v = tonumber(v)
    if not v or v ~= v or v < a or v > b then return nil end
    return math.floor(v)
end

function munkaSzint(xp)
    local sz, kell = 1, MunkaSzint.lepes
    xp = xp or 0
    while xp >= kell do
        xp, sz, kell = xp - kell, sz + 1, kell + MunkaSzint.lepes
    end
    return sz, xp, kell
end

-- Az összes hely: a valódi Leonida-pontok és a sajátok
function HelyLista()
    local l = {}
    for _, forras in ipairs({ Leonida, Leonida2, Kamion.telephelyek, Horgasz.helyek, Config.sajatHelyek }) do
        for _, h in ipairs(forras) do
            local f = Config.helyFajtak[h[2]]
            if f then
                l[#l + 1] = { id = h[1], fajta = f.fajta, tipus = h[2], x = h[3], y = h[4], nev = h[5], kornyek = h[6], kinalat = f.kinalat, stilus = f.stilus, sugar = f.sugar }
            end
        end
    end
    return l
end
