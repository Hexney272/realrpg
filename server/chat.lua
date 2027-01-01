-- RP-chat. Amit simán beírsz, azt a közelben állók hallják.
local function kuld(p, tav, szin, szoveg)
    local l = Kozelben(p, tav)
    l[#l + 1] = p
    for _, q in ipairs(l) do TriggerClientEvent('chat:addMessage', q.id, { color = szin, args = { szoveg } }) end
end

local function tiszta(s)
    s = tostring(s or ''):gsub('[%c]', ' '):gsub('%^%d', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    return #s > 0 and #s <= 300 and s or nil
end

AddEventHandler('chatMessage', function(id, _, szoveg)
    CancelEvent()
    local p, s = Jatekos[tonumber(id)], tiszta(szoveg)
    if not p or not s then return end
    if p.halott then return Uzen(p, 'Eszméletlen vagy.', 'hiba') end
    kuld(p, Config.chat.kozel, { 241, 243, 242 }, ('%s: %s'):format(p.nev, s))
end)

local function parancs(nev, tav, szin, minta, halottis)
    RegisterCommand(nev, function(id, args)
        local p, s = Jatekos[id], tiszta(table.concat(args, ' '))
        if not p then return end
        if not s then return Uzen(p, ('Így használd: /%s szöveg'):format(nev), 'hiba') end
        if p.halott and not halottis then return Uzen(p, 'Eszméletlen vagy.', 'hiba') end
        kuld(p, tav, szin, type(minta) == 'function' and minta(p.nev, s) or minta:format(p.nev, s))
    end, false)
end

parancs('me', Config.chat.kozel, { 214, 160, 230 }, '* %s %s', true)
parancs('do', Config.chat.kozel, { 130, 190, 240 }, function(nev, s) return ('* %s (%s)'):format(s, nev) end, true)
parancs('s', Config.chat.kialt, { 255, 225, 140 }, '%s kiált: %s!')
parancs('w', Config.chat.suttog, { 170, 176, 178 }, '%s suttog: %s')
parancs('b', Config.chat.kozel, { 150, 156, 158 }, '(( %s: %s ))', true)

-- A jármű öve: automatikus /me
Kapu('rr:ov', 1200, function(p, be)
    kuld(p, 12.0, { 214, 160, 230 }, ('* %s %s'):format(p.nev, be and 'bekapcsolja a biztonsági övét' or 'kicsatolja a biztonsági övét'))
end)
