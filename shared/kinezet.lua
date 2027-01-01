-- XEL framework (https://github.com/xel-framework/xel). Copyright (c) the XEL authors. LGPL-3.0-or-later: see LICENSE.
-- What a look is, for both sides. A look is kept as {part = hash}: face is the head, the other parts
-- are those of looks.luau. Nothing in it is trusted before Pieces.checked has read it.

-- A RealRPG-hez Lua 5.4-re és VI:MP-re átírta: Hexney (2026-12-30).

Pieces = {}

local function masolat(t) local u = {} for k, v in pairs(t) do u[k] = v end return u end

-- The tabs of the screen, and what each has. `none`: it can be left out.
Pieces.tabs = {
	{ id = "face", icon = "face", focus = "face", parts = { "face" } },
	{ id = "colors", icon = "skin", focus = "face", parts = { "skin", "haircolor", "browscolor" } },
	{ id = "body", icon = "body", focus = "body", light = true, parts = { "weight", "muscle", "shoulders", "chest", "lift", "belly", "arms", "forearms", "hips", "butt", "thighs", "calves" } },
	{ id = "tattoos", icon = "tattoo", focus = "body", light = true, short = true, parts = { "tattooneck", "tattooleft", "tattooright", "tattoohandl", "tattoohandr", "tattoochest", "tattooback", "tattoolegl", "tattoolegr" } },
	{ id = "outfit", icon = "outfit", focus = "body", parts = { "top", "jacket", "dress", "legs", "shoes" } },
	{ id = "extras", icon = "extras", focus = "face", short = true, parts = { "hat", "glasses", "mask", "neck", "watch", "nails", "toenails" } },
}
-- Where a part is on somebody: how far they turn for it to be seen, in degrees.
Pieces.side = { tattooback = 180, tattooleft = -65, tattoohandl = -65, tattooright = 65, tattoohandr = 65, tattoolegl = -20, tattoolegr = 20 }
function Pieces.sideOf(sex, part, hash)
	return Pieces.side[part] and (Looks[sex].sides[hash or ""] or Pieces.side[part])
end
-- Worn instead of their clothes while the body and tattoos are chosen, so that these can be seen.
local LIGHT = {
	m = { legs = "8303b5e0", shoes = "a7fbf1d5" },
	f = { top = "056aadfa", legs = "3aa10747", shoes = "56e9bac8" },
}
-- Jackets that take the place of a one-piece: worn together, nothing is left of it. One or the other.
local ALONE = { ["2a91a8d5"] = true, ["1d4a0e4a"] = true, ["2b98aae7"] = true, ["72a6b902"] = true, ["47656280"] = true, ["8e427039"] = true }
-- What is bought in a clothes shop.
Pieces.garments = { "top", "jacket", "dress", "legs", "shoes", "gloves", "hat", "glasses", "mask", "neck", "piercing", "watch", "bracelet", "ring" }
-- Seen on the hands, not on the head.
Pieces.low = { watch = true, bracelet = true, ring = true, nails = true, toenails = true }
Pieces.kind = { skin = "tones", haircolor = "tones", browscolor = "tones", beardcolor = "tones", weight = "steps", muscle = "steps" }
-- A part of the body made bigger or smaller by itself. Without one it is as weight and muscle make it.
local SHAPES = { "shoulders", "chest", "lift", "belly", "arms", "forearms", "hips", "butt", "thighs", "calves" }
for _, part in ipairs(SHAPES) do
	Pieces.kind[part] = "steps"
end
local OPTIONAL = { jacket = true, dress = true, gloves = true, hat = true, glasses = true, mask = true, neck = true, piercing = true, watch = true, bracelet = true, ring = true, nails = true, toenails = true, hair = true, beard = true, lips = true, liner = true, shadow = true, blush = true }
for _, part in ipairs(SHAPES) do
	OPTIONAL[part] = true
end
local NEEDED = { "haircolor", "brows", "browscolor", "top", "legs", "shoes" }

-- Az emberen kívül minden elhagyható: akkor az marad, ami az emberen eleve van
function Pieces.optional(part)
	return part ~= 'face'
end

-- A choice is a hash, {hash, colour to show}, or a style: the hashes of its colours in one text.
local function hash_of(option)
	return type(option) == "table" and option[1] or option:sub(1, 8)
end
Pieces.hash = hash_of

-- sex -> part -> hash -> true, és sex -> modell -> igaz
local known, people = {}, {}
for sex, one in pairs(Looks) do
	known[sex], people[sex] = {}, {}
	for _, e in ipairs(Emberek[sex]) do people[sex][e[1]] = true end
	for part, list in pairs(one.parts) do
		known[sex][part] = {}
		for _, option in ipairs(list) do
			for hash in (type(option) == "table" and option[1] or option):gmatch("%x+") do known[sex][part][hash] = true end
		end
	end
end

-- A face értéke: 'modell#sorszám'. A sorszám csak azt mondja meg, hogy ugyanannak a típusnak melyik arca.
function Pieces.ember(face)
	return type(face) == 'string' and #face < 90 and face:match('^([%w_]+)#%d+$') or nil
end
function Pieces.ismert(sex, look)
	local e = type(look) == 'table' and Pieces.ember(look.face)
	return e ~= nil and e ~= false and people[sex][e] == true
end
function Pieces.first(sex)
	return { face = Emberek[sex][math.random(math.min(20, #Emberek[sex]))][1] .. '#1' }
end

-- Csak az marad benne, ami létezik. last: amit most választott; ha kettő nem hordható együtt, az marad.
function Pieces.checked(sex, look, _, last)
	local out = {}
	if type(look) ~= 'table' then return Pieces.first(sex) end
	out.face = Pieces.ismert(sex, look) and look.face or Pieces.first(sex).face
	for part, list in pairs(known[sex]) do
		if type(look[part]) == 'string' and list[look[part]] then out[part] = look[part] end
	end
	if out.dress and ALONE[out.jacket or ""] then out[last == "dress" and "jacket" or "dress"] = nil end
	return out
end

-- Amit az emberre rá kell adni: { { azonosító, stílus, rész } }
function Pieces.list(sex, look)
	local out = {}
	for part, hash in pairs(look) do
		if part ~= 'face' and not (look.dress and (part == 'top' or part == 'legs')) then
			out[#out + 1] = { hash, Looks[sex].states[hash], part }
		end
	end
	table.sort(out, function(a, b) return a[3] < b[3] end)
	return out
end

-- The choices of these parts, for the page. A message to a page has a limit (32 KiB), so they go in
-- several: {part = text}, one choice after the other with "|" between. A choice is its hashes, then
-- ";colour" or ";;tag"; nothing for one nobody may choose, so that the others keep their picture.
local FULL = 24000
function Pieces.stock(sex, parts, drop)
	local out, now, size = {}, {}, 0
	for _, part in ipairs(parts) do
		local list = Looks[sex].parts[part]
		local texts = {}
		if part == "face" then
			for _, e in ipairs(Emberek[sex]) do texts[#texts + 1] = e[1] .. ";;" .. e[3] .. ";" .. e[2] end
		end
		for _, option in ipairs(list or {}) do
			local hash = hash_of(option)
			if drop and drop[hash] then
				table.insert(texts, "")
			elseif type(option) ~= "table" then
				table.insert(texts, option)
			elseif part == "face" then
				table.insert(texts, ('%s;;%s'):format(hash, option[8]))
			else
				table.insert(texts, ('%s;%s'):format(hash, option[2]))
			end
		end
		local text = table.concat(texts, "|")
		if size > 0 and size + #text > FULL then
			table.insert(out, now)
			now, size = {}, 0
		end
		if #texts > 0 then
			now[part] = text
			size = size + #text + 24
		end
	end
	if size > 0 then
		table.insert(out, now)
	end
	return out
end

-- RealRPG --------------------------------------------------------------------------------------------------

KinezetSzoveg = {
		colors = 'Színek',
		title = "Új karakter", ready = "Belépés a városba", keep = "Ez az arc marad", old = "A multiplayer kliensed verziója még nem tud arcot készíteni.",
		leave = "Kilépés", pay = "Fizetés: {price}", bought = "Ruházat", poor = "Nincs elég pénzed.", saved = "Ez vagy te.", failed = "Nem sikerült. Próbáld újra egy pillanat múlva.", command = "Megnyitja egy játékos karakterképernyőjét",
		face = "Ember", skin = "Bőr", hair = "Haj", haircolor = "Hajszín", brows = "Szemöldök", browscolor = "Szemöldökszín", beard = "Szakáll", beardcolor = "Szakállszín",
		makeup = "Smink", lips = "Ajak", liner = "Szemceruza", shadow = "Szemhéjfesték", blush = "Pirosító", body = "Test", weight = "Testsúly", muscle = "Izomzat", shoulders = "Vállak", chest = "Mellkas", lift = "Mell magassága", belly = "Has", arms = "Karok", forearms = "Alkarok", hips = "Csípő", butt = "Fenék", thighs = "Combok", calves = "Vádlik",
		tattoos = "Tetkók", tattooneck = "Nyak", tattooleft = "Bal kar", tattooright = "Jobb kar", tattoohandl = "Bal kézfej", tattoohandr = "Jobb kézfej", tattoochest = "Mellkas", tattooback = "Hát", tattoolegl = "Bal láb", tattoolegr = "Jobb láb",
		outfit = "Ruházat", top = "Felső", jacket = "Kabát", dress = "Egyberuha", legs = "Nadrág", shoes = "Cipő", gloves = "Kesztyű",
		extras = "Extrák", hat = "Sapka", glasses = "Szemüveg", mask = "Maszk", neck = "Nyaklánc", piercing = "Piercing", watch = "Óra", bracelet = "Karkötő", ring = "Gyűrű", nails = "Körmök", toenails = "Lábkörmök",
		page = {
			title = "Új karakter", done = "Kész", choose = "Válassz", random_this = "Véletlen: {what}",
			all = "Mind", none = "Nincs", undo = "Vissza", random = "Véletlen", before = "Előtte", turn = "Forgatás", zoom = "Nagyítás", drag = "Húzás", wheel = "Görgő",
			shaping = "Készül a kinézet", coloring = "Felkerül a szín", step = "{n} / {max}", variant = "Színváltozat", natural = "Természetes", less = "Kevesebb", more = "Több", tag_napi = "Hétköznapi", tag_utcai = "Utcai", tag_elegans = "Elegáns", tag_ejszaka = "Éjszakai", tag_strand = "Strandos", tag_sport = "Sportos", tag_videk = "Vidéki", tag_idos = "Idősebb",
			other_face = "Másik arc", prev = "Előző", next = "Következő",
		},
	}

Pieces.LIGHT = LIGHT

-- Ami levehető, és ahogy az inventory öltözékében látszik
Pieces.oltozek = { 'hat', 'glasses', 'mask', 'neck', 'top', 'jacket', 'dress', 'watch', 'legs', 'shoes' }

-- A levett nadrág helyére rövidnadrág kerül, nőknél a felső helyére is egy könnyű darab: meztelen nem marad senki
Pieces.csere = { m = { legs = Looks.m.shorts }, f = { legs = LIGHT.f.legs, top = LIGHT.f.top } }

local SAJAT = { top = true, jacket = true, dress = true, legs = true, shoes = true, hat = true, glasses = true, neck = true, watch = true, mask = true, skin = true, haircolor = true, browscolor = true }
-- Melyik lapon mi van. `csak`: ezek a részek (bolt), vagy nil: minden.
function Pieces.lapok(sex, csak)
	local tabs, names, sheets = {}, {}, Sheets[sex] or {}
	for _, tab in ipairs(Pieces.tabs) do
		local parts = {}
		for _, part in ipairs((not tab.only or tab.only == sex) and tab.parts or {}) do
			if (part == 'face' or Looks[sex].parts[part]) and (not csak or csak[part]) then
				names[#names + 1] = part
				parts[#parts + 1] = {
					id = part, label = KinezetSzoveg[part], kind = part == 'face' and 'people' or Pieces.kind[part] or 'tiles', none = Pieces.optional(part), own = SAJAT[part] and 'Saját' or nil,
					focus = Pieces.low[part] and 'body' or nil, side = Pieces.side[part], price = csak and csak[part] or nil, sheet = sheets[part],
				}
			end
		end
		if #parts > 0 then
			tabs[#tabs + 1] = { id = tab.id, label = KinezetSzoveg[tab.id], icon = tab.icon, focus = tab.focus, light = tab.light, short = tab.short, parts = parts }
		end
	end
	return tabs, names
end
