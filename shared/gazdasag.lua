-- A szerver gazdasága egy helyen.
-- Mihez van igazítva (egy aktív óra keresete, dollárban):
--   kezdő munka 1400-1700, haladó fuvarozó 2000-2500, saját kamion 2500-3400
--   rendőr, mentő 1600-3100 rang szerint
--   alvilág 2000-4000 tisztára mosva, de kockázattal: annál többet ér, minél több rendőr van szolgálatban
-- Egy olcsó autó 2-3 óra, egy közepes 12-18 óra, egy sportautó 40-70 óra, egy szuperautó 100 óra körül van.
Gazdasag = {
    szorzo = 1.0,           -- minden törvényes fizetés szorzója. Esemény hétvégére például 1.25
    szorzoIllegal = 1.0,    -- ugyanez a fekete pénzre
    afkPerc = 10,           -- aki ennyi ideje nem mozdult, annak nem jár fizetés, segély és a sofőrjei sem hoznak
    -- Gépjárműadó: játékban töltött óránként a kocsik vételárának ekkora része. Ez tartja kordában a felhalmozott pénzt.
    adoResz = 0.0015,
    -- Boltrablás zsákmányának szorzója a szolgálatban lévő rendőrök száma szerint: 0, 1, 2, 3, 4 vagy több
    rendorSzorzo = { 0.6, 0.9, 1.1, 1.3, 1.5 },
}
