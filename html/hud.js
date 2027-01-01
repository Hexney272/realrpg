// RealCity HUD: a lap. A játékoldal (client.lua) csak a változásokat küldi, itt csak rajzolunk.
(() => {
'use strict';
const $ = (i) => document.getElementById(i), root = document.documentElement;
const NS = 'http://www.w3.org/2000/svg';
const kozt = (v, a, b) => Math.max(a, Math.min(b, v));
const rejt = (e, be) => e.classList.toggle('hidden', be);
let penznem = { elol: '$', premium: 'RP' }, mph = false, modul = {};
let szin = { health: '#ff5c8f', armor: '#8fb4ff', hunger: '#ffa14e', thirst: '#3fd6c6', stamina: '#f5c451', voice: '#3fd6c6' };

// Állapotok ----------------------------------------------------------------------------------------
function allapot(nev, ertek) {
  const e = document.querySelector(`[data-stat="${nev}"]`), p = kozt(Math.round(ertek ?? 0), 0, 100), keves = p <= 20 && nev !== 'armor';
  e.style.setProperty('--p', p);
  e.style.setProperty('--c', keves ? 'var(--red)' : szin[nev]);
  e.classList.toggle('keves', keves);
  if ($('st-' + nev)) $('st-' + nev).textContent = p;
  if (nev === 'armor') e.querySelectorAll('.reszek i').forEach((r, i) => { const t = kozt(p / 20 - i, 0, 1); r.style.setProperty('--t', t); r.classList.toggle('van', t > 0); });
}

// Pénz ---------------------------------------------------------------------------------------------
const szam = (n) => Math.round(Number(n) || 0).toLocaleString('hu-HU');
const penz = (n, k) => (k === 'rc' ? `${szam(n)} ${penznem.premium}` : `${penznem.elol}${szam(n)}`);
function felugrik(k, d) {
  const e = $('pop-' + k);
  if (!d || !e) return;
  e.textContent = (d > 0 ? '+' : '-') + penz(Math.abs(d), k);
  e.className = 'pop ' + (d > 0 ? 'fel' : 'le');
  e.getAnimations().forEach((a) => a.cancel());
  e.animate([{ opacity: 0, transform: 'translateX(14px)' }, { opacity: 1, transform: 'none', offset: 0.12 }, { opacity: 1, transform: 'none', offset: 0.8 }, { opacity: 0, transform: 'none' }], { duration: 2200, easing: 'ease-out' });
}

// Óra ----------------------------------------------------------------------------------------------
const KX = 130, KY = 122, KEZD = -125, IVE = 250; // fok, 0 = felül
const FAJTA = { car: [260, 20], boat: [120, 20], pedal: [60, 10] };
const pont = (fok, r) => [KX + r * Math.sin((fok * Math.PI) / 180), KY - r * Math.cos((fok * Math.PI) / 180)];
const ut = (a, b, r) => { const [x, y] = pont(a, r), [u, v] = pont(b, r); return `M${x} ${y}A${r} ${r} 0 ${Math.abs(b - a) > 180 ? 1 : 0} ${b > a ? 1 : 0} ${u} ${v}`; };
const s = (t, a, tx) => { const e = document.createElementNS(NS, t); for (const k in a) e.setAttribute(k, a[k]); if (tx != null) e.textContent = tx; return e; };
let ora = null;
function epit(fajta) {
  const [max, lep] = FAJTA[fajta] ?? FAJTA.car, g = $('ora'), feliratok = [];
  g.replaceChildren();
  const d = s('defs', {}), rg = s('radialGradient', { id: 'sotet' });
  rg.append(s('stop', { offset: 0, 'stop-color': '#1d0c26', 'stop-opacity': 0.72 }), s('stop', { offset: 0.72, 'stop-color': '#1d0c26', 'stop-opacity': 0.5 }), s('stop', { offset: 1, 'stop-color': '#1d0c26', 'stop-opacity': 0 }));
  d.append(rg); g.append(d, s('circle', { class: 'hatter', cx: KX, cy: KY, r: 118 }));
  const iv = (a, b, r, w) => {
    const u = ut(a, b, r), l = [s('path', { d: u, class: 'alap', 'stroke-width': w })];
    // Fény: két szélesebb, halvány vonal a színes alatt (olcsóbb, mint az elmosás)
    for (const [sz, o] of [[w * 3.6, 'iv feny'], [w * 2.8, 'iv feny'], [w * 2.1, 'iv feny'], [w * 1.5, 'iv feny'], [w, 'iv']]) l.push(s('path', { d: u, class: o, 'stroke-width': sz, pathLength: 100, 'stroke-dasharray': '100 200', 'stroke-dashoffset': 100 }));
    g.append(...l);
    return l.slice(1);
  };
  const fo = iv(KEZD, KEZD + IVE, 90, 8), uzem = iv(-122, -32, 111, 4), kar = iv(122, 32, 111, 4);
  for (let v = 0; v <= max; v += lep / 2) {
    const f = KEZD + (v / max) * IVE, nagy = v % lep === 0, [a, b] = pont(f, nagy ? 96 : 94), [c, e] = pont(f, nagy ? 84 : 87);
    g.append(s('line', { x1: a, y1: b, x2: c, y2: e, class: nagy ? '' : 'kis' }));
    if (nagy) { const [x, y] = pont(f, 71); const t = s('text', { x, y }, v); g.append(t); feliratok.push([v, t]); }
  }
  ora = { fajta, max, fo, uzem, kar, feliratok };
}
const tolt = (l, p, k) => l.forEach((e) => { e.style.strokeDashoffset = 100 - kozt(p, 0, 100); if (k !== undefined) e.style.setProperty('--k', k); });
function lampak(hova, l) {
  hova.replaceChildren(...l.filter(Boolean).map(([n, a]) => { const e = document.createElement('span'); e.textContent = n; if (a) e.className = a; return e; }));
}
const allas = (p, gond, baj) => (p <= baj ? 'baj' : p <= gond ? 'gond' : 'jo');

function jarmu(d) {
  const repul = d.inVehicle && d.kind === 'air';
  rejt($('vehicle'), !d.inVehicle || repul); rejt($('flight'), !repul);
  if (!d.inVehicle) return;
  const l = [
    d.fuel === false ? null : ['Tank', allas(d.fuel, 25, 10)],
    d.kind === 'pedal' ? null : ['Motor', d.engine === false ? '' : d.body <= 20 ? 'baj' : d.body <= 45 ? 'gond' : 'jo'],
    d.van ? ['Öv', d.belt ? 'jo' : 'baj'] : null,
    d.light == null || d.light === 'nincs' ? null : ['Fény', d.light === 'ki' ? '' : 'jo'],
  ];
  if (repul) return muszerfal(d, l);
  const f = FAJTA[d.kind] ? d.kind : 'car';
  if (ora?.fajta !== f) epit(f);
  const sz = d.speed;
  $('veh-speed').textContent = d.speed;
  tolt(ora.fo, d.rpm === false ? (sz / ora.max) * 100 : d.rpm, sz / ora.max > 0.8 ? 'var(--red)' : 'url(#naplemente)');
  for (const [n, t] of ora.feliratok) t.classList.toggle('el', n <= sz);
  const vanT = d.fuel !== false, vanK = d.kind !== 'pedal';
  for (const [be, iv, ik] of [[vanT, ora.uzem, '.kut'], [vanK, ora.kar, '.kocsi']]) { iv.concat(iv[0].previousSibling).forEach((e) => { e.style.display = be ? '' : 'none'; }); document.querySelector(ik).style.display = be ? '' : 'none'; }
  if (vanT) tolt(ora.uzem, d.fuel, d.fuel <= 10 ? 'var(--red)' : d.fuel <= 25 ? '#ff9a2e' : 'var(--muszer)');
  if (vanK) tolt(ora.kar, d.body, d.body <= 20 ? 'var(--red)' : d.body <= 45 ? '#ff9a2e' : 'var(--feher)');
  rejt($('veh-gear'), d.gear === false);
  $('veh-gear').textContent = d.gear === 0 ? 'N' : d.gear < 0 ? 'R' : d.gear;
  lampak($('lampak'), l);
}

// Repülő: két skála és műhorizont ---------------------------------------------------------------------
const lapos = (c) => { const x = c.getContext('2d'); x.setTransform(1, 0, 0, 1, 0, 0); x.clearRect(0, 0, c.width, c.height); return x; };
const muszer = () => getComputedStyle(root).getPropertyValue('--muszer').trim() || '#e8bc37';
function skala(doboz, ertek, lep, px, jobbra) { // px: ennyi képpont egy egység
  const c = doboz.querySelector('canvas'), x = lapos(c), k = c.height / 2, W = c.width;
  x.fillStyle = 'rgba(12,14,15,.62)'; x.beginPath(); x.roundRect(0, 0, W, c.height, 6); x.fill();
  x.save(); x.beginPath(); x.rect(0, 4, W, c.height - 8); x.clip();
  x.strokeStyle = x.fillStyle = '#f1f3f2'; x.font = '500 30px Barlow'; x.textBaseline = 'middle'; x.textAlign = jobbra ? 'left' : 'right';
  const kis = lep / 5, ab = Math.ceil(k / px / kis) + 1, alap = Math.round(ertek / kis);
  for (let i = alap - ab; i <= alap + ab; i++) {
    const v = i * kis, y = k - (v - ertek) * px, nagy = i % 5 === 0;
    if (v < 0 && !jobbra) continue;
    x.lineWidth = nagy ? 4 : 2; x.globalAlpha = nagy ? 1 : 0.6;
    x.beginPath(); if (jobbra) { x.moveTo(6, y); x.lineTo(nagy ? 34 : 24, y); } else { x.moveTo(W - 6, y); x.lineTo(W - (nagy ? 34 : 24), y); } x.stroke();
    if (nagy && Math.abs(y - k) > 34) x.fillText(Math.round(v), jobbra ? 44 : W - 44, y);
  }
  x.restore(); x.globalAlpha = 1;
  x.fillStyle = '#1d0c26'; x.fillRect(jobbra ? 30 : 0, k - 27, W - 30, 54);
  x.fillStyle = x.strokeStyle = muszer(); x.lineWidth = 5;
  x.beginPath(); x.moveTo(jobbra ? 0 : W, k); x.lineTo(jobbra ? 30 : W - 30, k); x.stroke();
  x.font = '600 42px Barlow'; x.textAlign = jobbra ? 'left' : 'right'; x.textBaseline = 'middle';
  x.fillText(Math.round(ertek), jobbra ? 42 : W - 42, k + 2);
}
function horizont(boles, dol) {
  const c = $('horizont'), x = lapos(c), R = c.width / 2, F = 7; // F: képpont fokonként
  x.save(); x.beginPath(); x.arc(R, R, R - 16, 0, 7); x.clip();
  x.translate(R, R); x.rotate((-dol * Math.PI) / 180); x.translate(0, boles * F);
  x.fillStyle = '#3f8fb5'; x.fillRect(-900, -1800, 1800, 1800); x.fillStyle = '#4a3a26'; x.fillRect(-900, 0, 1800, 1800);
  x.strokeStyle = x.fillStyle = '#f1f3f2'; x.lineWidth = 4; x.beginPath(); x.moveTo(-400, 0); x.lineTo(400, 0); x.stroke();
  x.font = '500 25px Barlow'; x.textBaseline = 'middle'; x.lineWidth = 3;
  for (let f = -90; f <= 90; f += 5) {
    if (!f || Math.abs(f - boles) > 22) continue;
    const y = -f * F, w = f % 10 ? 34 : 62;
    x.beginPath(); x.moveTo(-w, y); x.lineTo(w, y); x.stroke();
    if (f % 10 === 0) { x.textAlign = 'right'; x.fillText(Math.abs(f), -w - 10, y); x.textAlign = 'left'; x.fillText(Math.abs(f), w + 10, y); }
  }
  x.restore();
  x.save(); x.translate(R, R); x.strokeStyle = 'rgba(12,14,15,.8)'; x.lineWidth = 16; x.beginPath(); x.arc(0, 0, R - 9, 0, 7); x.stroke();
  x.strokeStyle = '#f1f3f2';
  for (const f of [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]) { x.save(); x.rotate((f * Math.PI) / 180); x.lineWidth = f % 30 ? 3 : 6; x.beginPath(); x.moveTo(0, -R + 18); x.lineTo(0, -R + (f % 30 ? 32 : 38)); x.stroke(); x.restore(); }
  x.fillStyle = x.strokeStyle = muszer();
  x.save(); x.rotate((-dol * Math.PI) / 180); x.beginPath(); x.moveTo(0, -R + 42); x.lineTo(-11, -R + 62); x.lineTo(11, -R + 62); x.fill(); x.restore();
  x.lineWidth = 8; x.lineJoin = 'round'; x.beginPath(); x.moveTo(-105, 0); x.lineTo(-42, 0); x.lineTo(0, 24); x.lineTo(42, 0); x.lineTo(105, 0); x.stroke();
  x.restore();
}
function muszerfal(d, l) {
  skala($('sk-seb'), d.speed, 50, 2.1, false);
  skala($('sk-mag'), d.alt ?? 0, 50, 2.1, true);
  $('horizont').style.display = d.pitch === false ? 'none' : '';
  if (d.pitch !== false) horizont(d.pitch, d.roll);
  rejt($('agl'), d.agl === false); $('agl-v').textContent = d.agl === false ? '' : d.agl;
  $('irany').textContent = `${d.head ?? 0}°`;
  lampak($('lampak2'), l);
}

// Üzenetek -------------------------------------------------------------------------------------------
let rcRegi = null;
const KEZEL = {
  init(d) {
    for (const k in d.theme ?? {}) root.style.setProperty('--' + k, d.theme[k]);
    szin = { ...szin, ...d.statSzin }; modul = d.modules ?? {}; mph = d.speedUnit === 'mph'; penznem = { ...penznem, ...d.currency };
    if (d.logo) { $('logo1').textContent = d.logo[0] ?? ''; $('logo2').textContent = d.logo[1] ?? ''; }
    if (d.logoSzin) root.style.setProperty('--logo', d.logoSzin);
    const H = { statusBal: '--status-bal', statusLent: '--status-lent', penzFent: '--penz-fent', penzJobb: '--penz-jobb', jarmuJobb: '--jarmu-jobb', jarmuLent: '--jarmu-lent' };
    for (const k in H) if (d.hely?.[k] != null) root.style.setProperty(H[k], d.hely[k] + 'px');
    for (const [i, m] of [['server', 'server'], ['money', 'money'], ['status', 'status']]) rejt($(i), modul[m] === false);
    rejt($('beszed'), !modul.voice); $('beszed').style.setProperty('--c', szin.voice);
    $('veh-unit').textContent = mph ? 'mph' : 'km/h'; $('sk-seb').firstElementChild.textContent = mph ? 'mph' : 'km/h';
  },
  visibility(d) { $('hud').classList.toggle('hidden', !d.visible); },
  status(d) { for (const k of ['health', 'hunger', 'thirst', 'stamina']) allapot(k, d[k]); },
  voice(d) { $('beszed').classList.toggle('szol', !!d.talking); },
  job(d) {
    rejt($('job'), !d.nev); $('job-nev').textContent = d.nev ?? ''; $('job-rang').textContent = d.rang ?? '';
    rejt($('job-rang'), !d.rang); rejt($('job-ki'), d.szolgal !== false);
  },
  money(d) { for (const k of ['cash', 'bank']) $('money-' + k).textContent = penz(d[k], k); },
  pop(d) { felugrik(d.acc, d.delta); },
  server(d) { $('srv-players').textContent = d.players ?? 0; rejt($('srv-per'), d.maxPlayers == null); $('srv-max').textContent = d.maxPlayers ?? ''; $('srv-id').textContent = d.serverId ?? ''; },
  level(d) {
    rejt($('szint'), !d.van); rejt($('sor-rc'), d.rc == null);
    if (d.rc != null) { if (rcRegi != null) felugrik('rc', d.rc - rcRegi); rcRegi = d.rc; $('money-rc').textContent = penz(d.rc, 'rc'); }
    if (d.van) { $('lvl-num').textContent = d.level; $('lvl-xp').textContent = `${szam(d.xp)} / ${szam(d.xpNext)} XP`; $('lvl-bar').style.width = `${d.xpNext > 0 ? kozt((d.xp / d.xpNext) * 100, 0, 100) : 0}%`; }
  },
  vehicle: jarmu,
};
addEventListener('message', ({ data: d }) => { if (Object.hasOwn(KEZEL, d?.action)) KEZEL[d.action](d); });
const meret = () => { $('hud').style.zoom = innerHeight / 1080; }; // a méretek 1080 soros képernyőre valók
addEventListener('resize', meret); meret();
})();
