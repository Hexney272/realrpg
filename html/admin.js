// Admin menü. Csak kéréseket küld: hogy szabad-e, azt a szerver dönti el.
(() => {
'use strict';
const { jkep, e, gomb, kuld, penz, zar, $ } = window.RR;
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {}));
let A = { helyek: [], fajtak: {}, nevek: [], targyak: {}, autok: [] }, d = null, ful = 'jatekosok', kivel = null, all = {}, biztos = null;
const keres = { jatekosok: '', jarmuvek: '', helyek: '', targy: '' }, ertek = { osszeg: '', db: '1', indok: '', nap: '3', kozl: '', ora: '', rang: '1' };
let naploFul = 'admin';
const FULEK = [['jatekosok', 'Játékosok'], ['magam', 'Magam'], ['jarmuvek', 'Járművek'], ['helyek', 'Helyek'], ['szerver', 'Szerver'], ['tiltasok', 'Kitiltottak'], ['gazdasag', 'Gazdaság'], ['naplo', 'Napló']];
const IDOK = [['06:30', 'Hajnal'], ['12:00', 'Dél'], ['19:30', 'Naplemente'], ['23:30', 'Éjszaka']];
const IDOJ = [['am_sunny', 'Napos'], ['am_clear', 'Derült'], ['am_clouds', 'Felhős'], ['am_overcast', 'Borult'], ['am_fog', 'Köd'], ['am_drizzle', 'Szitálás'], ['am_rain', 'Eső'], ['am_thunder_storm', 'Vihar'], ['am_hurricane', 'Hurrikán']];
const T = (mit, ...a) => kuld('adminTedd', mit, ...a);
const esZar = (mit, ...a) => { zar(); T(mit, ...a); };
const sima = (s) => String(s).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
const talal = (mi, mit) => sima(mi).includes(sima(mit).trim());
const datum = (t) => new Date(t * 1000).toLocaleString('hu-HU', { month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' });

// Beviteli mező, ami frissítéskor is megtartja, amit beleírtak
const mezo = (hol, kulcs, tul = {}, valt) => e('input', { value: hol[kulcs], spellcheck: false, ...tul, on: { input: (x) => { if (tul.inputMode === 'numeric') x.target.value = x.target.value.replace(/\D/g, '').slice(0, 9); hol[kulcs] = x.target.value; valt?.(); } } });
// Kereső: gépelés közben csak a lista rajzolódik újra
function kereso(kulcs, hely, lista) {
  const t = e('div.alista'), ir = () => t.replaceChildren(...lista(keres[kulcs]));
  ir();
  return [e('div.akeres', null, mezo(keres, kulcs, { placeholder: hely, ariaLabel: hely }, ir)), t];
}
const ketszer = (kulcs, felirat, fn) => (biztos === kulcs ? gomb('Biztosan?', () => { biztos = null; fn(); }, true) : gomb(felirat, () => { biztos = kulcs; rajzol(); }));
const doboz = (cim, ...gy) => e('section.adoboz', null, e('h2', null, cim), ...gy);
const gombok = (...g) => e('div.agombok', null, ...g);

function jatekos(j) {
  const magam = j.id === d.en;
  return [
    e('div.afej', null, gomb('Vissza a listához', () => { kivel = null; rajzol(); }), e('div', null, e('b', null, j.nev), e('span', null, `Száma ${j.id}, fiókja ${j.fiok}. Készpénze ${penz(j.kp)}, bankban ${penz(j.bank)}.`))),
    e('div.aketto', null,
      doboz('Hely', gombok(!magam && gomb('Odamegyek', () => esZar('menj', j.id), true), !magam && gomb('Idehozom', () => T('hozd', j.id)), j.elozo && gomb('Visszaviszem', () => T('visszavisz', j.id)), !magam && gomb('Megfigyelem', () => esZar('megfigyel', j.id)))),
      doboz('Állapot', gombok(gomb(j.halott ? 'Felélesztem' : 'Meggyógyítom', () => T('gyogyit', j.id), true), gomb(j.fagyott ? 'Elengedem' : 'Megállítom', () => T('fagyaszt', j.id)))),
      doboz('Szolgálat', e('div.asor', null, e('select', { ariaLabel: 'Szolgálat és rang', on: { change: (x) => { ertek.rang = x.target.value; } } },
        l(d.frakciok).flatMap((f) => l(f.rangok).map((r, i) => e('option', { value: `${f.id} ${i + 1}`, selected: ertek.rang === `${f.id} ${i + 1}` || (!ertek.rang.includes(' ') && j.frakcio === f.id && j.rang === i + 1) }, `${f.nev}: ${r}`))))),
        gombok(gomb('Beosztom', (x) => { const [f, r] = x.target.closest('section').querySelector('select').value.split(' '); T('frakcio', j.id, f, +r); }, true), j.frakcio && gomb('Elveszem', () => T('frakcio', j.id, 'nincs')), j.borton && gomb('Kiengedem a börtönből', () => T('szabadit', j.id)))),
      doboz('Pénz', e('div.asor', null, mezo(ertek, 'osszeg', { inputMode: 'numeric', placeholder: 'Összeg', ariaLabel: 'Összeg' })),
        gombok(gomb('Adok készpénzt', () => T('adpenz', j.id, +ertek.osszeg, 'cash'), true), gomb('Adok bankba', () => T('adpenz', j.id, +ertek.osszeg, 'bank')), gomb('Elveszek készpénzt', () => T('elpenz', j.id, +ertek.osszeg, 'cash')), gomb('Elveszek bankból', () => T('elpenz', j.id, +ertek.osszeg, 'bank')))),
      !magam && doboz('Kirúgás, kitiltás', e('div.asor', null, mezo(ertek, 'indok', { placeholder: 'Indok, ezt a játékos is látja', ariaLabel: 'Indok', maxLength: 120 })),
        gombok(ketszer('kirug', 'Kirúgom', () => { T('kirug', j.id, ertek.indok); kivel = null; }), e('label.anap', null, mezo(ertek, 'nap', { inputMode: 'numeric', ariaLabel: 'Hány napra' }), 'napra (0: végleg)'), ketszer('tilt', 'Kitiltom', () => { T('tilt', j.id, +ertek.nap, ertek.indok); kivel = null; })))),
    doboz('Tárgy', e('div.asor', null, e('label.anap', null, mezo(ertek, 'db', { inputMode: 'numeric', ariaLabel: 'Darab' }), 'darab')),
      ...kereso('targy', 'Tárgy neve', (s) => Object.entries(A.targyak).filter(([n, t]) => talal(t.nev + ' ' + n, s)).sort((a, b) => a[1].nev.localeCompare(b[1].nev, 'hu')).slice(0, 24)
        .map(([n, t]) => e('button.atargy', { type: 'button', title: n, on: { click: () => T('adtargy', j.id, n, +ertek.db || 1) } }, e('img', { src: `kepek/${n}.png`, alt: '', draggable: false }), t.nev)))),
  ];
}

const LAP = {
  jatekosok() {
    const j = kivel && l(d.jatekosok).find((x) => x.id === kivel);
    if (j) return jatekos(j);
    return kereso('jatekosok', 'Név vagy szám', (s) => l(d.jatekosok).filter((x) => talal(`${x.nev} ${x.fiok} ${x.id}`, s)).map((x) => e('div.sor', null,
      e('b.aszam', null, x.id), e('div.nev', null, e('b', null, x.nev, x.admin && e('i.ajel', null, 'admin'), x.halott && e('i.ajel.baj', null, 'eszméletlen'), x.fagyott && e('i.ajel.baj', null, 'megállítva')), e('span', null, `${x.fiok}, ${x.id === d.en ? 'ez te vagy' : x.tav + ' m'}`)),
      x.id !== d.en && gomb('Odamegyek', () => esZar('menj', x.id)), x.id !== d.en && gomb('Idehozom', () => T('hozd', x.id)), gomb('Megnyitom', () => { kivel = x.id; biztos = null; rajzol(); }, true))));
  },
  magam() {
    const kapcs = (mit, nev, le, gy) => e('div.sor', null, e('div.nev', null, e('b', null, nev), e('span', null, le)), gy && e('kbd.agomb', null, gy), gomb(all[mit] ? 'Kikapcsolom' : 'Bekapcsolom', () => (mit === 'noclip' ? esZar(mit) : T(mit)), !all[mit]));
    const egy = (nev, le, felirat, fn, gy) => e('div.sor', null, e('div.nev', null, e('b', null, nev), e('span', null, le)), gy && e('kbd.agomb', null, gy), gomb(felirat, fn, true));
    return [
      kapcs('noclip', 'Noclip', 'Repülés falakon át. Autóban ülve az autóval együtt.', 'PAGE UP'),
      egy('Teleport a jelölésre', 'Oda visz, ahová a térképen jelölést tettél, autóval együtt.', 'Odamegyek', () => esZar('jeloles'), 'PAGE DOWN'),
      egy('Vissza', 'Oda, ahol az utolsó teleport előtt voltál.', 'Visszamegyek', () => esZar('vissza')),
      kapcs('lathatatlan', 'Láthatatlanság', 'Senki nem lát, a neved és a jeled sem látszik.'),
      kapcs('halhatatlan', 'Halhatatlanság', 'Nem sérülsz.'),
      egy('Gyógyítás', 'Teli élet, éhség és szomj.', 'Meggyógyítom', () => T('gyogyitMagam')),
      egy('Kinézet', 'Megnyitja a karakterkészítőt.', 'Megnyitom', () => esZar('karakter')),
    ];
  },
  jarmuvek() {
    const szep = l(A.autok).flatMap((f) => l(f.lista).map((a) => ({ nev: a.nev, mit: a.modell, le: f.fajta })));
    const mind = [...szep, ...l(A.nevek).map((n) => ({ nev: n, mit: n, le: 'modellnév' }))];
    return [
      gombok(gomb('Megjavítom', () => T('javit'), true), gomb('Teletankolom', () => T('tankol')), gomb('Talpra állítom', () => T('forgat')), gomb('Eltüntetem', () => T('torolauto'))),
      e('p.kmegj', null, 'Ezek arra az autóra vonatkoznak, amiben ülsz, vagy a legközelebbire.'),
      ...kereso('jarmuvek', 'Autó neve, például sultan', (s) => mind.filter((x) => talal(x.nev, s)).slice(0, 60).map((x) => e('button.aauto', { type: 'button', on: { click: () => esZar('auto', x.mit) } }, jkep(x.nev), e('b', null, x.nev), e('span', null, x.le)))),
    ];
  },
  helyek() {
    return kereso('helyek', 'Hely vagy környék neve', (s) => l(A.helyek).filter((h) => talal(`${h.nev} ${A.fajtak[h.tipus] ?? ''} ${h.id}`, s)).slice(0, 60)
      .map((h) => e('div.sor', null, e('div.nev', null, e('b', null, h.nev), e('span', null, `${A.fajtak[h.tipus] ?? h.tipus}, ${h.id}`)), gomb('Odamegyek', () => esZar('helyre', h.id), true))));
  },
  szerver() {
    return [
      doboz('Közlemény', e('div.asor', null, mezo(ertek, 'kozl', { placeholder: 'Mindenki látja a képernyő közepén', ariaLabel: 'Közlemény', maxLength: 200 }), gomb('Kiküldöm', () => { if (ertek.kozl.trim()) { T('kozlemeny', ertek.kozl); ertek.kozl = ''; } }, true))),
      doboz('Idő', gombok(IDOK.map(([o, n]) => gomb(n, () => T('ido', o))), e('label.anap', null, mezo(ertek, 'ora', { placeholder: '21:30', ariaLabel: 'Óra és perc', maxLength: 5 })), gomb('Beállítom', () => T('ido', ertek.ora), true))),
      doboz('Időjárás', gombok(IDOJ.map(([w, n]) => gomb(n, () => T('idojaras', w)))), e('p.kmegj', null, 'Az átmenet körülbelül fél perc.')),
    ];
  },
  tiltasok() {
    const t = l(d.tiltasok);
    return t.length ? t.map((x) => e('div.sor', null, e('div.nev', null, e('b', null, x.nev), e('span', null, `${x.meddig ? datum(x.meddig) + '-ig' : 'Végleg'}. ${x.ok} (${x.ki})`)), ketszer('f' + x.licenc, 'Feloldom', () => T('felold', x.licenc)))) : [e('p.kures', null, 'Nincs kitiltott játékos.')];
  },
  gazdasag() {
    const g = d.gazdasag, f = l(g.forrasok), fk = (x) => x.forras.includes('(fekete)'), max = Math.max(1, ...f.map((x) => Math.max(x.be, x.ki)));
    const tabla = (cim, t) => { const be = t.reduce((a, x) => a + x.be, 0), ki = t.reduce((a, x) => a + x.ki, 0);
      return e('section.gtabla', null, e('h2', null, cim), e('p', null, `Bejött ${penz(be)}, kiment ${penz(ki)}. `, e('b' + (be > ki * 1.6 ? '.sok' : ''), null, be >= ki ? `${penz(be - ki)} a többlet` : `${penz(ki - be)} a hiány`)),
        t.length ? t.sort((a, b) => b.be + b.ki - a.be - a.ki).map((x) => e('div.gsor', null, e('span', null, x.forras.replace(' (fekete)', '')), e('div', null, e('i.ki', { style: `width:${(x.ki / max) * 100}%` })), e('em.ki', null, x.ki ? `−${penz(x.ki)}` : ''), e('div.be', null, e('i', { style: `width:${(x.be / max) * 100}%` })), e('em', null, x.be ? `+${penz(x.be)}` : ''))) : e('p.kures', null, 'Ezen a héten még nem mozgott pénz.')); };
    return [e('div.gossz', null, [['Bankszámlákon', g.bank], ['Készpénzben', g.kp], ['Fekete pénzben', g.fekete], ['Fuvarcégeknél', g.ceg], ['Autókban', g.autok]].map(([n, v]) => e('div', null, e('span', null, n), e('b', null, penz(v))))),
      tabla('Tiszta pénz az elmúlt hét napban', f.filter((x) => !fk(x))), tabla('Fekete pénz az elmúlt hét napban', f.filter(fk)),
      e('section.gtabla', null, e('h2', null, 'Leggazdagabbak'), l(g.emberek).map((x, i) => e('div.gember', null, e('span', null, `${i + 1}. ${x.nev}`), e('b', null, penz(x.ossz)))))];
  },
  naplo() {
    const t = l(naploFul === 'admin' ? d.naplo : d.bunlap), k = (id, n) => gomb(n, () => { naploFul = id; rajzol(); }, naploFul === id);
    return [e('div.agombok', null, k('admin', 'Adminok'), k('bun', 'Bűncselekmények')), ...(t.length ? t.map((x) => e('div.anaplo', null, e('time', null, datum(x.mikor)), e('b', null, x.ki), e('span', null, x.mit))) : [e('p.kures', null, 'Még nem történt semmi.')])];
  },
};

function rajzol() {
  if (!d) return;
  const t = $('#admin'), regi = t.querySelector('.sorok'), hol = ful + (kivel ?? ''), gorget = regi?.dataset.hol === hol ? regi.scrollTop : 0;
  const mezok = [...t.querySelectorAll('input')], ir = mezok.indexOf(document.activeElement), k = ir >= 0 ? mezok[ir].selectionStart : 0;
  const sorok = e('div.sorok', null, LAP[ful]().flat());
  sorok.dataset.hol = hol;
  t.replaceChildren(
    e('header', null, e('div', null, e('h1', null, 'Admin'), e('p', null, `${l(d.jatekosok).length} játékos van bent`))),
    e('nav', null, FULEK.map(([id, n]) => e('button' + (id === ful ? '.ez' : ''), { type: 'button', on: { click: () => { ful = id; kivel = null; biztos = null; rajzol(); } } }, n))),
    sorok,
    e('footer', null, e('span.esc', null, 'ESC: bezárás'), gomb('Bezárás', () => zar())));
  sorok.scrollTop = gorget;
  if (ir >= 0 && regi?.dataset.hol === hol) { const i = t.querySelectorAll('input')[ir]; if (i) { i.focus(); i.setSelectionRange(k, k); } }
}
window.AdminLap = {
  adat(x) { A = x; },
  allapot(x) { all = x; if ($('#admin').classList.contains('be')) rajzol(); },
  nyit(x) { if (!x.friss) { kivel = null; biztos = null; } d = x; rajzol(); },
};
})();
