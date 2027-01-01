// RealRPG felület: lapok, bejelentkezés, üzenetek. A HUD a hud.js-ben, az inventory az inventory.js-ben, a készítő a karakter.js-ben van.
(() => {
'use strict';
const $ = (s, h = document) => h.querySelector(s);
let targyak = {}, autok = [], penzem = { cash: 0, bank: 0 };
const szam = (n) => Math.round(n).toLocaleString('hu-HU');
const penz = (n) => '$' + szam(n);
const kuld = (mit, ...adat) => post('kuld', { mit, adat });
const post = (hova, d) => fetch('https://' + (window.GetParentResourceName ? GetParentResourceName() : 'realrpg') + '/' + hova, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(d ?? {}) }).catch(() => {});

// e('div.nev', {title:'x', on:{click}}, gyerekek...): a szöveg mindig szövegként kerül be, sosem HTML-ként
function e(mi, tul, ...gy) {
  const [t, ...o] = mi.split('.'), x = document.createElement(t || 'div');
  if (o.length) x.className = o.join(' ');
  for (const k in tul ?? {}) k === 'on' ? Object.entries(tul.on).forEach(([n, f]) => x.addEventListener(n, f)) : k in x && k !== 'style' ? (x[k] = tul[k]) : x.setAttribute(k, tul[k]);
  x.append(...gy.flat(9).filter((g) => g != null && g !== false).map((g) => (g instanceof Node ? g : String(g))));
  return x;
}
const kep = (n) => e('img', { src: `kepek/${n}.png`, alt: '', draggable: false });
const JKEPEK = new Set('airtug akane aleutian allander alvinov1 ambulance animus apc aphid arcturus asterope2 astron avarus baller2 bandito banshee benson biff bison bison1800 bison3800 bison900 blast blista2 bobcatxl bogan boxville brigade buccaneer buffalo bulldozer burrito caddy caracara4x4 carbonizzare carbonrs cavalcade3 chavosxs cheetah2 chino cliffhanger cometretro contender coquette coquette2 crawler cruiser cypher devanity deviant dominator dominatorbuggy dorado dubsta dump elegy emerus emperor enduro erode esskey feroci forklift fr36 furia furrowtc2350 futo ganado gauntlet4 granger granger3600lx gresleyxt greta grouse growler guardiantx2 hauler hellion hermes hustler infernus2 intruder iota italirsx journey jubilee jugular kamacho landstalker2 lasso lectro lombike lowline mambagt manana manchez marshall mb210 mesa metromule montagne montagnexl moocher mule neon nightblade2 nimbe outlaw packer paragon parkland penumbra penumbraff phantom3 phoenix picador pmp700 primo ragno raiden rancher rebel reblagts reclaimer rentalbus riata ridgway ripley rubble ruiner rumpo sanchez sandkingxt schafters schutzen scorcher sfb1000 shifter shuttle slamvan sovereign107 speedo spritz stallion stanier stanierg2 stockade sugoi sultan sungrazer tailgater2 tempesta thrax toros transgressor trotter tulip vamos vectre verus vitello vivanite vstr walton wastelander woodland xls yosemite yosemite1500 yougaxl zorrusso'.split(' '));
const jkep = (nev) => { const n = String(nev).toLowerCase().replace(/[^a-z0-9]/g, ''); return JKEPEK.has(n) ? e('img.jkep', { src: `jarmu/${n}.webp`, alt: '', draggable: false }) : e('span.jkep'); };
const gomb = (sz, f, fo, tilt) => e('button.g' + (fo ? '.fo' : ''), { type: 'button', disabled: !!tilt, on: { click: f } }, sz);

let nyitott = null, helyId = null;
const TARTO = { reg: '#reg', kamion: '#kamion', admin: '#admin', tablet: '#tablet', muhely: '#muhely', horgasz: '#horgasz', kincs: '#kincs' };
function nyit(l) { if ((l === 'kamion' || l === 'admin' || l === 'tablet' || l === 'horgasz') && nyitott === l) return; zar(false); nyitott = l; if (l !== 'taska') $(TARTO[l] ?? '#lap').classList.add('be'); }
function zar(szol = true) {
  for (const i of ['lap', 'reg', 'kamion', 'admin', 'tablet', 'muhely', 'horgasz', 'kincs']) $('#' + i).classList.remove('be');
  window.Inventory?.zar();
  if (szol && nyitott) post('zar');
  nyitott = null;
}
addEventListener('keydown', (k) => {
  if (!nyitott || nyitott === 'reg' || nyitott === 'taska') return; // az inventory maga figyeli
  if (k.key === 'Escape') { k.preventDefault(); zar(); }
});

// Közös lap ----------------------------------------------------------------------------------------------------------
function lap({ cim, alcim, jobb, fulek, sorok, gombok }) {
  const regi = $('#lap .sorok')?.scrollTop ?? 0;
  $('#lap').replaceChildren(
    e('header', null, e('div', null, e('h1', null, cim), alcim && e('p', null, alcim)), jobb && e('div.jobb', null, e('b', null, jobb[0]), e('span', null, jobb[1]))),
    ...(fulek ? [fulek] : []),
    e('div.sorok', null, sorok),
    e('footer', null, e('span.esc', null, 'ESC: bezárás'), gombok ?? [], gomb('Bezárás', () => zar())),
  );
  $('#lap .sorok').scrollTop = regi;
}
const penzJobb = () => [penz(penzem.cash), `készpénz, a számládon ${penz(penzem.bank)}`];

// Bolt: kosár mennyiségekkel, egy fizetés
let bolt = null;
function boltLap() {
  let ossz = 0;
  const sorok = bolt.aruk.map((a, i) => {
    const t = targyak[a.n], db = bolt.kosar[i + 1] ?? 0;
    ossz += db * a.ar;
    const all = (d) => { const u = Math.max(0, Math.min(t.tolteny ? 200 : 20, db + d * (t.tolteny ? 10 : 1))); if (u) bolt.kosar[i + 1] = u; else delete bolt.kosar[i + 1]; boltLap(); };
    return e('div.sor', null, kep(a.n), e('div.nev', null, e('b', null, t.nev), e('span', null, hatas(t))), e('div.ar', null, penz(a.ar)),
      e('div.db', null, e('button', { type: 'button', ariaLabel: 'Kevesebb', on: { click: () => all(-1) } }, '−'), e('b', null, db), e('button', { type: 'button', ariaLabel: 'Több', on: { click: () => all(1) } }, '+')));
  });
  const fiz = (hol) => kuld('vesz', bolt.hely, bolt.kosar, hol);
  lap({ cim: bolt.nev, alcim: ossz ? `A kosárban: ${penz(ossz)}` : 'Tedd kosárba, amit szeretnél', jobb: penzJobb(), sorok,
    gombok: [gomb('Kártyával', () => fiz('bank'), false, !ossz || ossz > penzem.bank), gomb(ossz ? `Fizetek, ${penz(ossz)}` : 'Fizetek', () => fiz('cash'), true, !ossz || ossz > penzem.cash)] });
}
function hatas(t) {
  const l = [];
  if (t.eszik) l.push(`éhség +${t.eszik}`);
  if (t.iszik) l.push(`szomj +${t.iszik}`);
  if (t.gyogyit) l.push(`élet +${t.gyogyit}`);
  if (t.javit) l.push('megjavít egy autót');
  if (t.tankol) l.push(`${t.tankol} liter benzin`);
  if (t.loszer) l.push(`ebbe való: ${targyak[t.loszer].nev.toLowerCase()}`);
  l.push(`${(t.suly / 1000).toFixed(t.suly < 100 ? 2 : 1).replace('.', ',')} kg`);
  return l.join(', ');
}

// Bank
let bank = null;
function bankLap() {
  const mezo = (nev, felirat, hely) => e('input', { name: nev, inputMode: 'numeric', placeholder: hely, ariaLabel: felirat, on: { input: (x) => { x.target.value = x.target.value.replace(/\D/g, '').slice(0, 9); } } });
  const osszeg = mezo('osszeg', 'Összeg', '0'), utal = mezo('utal', 'Utalandó összeg', '0'), kinek = mezo('kinek', 'Címzett', '12');
  const tedd = (mit) => { const n = +osszeg.value; if (n > 0) kuld('bankMuvelet', bank.hely, mit, n); };
  lap({ cim: bank.nev, alcim: `${bank.tulaj}, ${bank.szamla}`, jobb: [penz(penzem.bank), 'a számládon'],
    sorok: [
      e('div.sor', null, e('div.nev', null, e('b', null, 'Nálad lévő készpénz')), e('div.ar', null, penz(penzem.cash))),
      e('div.sor.mezo', null, e('label', null, 'Összeg', osszeg), gomb('Mindet be', () => penzem.cash > 0 && kuld('bankMuvelet', bank.hely, 'be', penzem.cash)), gomb('Berakom', () => tedd('be')), gomb('Kiveszem', () => tedd('ki'), true)),
      e('div.sor.mezo', null, e('label', null, 'Utalás: a játékos száma', kinek), e('label', null, 'Összeg', utal), gomb('Utalok', () => +utal.value > 0 && +kinek.value > 0 && kuld('bankMuvelet', bank.hely, 'utal', +utal.value, +kinek.value))),
    ] });
}

// Autókereskedés
let keresk = null;
function autoLap() {
  const f = autok[keresk.ful] ?? { lista: [] };
  const fulek = e('div.fulek', null, autok.map((a, i) => e('button' + (i === keresk.ful ? '.ez' : ''), { type: 'button', on: { click: () => { keresk.ful = i; autoLap(); $('#lap .sorok').scrollTop = 0; } } }, a.fajta)));
  lap({ cim: keresk.nev, alcim: 'Azonnal elviheted, a papírokat mi intézzük', jobb: [penz(penzem.bank), `a számládon, készpénzed ${penz(penzem.cash)}`], fulek,
    sorok: f.lista.map((a) => {
      const hol = penzem.bank >= a.ar ? 'bank' : penzem.cash >= a.ar ? 'cash' : null;
      return e('div.sor' + (hol ? '' : '.tilt'), null, jkep(a.nev), e('div.nev', null, e('b', null, a.nev), e('span', null, hol === 'cash' ? 'készpénzből' : hol ? 'a számládról' : `még ${penz(a.ar - Math.max(penzem.bank, penzem.cash))} hiányzik`)), e('div.ar', null, penz(a.ar)),
        gomb('Megveszem', () => kuld('autovesz', keresk.hely, a.modell, hol), true, !hol));
    }) });
}

// Garázs
let garazs = null;
function garazsLap() {
  lap({ cim: garazs.nev, alcim: garazs.autok.length ? 'Beállításhoz hajts ide az autóval' : 'Még nincs autód. Az autókereskedést a térképen találod.', gombok: garazs.autok.length ? gomb('Kulcsok', () => kuld('kulcsok')) : null,
    sorok: garazs.autok.map((a) => e('div.sor', null,
      jkep(a.nev),
      e('div.nev', null, e('b', null, a.nev), e('span', null, `${a.r}, tank ${a.tank}%${a.foglalt ? ', lefoglalta a rendőrség' : a.kint ? ', kint van valahol' : ''}`), a.ep < 98 && e('span.gserult' + (a.ep < 50 ? '.nagyon' : ''), null, `Sérült, állapota ${a.ep}%`)),
      garazs.elad === a.r ? [e('span', null, `${penz(a.ar)} jár érte.`), gomb('Mégse', () => { garazs.elad = null; garazsLap(); }), gomb('Eladom', () => kuld('garazsElad', garazs.hely, a.r), true)]
        : a.foglalt ? e('span', null, 'Az őrsön váltható ki') : [a.kint && gomb('Hol van?', () => kuld('autoHol', a.r)), !a.kint && gomb('Eladás', () => { garazs.elad = a.r; garazsLap(); }), gomb(a.kint ? `Vontatás, ${penz(garazs.vontatas)}` : 'Kiállok vele', () => kuld('garazsKi', garazs.hely, a.r), !a.kint)])) });
}

// Munkaközvetítő
let mk = null;
function munkaLap() {
  const leg = Math.max(...mk.munkak.map((m) => m.szint));
  lap({ cim: mk.nev, alcim: mk.most ? `Most dolgozol. Eddig kerestél: ${penz(mk.kereset ?? 0)}` : 'Minden megálló után ott helyben fizetnek',
    sorok: mk.munkak.map((m) => {
      const tilt = m.kellSzint > leg;
      return e('div.sor' + (tilt ? '.tilt' : ''), null,
        e('div.nev', null, e('b', null, m.nev), e('span', null, m.leiras), e('div.xp', { title: `${m.xp} / ${m.kell}` }, e('i', { style: `width:${(m.xp / m.kell) * 100}%` }))),
        e('span', null, tilt ? `${m.kellSzint}. szinttől` : `${m.szint}. szint`),
        mk.most === m.id ? gomb('Leadom', () => { kuld('munkaVege'); zar(); }) : gomb('Elvállalom', () => kuld('munkaKezd', mk.hely, m.id), true, tilt || !!mk.most));
    }) });
}

const LAP = {
  bolt(d) { bolt = { ...d, kosar: {} }; boltLap(); },
  bank(d) { penzem = { cash: d.cash, bank: d.bank }; bank = d; bankLap(); },
  autok(d) { keresk = { ...d, ful: 0 }; autoLap(); },
  garazs(d) { garazs = { ...d, autok: d.autok ?? [] }; garazsLap(); },
  munka(d) { mk = d; munkaLap(); },
  kamion(d) { window.KamionLap.nyit(d); },
  admin(d) { window.AdminLap.nyit(d); },
  muhely(d) { window.MuhelyLap.nyit(d); }, muhelylista(d) { window.MuhelyLap.lista(d); }, kulcsok(d) { window.MuhelyLap.kulcsok(d); },
  horgasz(d) { window.HorgaszLap.nyit(d); }, halpiac(d) { window.HorgaszLap.piac(d); }, kincs(d) { window.HorgaszLap.kincs(d); },
  ...Object.fromEntries(['tablet', 'szolgalat', 'segely', 'motozas', 'szef', 'noveny', 'asztal', 'vevo', 'csempesz', 'mosoda'].map((n) => [n, (d) => window.FrakcioLap[n](d)])),
};
window.RR = { jkep,  kep, e, gomb, kuld, post, penz, szam, zar, lap, be: (s, x) => be(s, x), targy: (n) => targyak[n] ?? { nev: n }, $ };
const FRISS = { bolt: boltLap, autok: autoLap };

// Igazolvány ---------------------------------------------------------------------------------------------------------------
function kartya(m) {
  const x = e('div.kartya', null, e('div.fent', null, 'Leonida', e('span', null, 'Személyi igazolvány')),
    e('div.lent', null, e('div.kep'), e('dl', null, [['Név', m.nev], ['Született', m.szul?.replaceAll('-', '. ').concat(m.szul ? '.' : '')], ['Nem', { ferfi: 'férfi', no: 'nő' }[m.nem]], ['Szám', m.szam]].map(([a, b]) => e('div', null, e('dt', null, a), e('dd', null, b || ''))))));
  x.querySelector('.kep').innerHTML = '<svg viewBox="0 0 118 132"><path d="M59 14c17 0 27 12 27 30 0 11-4 20-9 26v9c0 5 3 7 8 9 16 6 27 12 29 44H4c2-32 13-38 29-44 5-2 8-4 8-9v-9c-5-6-9-15-9-26 0-18 10-30 27-30z"/></svg>';
  return x;
}

// Bejelentkezés
const urlap = $('#reg form');
let nem = null;
const adat = () => {
  const f = urlap.elements, k = (v, n) => v.trim().padStart(n, '0');
  return { nev: f.nev.value.replace(/\s+/g, ' ').trim(), szul: f.ev.value && f.ho.value && f.nap.value ? `${k(f.ev.value, 4)}-${k(f.ho.value, 2)}-${k(f.nap.value, 2)}` : '', nem };
};
const elo = () => $('#elo').replaceChildren(kartya({ ...adat(), szam: '' }));
const hiba = (m, sz) => { $(`#reg ${m === 'nev' ? 'label em' : `[data-m="${m}"]`}`).textContent = sz; };
urlap.addEventListener('input', (x) => {
  if (['ev', 'ho', 'nap'].includes(x.target.name)) {
    x.target.value = x.target.value.replace(/\D/g, '');
    if (x.target.value.length === x.target.maxLength && x.target.name !== 'nap') urlap.elements[x.target.name === 'ev' ? 'ho' : 'nap'].focus();
    hiba('szul', '');
  } else hiba('nev', '');
  elo();
});
urlap.querySelectorAll('[data-nem]').forEach((b) => b.addEventListener('click', () => { nem = b.dataset.nem; hiba('nem', ''); urlap.querySelectorAll('[data-nem]').forEach((c) => c.classList.toggle('ez', c === b)); elo(); }));
urlap.addEventListener('submit', (x) => { x.preventDefault(); kuld('regisztral', adat()); });

// Üzenetek a kliens Lua kódtól -------------------------------------------------------------------------------------------------
let igTimer, csikTimer;
const be = (s, van) => $(s).classList.toggle('be', van);
const R = {
  targyak(d) { targyak = d.targyak; Inventory.beallit({ targyak }); },
  adat(d) { autok = d.autok; Inventory.beallit({ hely: d.hely, max: d.max, kuld, bezaras: () => { nyitott = null; post('zar'); } }); },
  nyit(d) {
    nyit(d.lap);
    if (d.lap === 'taska') { window.RI_CIM = d.adat.foldCim; Inventory.nyit(d.adat); } else if (d.lap === 'reg') { elo(); urlap.elements.nev.focus(); } else { helyId = d.adat.hely; LAP[d.lap]?.(d.adat); }
  },
  zar() { zar(false); },
  penz(d) { penzem = { cash: d.cash, bank: d.bank }; FRISS[nyitott]?.(); },
  taska(d) { Inventory.taska(d.taska, d.suly); },
  fold(d) { window.RI_CIM = d.cim; Inventory.fold(d.fold); },
  kozel(d) { Inventory.kozel(d.kozel); window.RI_CIM = d.cim; Inventory.fold(d.fold); },
  oltozek(d) { Inventory.oltozek(d.wear); },
  gyors(d) { Inventory.gyors(d.gyors, d.n); },
  kezben(d) { Inventory.kezben(d.kezben); },
  csere(d) { Inventory.csere(d); },
  kk(d) { window.Karakter(d); },
  kerdes(d) {
    be('#kerdes', !!d.szoveg);
    if (!d.szoveg) return;
    $('#kerdes p').textContent = d.szoveg;
    $('#kerdes').dataset.mit = d.mit;
    [d.igen, d.nem].forEach((k, i) => { document.querySelectorAll('#kerdes kbd')[i].textContent = k; });
  },
  vette() { if (nyitott === 'bolt') { bolt.kosar = {}; boltLap(); } },
  regHiba(d) { hiba(d.mezo, d.szoveg); },
  uzen(d) {
    const p = e('p' + (d.fajta === 'hiba' ? '.hiba' : ''), null, d.szoveg), u = $('#uzenetek');
    u.append(p); while (u.children.length > 5) u.firstChild.remove();
    setTimeout(() => { p.classList.add('el'); setTimeout(() => p.remove(), 350); }, 4500 + d.szoveg.length * 45);
  },
  jel(d) {
    const x = e('div', null, e('span', null, targyak[d.n]?.nev ?? d.n), e('b' + (d.db < 0 ? '.le' : ''), null, (d.db > 0 ? '+' : '−') + Math.abs(d.db)), kep(d.n));
    $('#jelek').append(x); setTimeout(() => x.remove(), 2600);
  },
  tipp(d) { be('#tipp', !!d.szoveg); if (d.szoveg) { $('#tipp kbd').textContent = d.gomb; $('#tipp span').textContent = d.szoveg; } },
  csik(d) {
    clearTimeout(csikTimer); be('#csik', !!d.ido);
    if (!d.ido) return;
    $('#csik span').textContent = d.szoveg; $('#csik em').textContent = d.megse ? `${d.megse}: abbahagyom` : '';
    $('#csik i').animate([{ transform: 'scaleX(0)' }, { transform: 'scaleX(1)' }], { duration: d.ido, fill: 'forwards' });
    csikTimer = setTimeout(() => be('#csik', false), d.ido);
  },
  igazolvany(d) { clearTimeout(igTimer); $('#igazolvany').replaceChildren(kartya(d.m)); be('#igazolvany', true); igTimer = setTimeout(() => be('#igazolvany', false), 8000); },
  munka(d) {
    be('#munka', !!d.munka); clearInterval(R.mora);
    if (!d.munka) return;
    $('#m-cim').textContent = d.munka.cim;
    if (d.munka.db) { $('#m-hol').textContent = `${d.munka.hol}/${d.munka.db}`; return; }
    $('#m-hol').textContent = d.munka.felirat;
    if (!d.munka.ido) return;
    const vege = Date.now() + d.munka.ido * 1000, ir = () => { const m = Math.max(0, Math.ceil((vege - Date.now()) / 1000)); $('#m-hol').textContent = m ? `${d.munka.felirat}, ${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')}` : `${d.munka.felirat}, késésben`; };
    ir(); R.mora = setInterval(ir, 500);
  },
  adminAdat(d) { window.AdminLap.adat({ ...d, targyak, autok }); },
  kozlemeny(d) { clearTimeout(R.kozl); $('#kozlemeny').replaceChildren(e('h2', null, 'Közlemény'), e('p', null, d.szoveg)); be('#kozlemeny', true); R.kozl = setTimeout(() => be('#kozlemeny', false), 7000 + d.szoveg.length * 60); },
  adminAllapot(d) { window.AdminLap.allapot(d); },
  adminSav(d) { be('#adminsav', !!d.cim); if (d.cim) $('#adminsav').replaceChildren(e('b', null, d.cim), ...l(d.gombok).map(([g, sz]) => e('span', null, e('kbd', null, g), sz))); },
  kamionAdat(d) { window.KamionLap.adat(d); },
  irany(d) { $('#m-tav').textContent = d.tav >= 1000 ? `${(d.tav / 1000).toFixed(1).replace('.', ',')} km` : `${d.tav} m`; $('#nyil svg').style.rotate = d.fok + 'deg'; },
  halal(d) {
    clearInterval(R.ora); be('#halal', !!d.mp);
    if (!d.mp) return;
    const vege = Date.now() + d.mp * 1000, ir = () => { const m = Math.max(0, Math.ceil((vege - Date.now()) / 1000)); $('#h-ido').textContent = !m ? 'Úton a klinikára' : d.mento ? `A mentők megkapták a jelzést. Legkésőbb ${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')} múlva klinikára kerülsz` : `${m} másodperc múlva a klinikán térsz magadhoz`;
      if (d.mento) { const f = d.felad - (d.mp - m); $('#h-ar').textContent = f > 0 ? `${f} másodperc múlva dönthetsz úgy, hogy nem vársz tovább` : `[${d.gomb}] Nem várok, irány a klinika (${penz(d.ar)})`; } };
    $('#h-ar').textContent = `Az ellátás ára ${penz(d.ar)}`; ir(); R.ora = setInterval(ir, 250);
  },
};
document.querySelectorAll('#kerdes button').forEach((b) => b.addEventListener('click', () => { kuld($('#kerdes').dataset.mit, b.dataset.v === '1'); be('#kerdes', false); }));
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {})); // üres Lua tábla: {} vagy []
addEventListener('message', ({ data: d }) => { if (d && typeof d.r === 'string' && Object.hasOwn(R, d.r) && typeof R[d.r] === 'function') R[d.r](d); });
const meret = () => { $('#ui').style.zoom = innerHeight / 1080; }; // a méretek 1080 soros képernyőre valók
addEventListener('resize', meret); meret();
})();
