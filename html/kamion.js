// Fuvarközpont: a truck_logistics panel elrendezése (ikonsáv, tíz lap, kártyák) a RealRPG kinézetével.
// Minden szám a szervertől jön, itt csak a kérések és a kép van. Ikonok: Tabler (MIT).
(() => {
'use strict';
const { e, gomb, kuld, penz, szam, zar, $ } = window.RR;
const IK = {"ceg": "<path d=\"M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0\" /><path d=\"M9 10a3 3 0 1 0 6 0a3 3 0 1 0 -6 0\" /><path d=\"M6.168 18.849a4 4 0 0 1 3.832 -2.849h4a4 4 0 0 1 3.834 2.855\" />", "gyors": "<path d=\"M2 3h1a2 2 0 0 1 2 2v10a2 2 0 0 0 2 2h15\" /><path d=\"M9 9a3 3 0 0 1 3 -3h4a3 3 0 0 1 3 3v2a3 3 0 0 1 -3 3h-4a3 3 0 0 1 -3 -3l0 -2\" /><path d=\"M7 19a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" /><path d=\"M16 19a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" />", "fuvar": "<path d=\"M7 16.5l-5 -3l5 -3l5 3v5.5l-5 3l0 -5.5\" /><path d=\"M2 13.5v5.5l5 3\" /><path d=\"M7 16.545l5 -3.03\" /><path d=\"M17 16.5l-5 -3l5 -3l5 3v5.5l-5 3l0 -5.5\" /><path d=\"M12 19l5 3\" /><path d=\"M17 16.5l5 -3\" /><path d=\"M12 13.5v-5.5l-5 -3l5 -3l5 3v5.5\" /><path d=\"M7 5.03v5.455\" /><path d=\"M12 8l5 -3\" />", "kepesseg": "<path d=\"M12 4v3m-4 -3v6m8 -6v6\" /><path d=\"M12 18.5l-3 1.5l.5 -3.5l-2 -2l3 -.5l1.5 -3l1.5 3l3 .5l-2 2l.5 3.5l-3 -1.5\" />", "szerviz": "<path d=\"M7 10h3v-3l-3.5 -3.5a6 6 0 0 1 8 8l6 6a2 2 0 0 1 -3 3l-6 -6a6 6 0 0 1 -8 -8l3.5 3.5\" />", "bolt": "<path d=\"M4 19a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" /><path d=\"M15 19a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" /><path d=\"M17 17h-11v-14h-2\" /><path d=\"M6 5l14 1l-1 7h-13\" />", "kamion": "<path d=\"M5 17a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" /><path d=\"M15 17a2 2 0 1 0 4 0a2 2 0 1 0 -4 0\" /><path d=\"M5 17h-2v-11a1 1 0 0 1 1 -1h9v12m-4 0h6m4 0h2v-6h-8m0 -5h5l3 5\" />", "ugynok": "<path d=\"M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0\" /><path d=\"M16 19h6\" /><path d=\"M19 16v6\" /><path d=\"M6 21v-2a4 4 0 0 1 4 -4h4\" />", "sofor": "<path d=\"M5 7a4 4 0 1 0 8 0a4 4 0 1 0 -8 0\" /><path d=\"M3 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2\" /><path d=\"M16 3.13a4 4 0 0 1 0 7.75\" /><path d=\"M21 21v-2a4 4 0 0 0 -3 -3.85\" />", "bank": "<path d=\"M3 21l18 0\" /><path d=\"M3 10l18 0\" /><path d=\"M5 6l7 -3l7 3\" /><path d=\"M4 10l0 11\" /><path d=\"M20 10l0 11\" /><path d=\"M8 14l0 3\" /><path d=\"M12 14l0 3\" /><path d=\"M16 14l0 3\" />", "x": "<path d=\"M18 6l-12 12\" /><path d=\"M6 6l12 12\" />", "erme": "<path d=\"M9 14c0 1.657 2.686 3 6 3s6 -1.343 6 -3s-2.686 -3 -6 -3s-6 1.343 -6 3\" /><path d=\"M9 14v4c0 1.656 2.686 3 6 3s6 -1.344 6 -3v-4\" /><path d=\"M3 6c0 1.072 1.144 2.062 3 2.598s4.144 .536 6 0c1.856 -.536 3 -1.526 3 -2.598c0 -1.072 -1.144 -2.062 -3 -2.598s-4.144 -.536 -6 0c-1.856 .536 -3 1.526 -3 2.598\" /><path d=\"M3 6v10c0 .888 .772 1.45 2 2\" /><path d=\"M3 11c0 .888 .772 1.45 2 2\" />", "ut": "<path d=\"M3 19a2 2 0 1 0 4 0a2 2 0 0 0 -4 0\" /><path d=\"M19 7a2 2 0 1 0 0 -4a2 2 0 0 0 0 4\" /><path d=\"M11 19h5.5a3.5 3.5 0 0 0 0 -7h-8a3.5 3.5 0 0 1 0 -7h4.5\" />", "penz": "<path d=\"M9 12a3 3 0 1 0 6 0a3 3 0 0 0 -6 0\" /><path d=\"M3 8a2 2 0 0 1 2 -2h14a2 2 0 0 1 2 2v8a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2l0 -8\" /><path d=\"M18 12h.01\" /><path d=\"M6 12h.01\" />", "csillag": "<path d=\"M4 19l16 0\" /><path d=\"M4 15l4 -6l4 2l4 -5l4 4\" />", "pipa": "<path d=\"M5 12l5 5l10 -10\" />", "doboz": "<path d=\"M12 3l8 4.5l0 9l-8 4.5l-8 -4.5l0 -9l8 -4.5\" /><path d=\"M12 12l8 -4.5\" /><path d=\"M12 12l0 9\" /><path d=\"M12 12l-8 -4.5\" /><path d=\"M16 5.25l-8 4.5\" />", "naptar": "<path d=\"M4 7a2 2 0 0 1 2 -2h12a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-12a2 2 0 0 1 -2 -2v-12\" /><path d=\"M16 3v4\" /><path d=\"M8 3v4\" /><path d=\"M4 11h16\" />", "ora": "<path d=\"M3 12a9 9 0 1 0 18 0a9 9 0 0 0 -18 0\" /><path d=\"M12 7v5l3 3\" />", "figyel": "<path d=\"M12 9v4\" /><path d=\"M10.363 3.591l-8.106 13.534a1.914 1.914 0 0 0 1.636 2.871h16.214a1.914 1.914 0 0 0 1.636 -2.87l-8.106 -13.536a1.914 1.914 0 0 0 -3.274 0\" /><path d=\"M12 16h.01\" />"};
let A = { kocsik: {}, potkocsik: {}, javitas: {}, hitelek: [], sofor: {}, tavolsag: [] }, d = null, ful = 'ceg', pot = null, kerdes = null, nyitva = null, osszeg = '';
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {}));
const JEL = { 1: 'Robbanóanyag', 2: 'Gáz', 3: 'Gyúlékony folyadék', 4: 'Gyúlékony szilárd anyag', 5: 'Mérgező', 6: 'Maró anyag' };
const RESZ = { kaszni: 'Kaszni', motor: 'Motor', valto: 'Váltó', kerek: 'Gumik' };
const LAPOK = [['ceg', 'A céged', 'A fuvarozó céged számai'], ['gyors', 'Gyorsmunkák', 'Nem kell hozzá saját kamion, mindent a központ ad'], ['fuvar', 'Fuvarok', 'Saját kamionnal, jóval több pénzért'],
  ['kepesseg', 'Képességek', ''], ['szerviz', 'Szerviz', ''], ['bolt', 'Kereskedés', 'Vegyél kamiont magadnak és a sofőreidnek'], ['kamion', 'Kamionok', 'Az összes kamionod. Mindegyikhez adhatsz sofőrt.'],
  ['ugynok', 'Munkaerő-közvetítő', 'Vegyél fel sofőröket a cégedhez'], ['sofor', 'Sofőrök', ''], ['bank', 'Bank', '']];
const KEP = {
  veszelyes: ['Veszélyes áru', 'A veszélyes áruhoz képzett sofőr kell. Szintenként egy új árufajtát vihetsz.', (n) => Object.values(JEL)[n - 1]],
  tavolsag: ['Távolság', 'Ettől függ, milyen messzire kapsz fuvart. Az elején legfeljebb 4 km-re.', (n) => (n >= 6 ? 'Bármilyen messzire' : `Fuvarok ${String(A.tavolsag[n] ?? '').replace('.', ',')} km-ig`)],
  ertekes: ['Értékes áru', 'Az értékes rakományt csak bevált fuvarosra bízzák.', (n) => (n === 1 ? 'Megnyílnak az értékes fuvarok' : '') ],
  torekeny: ['Törékeny áru', 'Üveg, elektronika, finom gépek: óvatosan kell vezetni.', (n) => (n === 1 ? 'Megnyílnak a törékeny fuvarok' : '')],
  surgos: ['Pontos szállítás', 'Rövid a határidő, de a fizetség kárpótol érte.', (n) => (n === 1 ? 'Megnyílnak a sürgős fuvarok' : '')],
};
const km = (m) => (m / 1000).toFixed(1).replace('.', ',') + ' km';
const K = (mit, ...a) => kuld(mit, d.hely, ...a);
const ik = (n) => { const x = e('span.ik'); x.innerHTML = `<svg viewBox="0 0 24 24">${IK[n]}</svg>`; return x; };
const foto = (id, o = '') => e('img' + o, { src: `kamion/${id}.webp`, alt: '', draggable: false });
const jel = (n, cim) => e('span.kjel', { title: cim }, e('img', { src: `adr/${n}.png`, alt: cim, draggable: false }));
const jo = (n) => (n > 80 ? 'jo' : n > 40 ? 'kozep' : 'rossz');
const sav = (n, o) => { const x = e('span.ksav.' + o, null, e('i')); x.firstChild.style.width = Math.max(0, Math.min(100, n)) + '%'; return x; };
const kg = (sz, f, o = '', tilt) => e('button.kg' + o, { type: 'button', disabled: !!tilt, on: { click: f } }, sz);
const adat = (i, sz) => e('span.kadat', null, ik(i), sz);
const arc = (nev, o = '') => e('span.karc' + o, null, nev.split(' ').map((x) => x[0]).join('').slice(0, 2));
const kerdez = (cim, szoveg, igen, fn) => { kerdes = { cim, szoveg, igen, fn }; rajzol(); };
const eladar = (k) => Math.floor(A.kocsik[k.tipus].ar * A.eladas * (0.5 + (k.motor + k.kaszni + k.valto + k.kerek) / 800));

// Számkártya: érték, felirat, ikon, és ha kell, sáv alatta
const kartya = (ertek, felirat, ikon, szin, s) => e('div.kk.' + szin, null, e('div', null, e('div', null, e('b', null, ertek), e('span', null, felirat)), ik(ikon)), s != null && sav(s, szin));

function fuvarok(sajat) {
  const mind = l(d.fuvarok).filter((f) => !!f.sajat === sajat), van = Object.keys(A.potkocsik).filter((p) => mind.some((f) => f.pot === p));
  const lista = mind.filter((f) => !pot || f.pot === pot).sort((a, b) => !!a.akadaly - !!b.akadaly || b.dij - a.dij);
  return [
    e('div.kszuro', null, [[null, 'Minden pótkocsi'], ...van.map((p) => [p, A.potkocsik[p].nev])].map(([id, n]) => e('button' + (pot === id ? '.ez' : ''), { type: 'button', on: { click: () => { pot = id; rajzol(); } } }, n))),
    d.most && e('p.kmost', null, `Folyamatban: ${d.most.nev}, ${d.most.cel}. Leadni a /fuvarvege paranccsal tudod.`),
    e('ul.klista', null, lista.map((f) => e('li' + (f.akadaly ? '.tilt' : ''), null, ik(f.akadaly ? 'figyel' : 'pipa'),
      e('div.knev', null, e('b', null, f.nev), e('div', null, adat('ut', `${f.cel}, ${km(f.m)}`), adat('erme', penz(f.dij)), adat('doboz', `${A.potkocsik[f.pot].nev} pótkocsi`), f.kocsi && adat('kamion', A.kocsik[f.kocsi].nev)), f.akadaly && e('p', null, f.akadaly)),
      e('div.kjelek', null, f.veszelyes > 0 && jel(f.veszelyes, JEL[f.veszelyes]), f.torekeny > 0 && jel('torekeny', 'Törékeny'), f.ertekes > 0 && jel('ertekes', 'Értékes'), f.surgos > 0 && jel('surgos', 'Sürgős')),
      kg('Elvállalom', () => K('kamionKezd', f.id), '', !!f.akadaly || !!d.most)))),
    !lista.length && e('p.kures', null, 'Most nincs ilyen fuvar.'),
    e('p.kido', null, adat('ora', 'Percenként jön új fuvar')),
  ];
}
const tudas = (s) => Object.entries(KEP).map(([k, [n]]) => [e('p', null, n), e('ul.kszint', null, [1, 2, 3, 4, 5, 6].map((i) => e('li' + (i <= s[k] ? '.van' : ''))))]);

const LAP = {
  ceg() {
    const c = d.ceg, tele = d.xpIg > d.xpTol ? ((c.xp - d.xpTol) / (d.xpIg - d.xpTol)) * 100 : 100;
    return [e('div.kracs', null,
      kartya(penz(c.penz), 'A cég pénze', 'penz', 'jo'), kartya(penz(c.ossz), 'Összes bevétel', 'erme', 'jo'), kartya(szam(c.fuvar), 'Leszállított fuvar', 'gyors', 'rozsa'), kartya(`${szam(c.km)} km`, 'Megtett út', 'ut', 'rozsa'),
      kartya(`${d.szint}. szint`, `${szam(c.xp)} tapasztalat, a következő ${szam(d.xpIg)}-nál`, 'csillag', 'kozep', tele), kartya(c.pont, 'Képességpont', 'kepesseg', 'kozep'), kartya(l(d.kamionok).length, 'Kamion', 'kamion', 'lila'), kartya(l(d.soforok).length, 'Sofőr', 'sofor', 'lila')),
      e('div.kkepek', null, [['pot_tartaly', 'Tartályos fuvarok', 'tartaly'], ['pot_doboz', 'Dobozos fuvarok', 'doboz'], ['pot_kontener', 'Konténeres fuvarok', 'kontener']].map(([f, n, p]) => e('button', { type: 'button', on: { click: () => { pot = p; lapra('gyors'); } } }, foto(f), e('b', null, n))))];
  },
  gyors: () => fuvarok(false),
  fuvar: () => fuvarok(true),
  kepesseg: () => Object.entries(KEP).map(([k, [n, le, sz]]) => {
    const v = d.ceg[k], ez = nyitva === k;
    return e('section.kkep', null, e('h3', null, n),
      e('div.klepes', null, [1, 2, 3, 4, 5, 6].map((i) => [i > 1 && e('i' + (i <= v ? '.van' : '')), i <= v ? e('span.van', null, ik('pipa')) : e('button', { type: 'button', disabled: i !== v + 1 || !d.ceg.pont, title: i === v + 1 ? 'Fejlesztem' : '', on: { click: () => K('kamionKepesseg', k) } }, i)])),
      e('button.kle', { type: 'button', ariaExpanded: ez, on: { click: () => { nyitva = ez ? null : k; rajzol(); } } }, 'Leírás'),
      ez && e('div.kleiras', null, e('p', null, le), e('ol', null, [1, 2, 3, 4, 5, 6].map((i) => e('li', null, [sz(i), `${i * 3}% plusz díj`].filter(Boolean).join(', '))))));
  }),
  szerviz() {
    const k = l(d.kamionok).find((x) => x.id === d.ceg.aktiv);
    if (!k) return [e('p.kures', null, 'Nincs kiválasztott kamionod. A Kamionok lapon választhatsz.')];
    const kint = d.kint?.id === k.id;
    return [e('div.kszerviz', null, e('div', null, Object.entries(RESZ).map(([r, n]) => {
      const ar = Math.ceil((100 - k[r]) * A.javitas[r]), sz = jo(k[r]);
      return e('button.kk.' + sz, { type: 'button', disabled: kint || ar < 1, on: { click: () => K('kamionJavit', k.id, r) } }, e('div', null, e('div', null, e('b', null, `${Math.round(k[r])} %`), e('span', null, ar < 1 ? `${n}: rendben` : `${n} javítása (${penz(ar)})`)), ik('szerviz')), sav(k[r], sz));
    })), e('div.knagy', null, foto(k.tipus), e('p', null, kint ? 'Kint van. Előbb add le a telephelyen, utána javítható.' : `Üzemanyag: ${Math.round(k.tank)}%`)))];
  },
  bolt: () => [e('div.kracs.harom', null, Object.entries(A.kocsik).sort((a, b) => a[1].ar - b[1].ar).map(([id, k]) => e('div.kauto', null, foto(id),
    e('div.ksor', null, e('span', null, 'Kamion'), e('b', null, k.nev)), e('div.ksor', null, e('span', null, 'Ára'), e('b.ar', null, penz(k.ar))),
    e('div.kmid', null, adat('kamion', 'Nyerges vontató'), adat('naptar', k.ev)),
    kg('Megveszem', () => K('kamionVesz', id), '.szeles', d.ceg.penz < k.ar)))),
    e('p.kido', null, 'A cég számlájáról fizetsz. Pénzt a Bank lapon tehetsz bele.')],
  kamion() {
    const t = l(d.kamionok);
    if (!t.length) return [e('p.kures', null, 'Még nincs kamionod. A Kereskedésben vehetsz.')];
    return [e('ul.klista', null, t.map((k) => {
      const ez = d.ceg.aktiv === k.id, kint = d.kint?.id === k.id, nev = A.kocsik[k.tipus].nev;
      const v = e('select', { ariaLabel: 'Sofőr', disabled: kint, on: { change: (x) => (+x.target.value ? K('soforKamion', +x.target.value, k.id) : K('soforKamion', k.sofor, 0)) } }, e('option', { value: 0, selected: !k.sofor }, 'Nincs sofőrje'), l(d.soforok).map((s) => e('option', { value: s.id, selected: s.id === k.sofor }, s.nev)));
      return e('li' + (ez ? '.ez' : ''), null, foto(k.tipus, '.kkis'), e('div.knev', null, e('b', null, nev, ez && e('em', null, kint ? 'kint van' : 'ezzel mész')), e('div', null, Object.entries(RESZ).map(([r, n]) => e('span.kadat.' + jo(k[r]), null, `${n} ${Math.round(k[r])}%`)))),
        v, ez ? kg('Kiállok vele', () => K('kamionKi'), '', kint || !!d.most) : kg('Ezzel megyek', () => K('kamionAktiv', k.id), '', !!d.most),
        kg('Eladom', () => kerdez('Eladod?', `${nev}, ${penz(eladar(k))} jár érte a cég számlájára.`, 'Eladom', () => K('kamionElad', k.id)), '.piros', kint));
    }))];
  },
  ugynok: () => [e('div.kracs', null, l(d.piac).map((s) => e('div.kember', null, arc(s.nev), e('h3', null, s.nev), e('p', null, `Bére: ${penz(s.ber)} fordulónként`), e('hr'), tudas(s), kg('Felveszem', () => K('soforFelvesz', s.id), '.szeles', d.ceg.penz < s.ber || l(d.soforok).length >= A.sofor.legtobb)))), !l(d.piac).length && e('p.kures', null, 'Most senki nem keres munkát.')],
  sofor() {
    const t = l(d.soforok);
    if (!t.length) return [e('p.kures', null, 'Még nincs sofőröd. A Munkaerő-közvetítőnél vehetsz fel.')];
    return [e('ul.klista', null, t.map((s) => {
      const v = e('select', { ariaLabel: 'Kamion', on: { change: (x) => K('soforKamion', s.id, +x.target.value) } }, e('option', { value: 0 }, 'Nincs kamionja'),
        l(d.kamionok).filter((k) => !k.sofor || k.sofor === s.id).map((k) => e('option', { value: k.id, selected: k.sofor === s.id }, `${A.kocsik[k.tipus].nev} (${k.id}.)`)));
      return e('li', null, arc(s.nev, '.kicsi'), e('div.knev', null, e('b', null, s.nev), e('div', null, adat('erme', `${penz(s.ber)} fordulónként`), adat('kepesseg', Object.entries(KEP).map(([k, [n]]) => `${n} ${s[k]}`).join(', ')))), v,
        kg('Elküldöm', () => kerdez('Elküldöd?', `${s.nev} nem dolgozik tovább a cégednél.`, 'Elküldöm', () => K('soforElkuld', s.id)), '.piros'));
    }))];
  },
  bank() {
    const hitelek = l(d.hitelek), van = hitelek.reduce((n, h) => n + h.osszeg, 0);
    const mezo = e('input', { inputMode: 'numeric', placeholder: 'Összeg', value: osszeg, ariaLabel: 'Összeg', on: { input: (x) => { osszeg = x.target.value = x.target.value.replace(/\D/g, '').slice(0, 9); } } });
    const tedd = (mit) => { if (+osszeg > 0) { K('kamionBank', mit, +osszeg); osszeg = ''; } };
    return [e('div.kracs', null, l(A.hitelek).map(([o, napi], i) => e('button.kk.jo', { type: 'button', disabled: van + o > d.keret, on: { click: () => kerdez('Felveszed a hitelt?', `${penz(o)} jön a cég számlájára, naponta ${penz(napi)} a részlet.`, 'Felveszem', () => K('kamionHitel', i + 1)) } }, e('div', null, e('div', null, e('b', null, penz(o)), e('span', null, `naponta ${penz(napi)}`)), ik('erme'))))),
      e('div.kracs.ketto', null, kartya(penz(d.ceg.penz), 'A cég pénze', 'penz', 'jo'),
        e('div.kk.jo', null, e('div', null, e('div', null, mezo, e('div.kgombok', null, kg('Befizetem', () => tedd('be')), kg('Kiveszem', () => tedd('ki'), '.sima', hitelek.length > 0)), e('span', null, `A saját számládon ${penz(d.bank)}`)), ik('bank')))),
      e('h3.kalcim', null, 'Élő hitelek'),
      hitelek.length ? e('ul.klista', null, hitelek.map((h) => e('li', null, ik('erme'), e('div.knev', null, e('b', null, penz(h.osszeg)), e('div', null, adat('erme', `Hátra van ${penz(h.hatra)}`), adat('naptar', `Naponta ${penz(h.napi)}`))), kg('Visszafizetem', () => K('kamionTorleszt', h.id), '.piros', d.ceg.penz < h.hatra)))) : e('p.kures', null, 'A cégnek nincs tartozása.')];
  },
};
const alcim = { kepesseg: () => `Fejleszd magad a jobb fuvarokért. Elosztható pontod: ${d.ceg.pont}`, szerviz: () => { const k = l(d.kamionok).find((x) => x.id === d.ceg.aktiv); return k ? `${A.kocsik[k.tipus].nev}. Kattints arra, amit javítani szeretnél.` : 'Itt javíttathatod a kamionodat'; },
  sofor: () => `${A.sofor.perc} percenként fordulnak, amíg a szerveren vagy. Kamion nélkül is jár nekik a bér.`, bank: () => `Hitel a cégednek, összesen legfeljebb ${penz(d.keret)}. Amíg tartozol, nem vehetsz ki pénzt.` };

function lapra(id) { ful = id; kerdes = null; rajzol(); }
function rajzol() {
  if (!d) return;
  const t = $('#kamion'), regi = t.querySelector('.klap'), gorget = regi?.dataset.ful === ful ? regi.scrollTop : 0, ir = document.activeElement?.matches?.('#kamion input');
  const [, cim, le] = LAPOK.find((x) => x[0] === ful);
  const lap = e('div.klap', null, LAP[ful]());
  lap.dataset.ful = ful;
  t.replaceChildren(
    e('nav', null, LAPOK.map(([id, n]) => e('button' + (id === ful ? '.ez' : ''), { type: 'button', ariaLabel: n, on: { click: () => lapra(id) } }, ik(id), e('span', null, n), id === 'kepesseg' && d.ceg.pont > 0 && e('i', null, d.ceg.pont))), e('button.kx', { type: 'button', ariaLabel: 'Bezárás', on: { click: () => zar() } }, ik('x'), e('span', null, 'Bezárás'))),
    e('header', null, e('div', null, e('h1', null, cim), e('p', null, alcim[ful]?.() ?? le)), e('div', null, e('b', null, penz(d.ceg.penz)), e('span', null, d.nev))),
    lap,
    ...(kerdes ? [e('div.kkerdes', null, e('div', { role: 'dialog' }, ik('figyel'), e('h2', null, kerdes.cim), e('p', null, kerdes.szoveg), e('div', null, kg('Mégse', () => { kerdes = null; rajzol(); }, '.sima'), kg(kerdes.igen, () => { const f = kerdes.fn; kerdes = null; rajzol(); f(); }, '.piros'))))] : []));
  lap.scrollTop = gorget;
  if (ir) t.querySelector('input')?.focus();
}
window.KamionLap = { adat(x) { A = { ...x, hitelek: l(x.hitelek) }; }, nyit(x) { if (!x.friss) { ful = 'ceg'; pot = null; kerdes = null; } d = x; rajzol(); } };
})();
