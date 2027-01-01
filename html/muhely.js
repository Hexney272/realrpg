// Műhely: bal oldali lap, hogy a kocsi végig látszódjon. Kulcsok és javíttatás a közös lapon.
(() => {
'use strict';
const { e, gomb, kuld, post, penz, jkep, lap, zar, $ } = window.RR;
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {}));
const TA = window.TuningAdat;
const joaat = (s) => { let h = 0; for (const c of s) { h = (h + c.charCodeAt(0)) >>> 0; h = (h + (h << 10)) >>> 0; h = (h ^ (h >>> 6)) >>> 0; } h = (h + (h << 3)) >>> 0; h = (h ^ (h >>> 11)) >>> 0; return (h + (h << 15)) >>> 0; };
const FELULET = { gloss: 'Fényes', metallic: 'Metál', metallic_premium: 'Mélymetál', pearl: 'Gyöngyház', satin_solid: 'Szatén', satin_metallic: 'Szatén metál', matte_solid: 'Matt', matte_metallic: 'Matt metál', metal_brushed: 'Szálcsiszolt fém', metal_chrome: 'Króm', glitter_small_flake: 'Finom pelyhes', glitter_medium_flake: 'Pelyhes', glitter_large_flake: 'Nagy pelyhes', colorshift: 'Színváltó', anodized: 'Eloxált' };
const FENY = { halogen: ['Halogén', '#ffe9b8'], halogen_warm: ['Meleg halogén', '#ffd78a'], halogen_white: ['Fehér halogén', '#fff6e0'], led_white: ['Fehér LED', '#f7fbff'], led_cool_white: ['Hidegfehér LED', '#dcebff'], white: ['Fehér', '#f4f6ff'], blue: ['Kék', '#2f62ff'], cyan: ['Ciánkék', '#35d6ff'], mint: ['Menta', '#6dffc8'], green: ['Zöld', '#35e05a'], lime_green: ['Lime', '#9be32b'], yellow: ['Sárga', '#ffe23d'], gold: ['Arany', '#ffbf3d'], orange: ['Narancs', '#ff8226'], red: ['Piros', '#ff2c33'], hotpink: ['Pink', '#ff2f9b'], pink: ['Rózsaszín', '#ff5fb4'], purple: ['Lila', '#a045ff'], violet: ['Ibolya', '#6d3bff'] };
for (const [c, h] of [['black', 'Fekete'], ['blue', 'Kék'], ['cyan', 'Cián'], ['green', 'Zöld'], ['yellow', 'Sárga'], ['orange', 'Narancs'], ['red', 'Piros'], ['pink', 'Rózsaszín'], ['purple', 'Lila']]) for (const s of ['05', '10', '20', '30', '40', '50', '60', '70']) FENY[`${c}_${s}`] = [`${h}, ${+s}% fényáteresztés`, { black: `rgb(${10 + +s},${12 + +s},${14 + +s})`, blue: '#2c4f8f', cyan: '#2f8ea0', green: '#2f7a48', yellow: '#b39b2c', orange: '#b4662a', red: '#9a2c30', pink: '#b34f86', purple: '#5f3b92' }[c]];
const FOKOZAT = { cmn_statmod_engine: [['1', '1. fokozat', 1], ['2', '2. fokozat', 2], ['3', '3. fokozat', 3], ['4', '4. fokozat', 4]], cmn_statmod_airfilter_: [['01', 'Sport', 1], ['02', 'Verseny', 2], ['03', 'Profi', 3]], cmn_statmod_induction_: [['turbo_1', 'Turbó 1', 1], ['turbo_2', 'Turbó 2', 2], ['turbo_3', 'Turbó 3', 3], ['supercharger_1', 'Kompresszor 1', 1], ['supercharger_2', 'Kompresszor 2', 2], ['supercharger_3', 'Kompresszor 3', 3]] };
const szinNev = (n) => { const s = n.replace(/_/g, ' '); return s[0].toUpperCase() + s.slice(1); };
const SZIN = new Map(TA.szin.flatMap(([cs, sz]) => sz.map(([n, h]) => [n, { nev: szinNev(n), hex: h, cs }])));

// hely száma -> leírás; alkatrész száma -> név, szín, csoport
const KELL = new Set(['rims', 'tyres', 'calipers', 'brakediscs', 'headlights', 'seats', 'steering', 'interior_shifter_head', 'engine'].map(joaat)); // ezek nélkül nem autó
const HELY = new Map(), ALK = new Map();
function felepit(csop) {
  HELY.clear(); ALK.clear();
  for (const [csId, csNev, nezet, vonalak] of l(csop).map(l)) for (const v of l(vonalak).map(l)) {
    const [hely, nev, ar, fajta, elo, nez, tars] = v, x = { hely: joaat(hely), nev, ar, fajta, nez, cs: csId };
    HELY.set(x.hely, x);
    const be = (n, adat) => ALK.set(joaat(n), adat);
    if (fajta === 'szin') { const t = l(tars); if (t.length) { x.tars = joaat(t[0]); TARSAK.add(x.tars); } for (const [n, s] of SZIN) be(elo + n, { ...s, tars: t.length ? joaat(t[1] + n) : 0 }); }
    if (fajta === 'felulet') for (const n in FELULET) be(elo + n, { nev: FELULET[n] });
    if (fajta === 'feny') for (const n in FENY) be(elo + n, { nev: FENY[n][0], hex: FENY[n][1] });
    if (fajta === 'anyag') for (const n of TA.made[tars] ?? []) be(elo + n, { nev: TA.anyag[n][0], hex: TA.anyag[n][1] });
    if (fajta === 'fokozat') for (const [n, h, sz] of FOKOZAT[elo]) be(elo + n, { nev: h, szorzo: sz });
    if (fajta === 'meret') { for (let i = 15; i > 0; i--) be(`${elo}decrease_${String(i).padStart(2, '0')}`, { nev: `−${i}`, sor: -i }); for (let i = 0; i < 18; i++) be(`${elo}increase_${String(i).padStart(2, '0')}`, { nev: i ? `+${i}` : 'Gyári', sor: i }); }
    if (hely === 'livery') for (const f in TA.folia) for (const n of TA.folia[f]) be(`${elo}${f}_${n}`, { nev: SZIN.get(n)?.nev ?? szinNev(n), hex: SZIN.get(n)?.hex, cs: { gloss: 'Fényes fólia', matte: 'Matt fólia', met: 'Metál fólia', chrome: 'Króm fólia', flip: 'Színváltó fólia' }[f] ?? 'Fólia' });
  }
  for (const [cs, h] of TA.felni) h.forEach((x, i) => ALK.set(parseInt(x, 16), { nev: `${cs} ${i + 1}`, cs }));
}

// Amit a játék kínál, de nincs a listánkban: ne maradjon ki. Ha a neve kitalálható, azzal írja ki, különben számmal.
const TIPP = Object.entries({ suspension: 'Futómű', suspensions: 'Futómű', hydraulics: 'Hidraulika', transmission: 'Váltó', gearbox: 'Váltó', brakes: 'Fékek', horn: 'Duda', horns: 'Duda', grille: 'Hűtőrács', grill: 'Hűtőrács', fender: 'Sárvédő', fenders: 'Sárvédők', fender_f: 'Első sárvédők', fender_r: 'Hátsó sárvédők', fender_flares: 'Kerékjárat-szélesítés', armour: 'Páncélzat', armor: 'Páncélzat', roof: 'Tető', doors: 'Ajtók', trunk: 'Csomagtérajtó', boot: 'Csomagtérajtó', tailgate: 'Hátsó ajtó', taillights: 'Hátsó lámpák', foglights: 'Ködlámpák', numberplate: 'Rendszámtábla', plate: 'Rendszámtábla', plate_holder: 'Rendszámtartó', license_plate: 'Rendszámtábla', ornaments: 'Díszek', hood_ornament: 'Motorháztetődísz', dashboard: 'Műszerfal', gauges: 'Műszerek', speakers: 'Hangszórók', underglow: 'Alvázvilágítás', wheel_width: 'Kerékszélesség', wheel_offset: 'Kerék kiállása', wheel_camber: 'Kerékdőlés', ride_height: 'Hasmagasság', ecu: 'Vezérlőelektronika', nitrous: 'Nitró', nitro: 'Nitró', tyre_smoke: 'Gumifüst', tyres_smoke: 'Gumifüst', bullbar: 'Gallytörő', snorkel: 'Snorkel', winch: 'Csörlő', side_steps: 'Fellépők', antenna: 'Antenna', mudflaps: 'Sárfogók' }).map(([n, h]) => [joaat(n), h]);
const TARSAK = new Set(), hexa = (n) => (n >>> 0).toString(16).padStart(8, '0');
function ismeretlen() {
  const x = d.slots.filter(([h]) => !HELY.has(h) && !TARSAK.has(h));
  x.forEach(([h], i) => HELY.set(h, { hely: h, nev: TIPP.find(([t]) => t === h)?.[1] ?? `${i + 1}. egyéb hely`, ar: d.egyeb, fajta: 'resz', nez: 'front34', cs: 'egyeb', uj: true }));
  if (x.length) post('muhelyIsmeretlen', { lista: x.map(([h, mi, o]) => `${hexa(h)} (${l(o).length} db, most ${hexa(mi)})`) });
}
const egyebek = () => [...HELY.values()].filter((x) => x.uj);
let d = null, csop = [], nyitott = null, cs = 'javitas', valasztott = new Map(), javit = false, mos = false, hol = 'bank', dolgozik = false, most = new Map();
const arMi = (x, mi) => Math.round(x.ar * (mi === 0 ? d.leszereles : ALK.get(mi)?.szorzo ?? 1));
const osszeg = () => [...valasztott].reduce((a, [h, mi]) => a + (HELY.get(h) ? arMi(HELY.get(h), mi) : 0), 0) + (javit ? d.javitas : 0) + (mos ? d.mosas : 0);
const slot = (h) => l(d.slots).find((s) => s[0] === h);
const miVan = (h) => valasztott.get(h) ?? most.get(h) ?? 0;
const nevMi = (mi, s) => (mi === 0 ? 'Nincs' : ALK.get(mi)?.nev ?? (s ? `${l(s[2]).indexOf(mi) + 1 || '?'}. változat` : 'Gyári'));
const kam = (a) => post('muhelyKamera', a);

async function probal(x, mi) {
  if (dolgozik || miVan(x.hely) === mi) return;
  const lista = [[x.hely, mi]], t = x.tars && slot(x.tars), tm = mi && ALK.get(mi)?.tars;
  if (t && tm && l(t[2]).includes(tm)) lista.push([x.tars, tm]);
  dolgozik = true;
  const r = await post('muhelyProba', { lista }).then((v) => v?.json?.()).catch(() => null);
  dolgozik = false;
  if (r && r.ok === false) { $('#muhely .mhiba').textContent = `${x.nev}: erre a kocsira ez nem megy fel.`; return; }
  if (most.get(x.hely) === mi) valasztott.delete(x.hely); else valasztott.set(x.hely, mi);
  rajzol();
}

function vonal(x) {
  const s = slot(x.hely), o = l(s[2]), ny = nyitott === x.hely, akt = miVan(x.hely), valt = valasztott.has(x.hely);
  const fej = e('button.mvonal' + (ny ? '.ny' : '') + (valt ? '.valt' : ''), { type: 'button', ariaExpanded: String(ny), on: { click: () => { nyitott = ny ? null : x.hely; if (!ny) kam({ nezet: x.nez }); rajzol(); } } }, e('b', null, x.nev), e('span', null, nevMi(akt, s)), e('em', null, valt ? penz(arMi(x, valasztott.get(x.hely))) : penz(x.ar)));
  if (!ny) return [fej];
  const g = new Map();
  for (const mi of [...new Set(o)]) { const a = ALK.get(mi), k = a?.cs ?? ''; if (!g.has(k)) g.set(k, []); g.get(k).push([mi, a]); }
  const szines = ['szin', 'feny'].includes(x.fajta) || (x.fajta === 'anyag');
  const elem = ([mi, a]) => { const n = a?.nev ?? `${o.indexOf(mi) + 1}. változat`, ez = akt === mi ? '.ez' : '';
    return a?.hex ? e('button.mszin' + ez, { type: 'button', title: n, ariaLabel: n, style: `background:${a.hex}`, on: { click: () => probal(x, mi) } }) : e('button.mresz' + ez, { type: 'button', on: { click: () => probal(x, mi) } }, n, a?.szorzo && e('em', null, penz(arMi(x, mi)))); };
  const csoportok = [...g].map(([nev, t]) => { if (x.fajta === 'meret') t.sort((a, b) => (a[1]?.sor ?? 0) - (b[1]?.sor ?? 0)); return [nev && e('h3', null, nev), e('div' + (szines || t.some(([, a]) => a?.hex) ? '.mszinek' : '.mreszek'), null, t.map(elem))]; });
  const vissza = valt && e('button.mresz', { type: 'button', on: { click: () => probal(x, most.get(x.hely)) } }, 'Vissza a régire');
  const le = !['szin', 'felulet', 'anyag', 'meret'].includes(x.fajta) && !KELL.has(x.hely) && akt !== 0 && e('button.mresz', { type: 'button', on: { click: () => probal(x, 0) } }, 'Leszerelem', e('em', null, penz(arMi(x, 0))));
  return [fej, e('div.mopcio', null, (vissza || le) && e('div.mreszek', null, vissza, le), csoportok)];
}

function rajzol() {
  const t = $('#muhely'), regi = t.querySelector('.mtest'), g = regi?.dataset.hol === cs ? regi.scrollTop : 0;
  const van = [...csop, ['egyeb', 'Egyéb', 'front34', egyebek()]].map(([id, nev, nez, v]) => [id, nev, nez, v.filter((x) => slot(x.hely))]).filter((c) => c[3].length);
  const kapcs = (nev, le, ar, be, fn) => e('button.mkapcs' + (be ? '.be' : ''), { type: 'button', disabled: !ar, ariaPressed: String(be), on: { click: fn } }, e('i'), e('span', null, e('b', null, nev), e('span', null, le)), e('em', null, ar ? penz(ar) : ''));
  const akt = van.find((c) => c[0] === cs);
  const test = e('div.mtest', null, cs === 'javitas' || !akt ? [
    e('div.mep', null, e('b', null, `${d.ep}%`), e('div', null, e('i', { style: `width:${d.ep}%`, className: d.ep < 50 ? 'rossz' : d.ep < 85 ? 'kozepes' : '' }))),
    kapcs('Teljes javítás', d.javitas ? 'Kaszni, motor, gumik, ajtók, üvegek' : 'Nincs mit javítani rajta', d.javitas, javit, () => { javit = !javit; rajzol(); }),
    kapcs('Mosás', 'Kívül-belül', d.mosas, mos, () => { mos = !mos; rajzol(); }),
    !d.tuning && e('p.mmegj', null, 'Papírok nélküli autót csak megjavítunk. Tuningolni a sajátodat hozd, vagy amihez kulcsot kaptál.'),
    d.tuning && !van.length && e('p.mmegj', null, 'Ezen a típuson nem cserélhetők az alkatrészek.')] : akt[3].map(vonal));
  test.dataset.hol = cs;
  const o = osszeg(), db = valasztott.size + javit + mos, fut = hol === 'bank' ? d.bank : d.cash;
  t.replaceChildren(e('header', null, e('div', null, e('h1', null, d.nev), e('p', null, `${d.auto}, ${d.r}`))),
    e('nav', null, [['javitas', 'Javítás', 'front34'], ...van].map(([id, nev, nez]) => e('button' + (id === cs ? '.ez' : ''), { type: 'button', on: { click: () => { cs = id; nyitott = null; kam({ nezet: nez }); rajzol(); } } }, nev, van.find((c) => c[0] === id)?.[3].some((x) => valasztott.has(x.hely)) ? e('i') : null))),
    test,
    e('footer', null, e('p.mhiba', { role: 'alert' }), e('div.mfizet', null, e('div', null, e('b', null, penz(o)), e('span', null, db ? `${db} tétel` : 'Még nem választottál')),
      e('div.mhol', null, [['bank', 'Bank', d.bank], ['cash', 'Készpénz', d.cash]].map(([id, n, v]) => e('button' + (hol === id ? '.ez' : ''), { type: 'button', on: { click: () => { hol = id; rajzol(); } } }, n, e('span', null, penz(v)))))),
      e('div.mgombok', null, gomb('Kilépek', () => zar()), gomb(o > fut ? 'Nincs rá elég pénzed' : 'Megrendelem', () => {
        const lista = [...valasztott]; for (const [h, mi] of valasztott) { const x = HELY.get(h), tm = mi && ALK.get(mi)?.tars; if (x?.tars && tm && slot(x.tars) && l(slot(x.tars)[2]).includes(tm)) lista.push([x.tars, tm]); }
        kuld('muhelyFizet', d.hely, lista, javit, mos, hol);
      }, true, !db || o > fut)), e('p.msugo', null, 'Húzás: forgatás. Görgő: közelítés. Amit nem fizetsz ki, visszakerül.')));
  test.scrollTop = g;
}
window.MuhelyLap = {
  adat(x) { csop = l(x.csoportok).map(l).map(([id, nev, nez, v]) => [id, nev, nez, l(v).map((y) => ({ hely: joaat(l(y)[0]) }))]); felepit(x.csoportok); csop = csop.map(([id, nev, nez, v]) => [id, nev, nez, v.map((y) => HELY.get(y.hely))]); },
  nyit(x) { d = x; d.slots = l(d.slots).map(l); for (const x of egyebek()) HELY.delete(x.hely); ismeretlen(); most = new Map(d.slots.map((s) => [s[0], s[1]])); valasztott = new Map(); nyitott = null; cs = 'javitas'; javit = d.javitas > 0; mos = false; hol = d.bank >= d.javitas ? 'bank' : 'cash'; dolgozik = false; $('#muhely').classList.remove('munka'); rajzol(); },
  lista(x) { lap({ cim: x.nev, alcim: 'Hajts ide a kocsival, vagy hozatom a garázsodból', jobb: [penz(x.bank), 'a számládon'], sorok: l(x.autok).length ? l(x.autok).map((a) => e('div.sor', null, jkep(a.nev), e('div.nev', null, e('b', null, a.nev), e('span', null, a.r), e('span.gserult' + (a.ep < 50 ? '.nagyon' : ''), null, `Állapota ${a.ep}%`)), e('div.ar', null, penz(a.ar)), gomb('Hozatom és javíttatom', () => kuld('muhelyHozat', x.hely, a.r), true, x.bank < a.ar))) : [e('p.kures', null, 'A garázsodban nincs sérült autó. Tuningoláshoz hajts ide vele.')] }); },
  kulcsok(x) {
    const k = l(x.kozel);
    const sorok = l(x.autok).map((a) => e('div', null, e('div.sor', null, jkep(a.nev), e('div.nev', null, e('b', null, a.nev), e('span', null, `${a.r}, ${a.foglalt ? 'lefoglalva az őrsön' : a.kint ? 'kint van' : 'a garázsban'}`)), a.kint && gomb('Hol van?', () => kuld('autoHol', a.r)), k.map((q) => gomb(`Kulcs: ${q.nev}`, () => kuld('kulcsAd', a.r, q.id), true))),
      l(a.kulcsok).length ? e('p.kkul', null, 'Kulcsa van még: ', l(a.kulcsok).map((q) => e('button', { type: 'button', title: 'Visszaveszem', on: { click: () => kuld('kulcsEl', a.r, q.licenc) } }, q.nev, e('i', null, '×')))) : null));
    const kap = l(x.kolcson);
    lap({ cim: 'Kulcsaid', alcim: k.length ? 'A melletted állónak adhatsz pótkulcsot' : 'Pótkulcsot annak adhatsz, aki melletted áll', sorok: [sorok.length ? sorok : e('p.kures', null, 'Még nincs saját autód.'), kap.length ? [e('h2.fcim', null, 'Kölcsönkaptad'), kap.map((a) => e('div.sor', null, jkep(a.nev), e('div.nev', null, e('b', null, a.nev), e('span', null, `${a.r}, gazdája ${a.tulaj}`)), a.kint ? gomb('Hol van?', () => kuld('autoHol', a.r)) : null))] : null].flat(9).filter(Boolean) });
  },
};

// Forgatás húzással, közelítés görgővel, a lapon kívül
let huz = null;
const nyitva = () => $('#muhely').classList.contains('be');
addEventListener('mousedown', (x) => { if (nyitva() && !x.target.closest('#muhely')) huz = [x.clientX, x.clientY]; });
addEventListener('mousemove', (x) => { if (!huz) return; const dx = x.clientX - huz[0], dy = x.clientY - huz[1]; if (Math.abs(dx) + Math.abs(dy) < 4) return; huz = [x.clientX, x.clientY]; kam({ x: dx * 0.35, y: dy * 0.2 }); });
addEventListener('mouseup', () => { huz = null; });
addEventListener('wheel', (x) => { if (nyitva() && !x.target.closest('#muhely')) kam({ zoom: x.deltaY > 0 ? 1 : -1 }); }, { passive: true });
addEventListener('message', ({ data: x }) => {
  if (x?.r === 'muhelyAdat') window.MuhelyLap.adat(x);
  if (x?.r === 'muhelyMunka') { $('#muhely').classList.add('munka'); $('#muhely').append(e('div.mfut', null, e('b', null, 'Dolgoznak rajta'), e('div', null, e('i', { style: `animation-duration:${x.ido}ms` })))); }
});
})();
