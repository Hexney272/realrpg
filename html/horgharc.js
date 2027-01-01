// A fárasztás számai, rajzolás nélkül, hogy külön is kipróbálható legyen.
// Nyomva tartva teker: jön a hal, nő a feszülés. Elengedve csökken a feszülés, a hal távolodik. 100-nál szakad, 0 haladásnál leakad.
(function (g) {
  const NEHEZ = [0, 0.2, 0.45, 0.75, 0.93], hat = (x, a, b) => Math.max(a, Math.min(b, x));
  g.HorgHarc = function (o) {
    const rnd = o.rnd || Math.random, n = NEHEZ[o.r - 1], alap = 24 * (0.85 + rnd() * 0.3), suly = Math.max(1, o.kg);
    const s = { fesz: 0, ut: 20, farad: 0, rant: 0, kov: 1.5 + rnd() * 2, t: 0, vege: null, zsinor: o.zsinor, orso: o.orso };
    s.lep = (dt, teker) => {
      if (s.vege) return s;
      s.t += dt;
      const el = 8 * (s.fesz / 100 - 0.5) ** 2;
      s.farad = Math.min(1, s.farad + dt * 0.11 / (0.6 + 0.012 * Math.min(suly, 120)) / (0.5 + 0.25 * o.r));
      // Időnként kirohan: olyankor el kell engedni
      s.kov -= dt;
      if (s.kov <= 0) { s.rant = o.r > 1 ? 0.35 + 0.12 * o.r : 0; s.kov = (4.2 - 0.5 * o.r) * (0.7 + rnd() * 0.8) * (1 + s.farad * 0.5); }
      s.rant = Math.max(0, s.rant - dt);
      const ero = s.rant > 0 ? 1.45 : 1;
      if (teker) {
        s.fesz += alap * (1 + el * 0.55) * (1 + n * (1 - s.farad * 0.4)) * ero * (1 - o.zsinor / 100 * 0.6) * dt;
        s.ut += (7.6 * (1 + o.orso / 100) * (1 + (1 - el) * 0.8) / (1 + n * 0.7) + s.farad * 5) * dt * (s.rant > 0 ? 0.3 : 1);
      } else {
        s.fesz -= (s.ut <= 20 ? 24 : 42) * dt;
        s.ut -= (4.6 + 3 * n) * (1 - s.farad * 0.5) * ero * dt;
      }
      s.fesz = hat(s.fesz, 0, 100); s.ut = hat(s.ut, 0, 100);
      if (s.ut >= 100) s.vege = 'kifogva'; else if (s.fesz >= 100) s.vege = 'szakadt'; else if (s.ut <= 0) s.vege = 'leakadt';
      return s;
    };
    return s;
  };
  if (typeof module !== 'undefined') module.exports = g.HorgHarc;
})(typeof window !== 'undefined' ? window : globalThis);
