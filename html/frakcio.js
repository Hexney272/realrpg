// Szolgálati tablet, segélyhívó, motozás, széf, növény, munkaasztal, feketepiac, mosoda
(() => {
'use strict';
const { e, gomb, kuld, post, penz, szam, kep, lap, targy, zar, be, $ } = window.RR;
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {}));
const datum = (t) => new Date(t * 1000).toLocaleString('hu-HU', { month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' });
const ora = (mp) => `${Math.floor(mp / 60)}:${String(Math.floor(mp % 60)).padStart(2, '0')}`;
let btk = [];

// Szolgálat az őrsön, klinikán -------------------------------------------------------------------------------------
const F = {};
F.szolgalat = (d) => {
  const sorok = [], b = l(d.birsagok);
  if (d.frakcio) {
    sorok.push(e('div.fszolg' + (d.szolgalat ? '.be' : ''), null, e('div', null, e('b', null, d.rang), e('span', null, d.szolgalat ? 'Szolgálatban vagy' : 'Nem vagy szolgálatban')), e('div.ffiz', null, e('b', null, penz(d.fizetes)), e('span', null, 'tízpercenként')),
      gomb(d.szolgalat ? 'Leadom a szolgálatot' : 'Szolgálatba állok', () => kuld('szolgalatba', d.hely), !d.szolgalat)));
    if (d.szolgalat) {
      if (d.frakcio === 'rendor') sorok.push(sor('Labor', d.nyomok ? `${d.nyomok} begyűjtött nyom van nálad` : 'Nincs nálad begyűjtött nyom', gomb('Leadom', () => kuld('labor', d.hely), d.nyomok > 0, !d.nyomok)), sor('Bizonyítékraktár', 'Ide kerül minden, amit lefoglaltok', gomb('Kinyitom', () => kuld('raktar', d.hely))));
      sorok.push(e('h2.fcim', null, 'Szolgálati járművek'));
      for (const a of l(d.autok)) sorok.push(e('div.sor' + (a.mehet ? '' : '.tilt'), null, e('div.nev', null, e('b', null, a.nev), e('span', null, a.mehet ? 'Azonnal indulhat' : `${a.rang} rangtól`)), gomb('Kihozom', () => kuld('szolgalatAuto', d.hely, a.i), true, !a.mehet)));
      if (d.kint) sorok.push(e('div.sor', null, e('div.nev', null, e('b', null, 'Van kint szolgálati járműved'), e('span', null, 'Új jármű kérésekor magától is visszakerül')), gomb('Leadom', () => kuld('szolgalatAuto', d.hely, 0))));
    }
  }
  for (const x of l(d.foglaltak)) sorok.push(e('div.sor', null, e('div.nev', null, e('b', null, `Lefoglalt autód: ${x.nev}`), e('span', null, `${x.r}, ${datum(x.mikor)}${x.ok ? `. Ok: ${x.ok}` : ''}`)), e('div.ar', null, penz(x.dij)), gomb('Kiváltom', () => kuld('kivalt', d.hely, x.r), true, d.bank < x.dij)));
  if (b.length) {
    sorok.push(e('h2.fcim', null, 'Kifizetetlen bírságaid'));
    for (const x of b) sorok.push(e('div.sor', null, e('div.nev', null, e('b', null, x.mit), e('span', null, datum(x.mikor))), e('div.ar', null, penz(x.osszeg)), gomb('Befizetem', () => kuld('birsagFizet', d.hely, x.id), true)));
  }
  if (!sorok.length) sorok.push(e('p.kures', null, d.korozve ? 'Körözés alatt állsz. Nem a legjobb ötlet itt ácsorogni.' : 'Nincs elintéznivalód. Ha szolgálatba szeretnél állni, keresd a parancsnokot.'));
  else if (d.korozve) sorok.push(e('p.kures', null, 'Körözés alatt állsz.'));
  lap({ cim: d.nev, alcim: d.fnev ?? 'Ügyfélszolgálat', jobb: [penz(d.bank), 'a számládon'], sorok, gombok: d.kinalat && gomb('Vásárlás', () => kuld('bolt', d.hely)) });
};

// Segélyhívó ----------------------------------------------------------------------------------------------------------
let sFr = 'rendor', sSz = '';
F.segely = (d) => {
  const valaszt = (id, nev, db) => e('button.fhivo' + (sFr === id ? '.ez' : ''), { type: 'button', on: { click: () => { sFr = id; F.segely(d); } } }, e('b', null, nev), e('span', null, db ? `${db} fő szolgálatban` : 'most senki sincs szolgálatban'));
  lap({ cim: 'Segélyhívó', alcim: 'A helyedet automatikusan elküldi', sorok: [
    e('div.fhivok', null, valaszt('rendor', 'Rendőrség', d.rendor), valaszt('mento', 'Mentők', d.mento)),
    e('div.mezo', null, e('label', null, 'Mi történt?', e('input', { value: sSz, maxLength: 120, placeholder: sFr === 'mento' ? 'Például: autóbaleset, ketten sérültek' : 'Például: fegyveres rablás a boltban', on: { input: (x) => { sSz = x.target.value; } } }))),
    d.tag && e('p.kures', null, 'A szolgálati tablethez előbb állj szolgálatba az őrsön vagy a klinikán.')],
    gombok: gomb('Hívás küldése', () => { kuld('segelyhivas', sFr, sSz); sSz = ''; zar(); }, true) });
};

// Tablet ------------------------------------------------------------------------------------------------------------------
let rsz = '', fog = null, fdij = 2, fok = '';
let t = null, ful = 'hivasok', biro = null, tetel = new Set(), kor = { ki: '', ok: '' }, uj = '';
const FUL = { rendor: [['hivasok', 'Hívások'], ['kozel', 'Közelben'], ['autok', 'Járművek'], ['korozesek', 'Körözések'], ['birsagok', 'Bírságok'], ['nyomok', 'Nyomok'], ['rabok', 'Börtön'], ['csapat', 'Csapat']], mento: [['hivasok', 'Hívások'], ['kozel', 'Közelben'], ['csapat', 'Csapat']] };
const sor = (cim, le, ...gy) => e('div.sor', null, e('div.nev', null, e('b', null, cim), e('span', null, le)), ...gy);
const ures = (s) => e('p.kures', null, s);
const intez = (mit, ki, ...a) => kuld('intezkedes', mit, ki, ...a);
const valaszto = (nev, ertek, opciok, valt) => e('select', { ariaLabel: nev, on: { change: (x) => valt(x.target.value) } }, opciok.map(([v, n]) => e('option', { value: v, selected: String(v) === String(ertek) }, n)));

const OLDAL = {
  hivasok() {
    const h = l(t.hivasok);
    if (!h.length) return [ures('Nincs nyitott hívás. Csend van a városban.')];
    return h.map((x) => {
      const megy = l(x.megy), en = megy.includes(t.en), perc = Math.floor((t.most - x.mikor) / 60);
      return e('div.fhiv' + (megy.length ? '' : '.szabad'), null, e('time', null, perc < 1 ? 'most' : `${perc} perce`),
        e('div.nev', null, e('b', null, x.szoveg), e('span', null, `${x.hol}. Bejelentő: ${x.ki}`), e('span.fmegy', null, megy.length ? `Úton: ${megy.join(', ')}` : 'Még senki sem indult el')),
        gomb(en ? 'Mégsem megyek' : 'Elindulok', () => kuld('hivasElfogad', x.id), !en), gomb('Lezárom', () => kuld('hivasLezar', x.id)));
    });
  },
  kozel() {
    const k = l(t.kozel), rend = t.frakcio === 'rendor';
    if (biro) {
      const x = k.find((y) => y.id === biro), v = btk.filter((b) => tetel.has(b.id)), ossz = v.reduce((a, b) => a + b.birsag, 0), perc = v.reduce((a, b) => a + b.perc, 0);
      const vissza = () => { biro = null; tetel = new Set(); rajzol(); };
      if (!x) return [ures('Már nincs a közelben.'), e('div.agombok', null, gomb('Vissza', vissza))];
      return [e('div.afej', null, gomb('Vissza', vissza), e('div', null, e('b', null, x.nev), e('span', null, x.bilincs ? 'Megbilincselve' : 'Szabadon'))),
        e('div.fbtk', null, btk.map((b) => e('button' + (tetel.has(b.id) ? '.ez' : ''), { type: 'button', ariaPressed: String(tetel.has(b.id)), on: { click: () => { tetel.has(b.id) ? tetel.delete(b.id) : tetel.size < 8 && tetel.add(b.id); rajzol(); } } }, e('b', null, b.nev), e('span', null, `${penz(b.birsag)}${b.perc ? `, ${b.perc} perc` : ''}`)))),
        e('div.fossz', null, e('div', null, e('b', null, penz(ossz)), e('span', null, perc ? `és ${perc} perc börtön` : 'börtön nélkül')),
          gomb('Csak bírság', () => { intez('buntet', x.id, [...tetel], false); vissza(); }, false, !v.length), gomb('Bírság és börtön', () => { intez('buntet', x.id, [...tetel], true); vissza(); }, true, !v.length || !perc || !x.bilincs))];
    }
    if (!k.length) return [ures('Senki sincs öt méteren belül.')];
    return k.map((x) => sor(x.nev, [x.halott && 'eszméletlen', x.bilincs && 'megbilincselve', x.kiser && 'te kíséred', x.auto && 'autóban ül'].filter(Boolean).join(', ') || 'szabadon',
      rend && !x.halott && !x.auto && gomb(x.bilincs ? 'Bilincs le' : 'Bilincselem', () => intez('bilincs', x.id), !x.bilincs),
      (x.bilincs || x.halott) && !x.auto && gomb(x.kiser ? 'Elengedem' : 'Kísérem', () => { intez('kiser', x.id); if (!x.kiser) zar(); }),
      (x.bilincs || x.halott) && (x.auto ? gomb('Kiszállítom', () => intez('kocsibol', x.id)) : gomb('Autóba', () => intez('kocsiba', x.id))),
      rend && (x.bilincs || x.halott) && !x.auto && gomb('Motozás', () => intez('motoz', x.id)),
      rend && !x.halott && gomb('Büntetés', () => { biro = x.id; rajzol(); }),
      !rend && !x.halott && gomb('Ellátom', () => intez('ellat', x.id), true)));
  },
  autok() {
    const adat = (x, gy) => e('div.sor', null, e('b.frend', null, x.r), e('div.nev', null, e('b', null, x.nev ?? 'Nincs nyilvántartva', x.korozve && e('i.ajel.baj', null, 'a gazdáját körözik'), x.foglalt && e('i.ajel', null, 'lefoglalva')), e('span', null, x.tulaj ? `Gazdája ${x.tulaj}` : 'Nem városi lakosé')), gy);
    const k = l(t.autok), d = l(t.dijak);
    return [e('div.furlap', null, e('input', { value: rsz, maxLength: 8, placeholder: 'Rendszám', ariaLabel: 'Rendszám', on: { input: (x) => { rsz = x.target.value = x.target.value.toUpperCase(); } } }), gomb('Lekérem', () => kuld('rendszam', rsz), true)),
      t.talalat && adat(t.talalat), e('h2.fcim', null, 'Melletted'),
      ...(k.length ? k.map((x) => adat(x, fog === x.r ? [valaszto('Díj', fdij, d.map((n, i) => [i + 1, penz(n)]), (v) => { fdij = +v; }), e('input.fok', { value: fok, maxLength: 60, placeholder: 'Miért?', ariaLabel: 'Miért?', on: { input: (y) => { fok = y.target.value; } } }), gomb('Mégse', () => { fog = null; rajzol(); }), gomb('Elszállíttatom', () => { kuld('lefoglal', x.r, fdij, fok); fog = null; fok = ''; }, true)] : gomb('Lefoglalom', () => { fog = x.r; rajzol(); }))) : [ures('Nincs autó tíz méteren belül.')])];
  },
  korozesek() {
    const k = l(t.korozesek);
    return [e('div.furlap', null, valaszto('Kit', kor.ki, [['', 'Válassz játékost'], ...l(t.online).map((x) => [x.id, x.nev])], (v) => { kor.ki = v; }),
      e('input', { value: kor.ok, maxLength: 80, placeholder: 'Miért körözik?', ariaLabel: 'Miért körözik?', on: { input: (x) => { kor.ok = x.target.value; } } }), gomb('Körözést adok ki', () => { kuld('koroz', 'ki', +kor.ki, kor.ok); kor = { ki: '', ok: '' }; }, true)),
      ...(k.length ? k.map((x) => sor(x.nev, `${x.ok}. Kiadta: ${x.ki}, ${datum(x.mikor)}`, gomb('Visszavonom', () => kuld('koroz', 'vissza', x.licenc)))) : [ures('Senkit sem köröznek.')])];
  },
  birsagok() {
    const b = l(t.birsagok);
    return b.length ? b.map((x) => sor(x.nev, `${x.mit}. Kiszabta: ${x.ki}, ${datum(x.mikor)}`, e('div.ar', null, penz(x.osszeg)), e('i.ajel' + (x.fizetve ? '' : '.baj'), null, x.fizetve ? 'befizetve' : 'tartozik'))) : [ures('Még nem szabtatok ki bírságot.')];
  },
  nyomok() {
    const n = l(t.nyomok);
    return n.length ? n.map((x) => sor(x.nev, `${x.hol ? x.hol + ', ' : ''}${datum(x.mikor)}. Leadta: ${x.ki}`, x.var ? e('span.frang', null, `Labor, még ${ora(x.var)}`) : e('div.fnyom', null, e('b', null, x.kod), e('span', null, x.mit)), !x.var && e('i.ajel' + (x.kie ? '.baj' : ''), null, x.kie ?? 'ismeretlen'))) : [ures('A laborban nincs semmi. A helyszínen gyűjtsd be a nyomokat, és add le az őrsön.')];
  },
  rabok() {
    const r = l(t.rabok);
    return r.length ? r.map((x) => sor(x.nev, x.ok, e('div.ar', null, ora(x.mp)))) : [ures('Üresek a cellák.')];
  },
  csapat() {
    const f = t.fonok;
    return [f && e('div.furlap', null, valaszto('Új ember', uj, [['', 'Kit vennél fel?'], ...l(t.online).map((x) => [x.id, x.nev])], (v) => { uj = v; }), gomb('Meghívom', () => { if (uj) kuld('tag', 'felvesz', +uj); uj = ''; }, true)),
      ...l(t.tagok).map((x) => {
        const alatt = f && !x.sajat && x.rang < t.rangszam;
        return sor([x.nev, x.szolgal && e('i.ajel', null, 'szolgálatban')], x.bent ? 'a városban' : 'nincs bent',
          alatt ? valaszto('Rang', x.rang, l(t.rangok).slice(0, t.rangszam - 1).map((n, i) => [i + 1, n]), (v) => kuld('tag', 'rang', x.licenc, +v)) : e('span.frang', null, l(t.rangok)[x.rang - 1]), alatt && gomb('Elküldöm', () => kuld('tag', 'elkuld', x.licenc)));
      })];
  },
};
function rajzol() {
  const d = $('#tablet'), g = d.querySelector('.sorok')?.scrollTop ?? 0, hol = ful + (biro ?? ''), n = { hivasok: l(t.hivasok).length, kozel: l(t.kozel).length };
  const sorok = e('div.sorok', null, OLDAL[ful]().flat()), ugyanaz = d.dataset.hol === hol;
  d.dataset.hol = hol;
  d.replaceChildren(e('header', null, e('div', null, e('h1', null, t.nev), e('p', null, `${t.en}, ${t.rang}`)), e('div.jobb', null, e('b', null, l(t.szolgalatban).length), e('span', null, 'fő szolgálatban'))),
    e('nav', null, FUL[t.frakcio].map(([id, nev]) => e('button' + (id === ful ? '.ez' : ''), { type: 'button', on: { click: () => { ful = id; biro = null; rajzol(); } } }, nev, n[id] ? e('i', null, n[id]) : null))),
    sorok, e('footer', null, e('span.esc', null, 'ESC: bezárás'), gomb('Frissítés', () => kuld('tablet')), gomb('Bezárás', () => zar())));
  if (ugyanaz) sorok.scrollTop = g;
}
F.tablet = (d) => {
  if (!d.friss) { biro = null; tetel = new Set(); }
  if (!FUL[d.frakcio].some(([id]) => id === ful)) ful = 'hivasok';
  if (!d.friss && l(d.hivasok).length === 0 && l(d.kozel).length) ful = 'kozel';
  t = d; rajzol();
};

// Motozás ----------------------------------------------------------------------------------------------------------------
let jelolt = new Set(), mId = 0;
F.motozas = (d) => {
  if (!d.friss || mId !== d.id) { jelolt = new Set(l(d.targyak).filter((x) => x.illegal).map((x) => x.h)); mId = d.id; }
  const v = l(d.targyak), van = v.filter((x) => jelolt.has(x.h));
  lap({ cim: d.nev, alcim: 'Motozás', jobb: [penz(d.kp), 'készpénz nála'], sorok: v.length ? [e('div.fmot', null, v.map((x) => {
    const zart = x.kotott || x.n === 'money';
    return e('button' + (jelolt.has(x.h) ? '.ez' : '') + (x.illegal ? '.ill' : ''), { type: 'button', disabled: zart, on: { click: () => { jelolt.has(x.h) ? jelolt.delete(x.h) : jelolt.add(x.h); F.motozas({ ...d, friss: true }); } } }, kep(x.n), e('b', null, targy(x.n).nev), e('span', null, x.n === 'money' ? penz(x.db) : x.sz ? x.sz : `${szam(x.db)} db`));
  }))] : [ures('Üresek a zsebei.')], gombok: gomb(van.length ? `Lefoglalok ${van.length} tételt` : 'Lefoglalom', () => { intez('lefoglal', d.id, van.map((x) => x.h)); jelolt = new Set(); }, true, !van.length) });
};

// Széf: három gyűrű egymásban ---------------------------------------------------------------------------------------------
let sz = null, gy = [0, 0, 0], valasztott = 0;
const SVG = (n, a, ...k) => { const x = document.createElementNS('http://www.w3.org/2000/svg', n); for (const i in a) x.setAttribute(i, a[i]); x.append(...k); return x; };
const SUGAR = [[196, 150], [146, 104], [100, 60]];
function gyuru(i) {
  const [k, b] = SUGAR[i], N = sz.szamok, g = SVG('g', { class: 'gy' + (i === valasztott ? ' ez' : '') });
  g.append(SVG('circle', { r: (k + b) / 2, 'stroke-width': k - b, class: 'test' }));
  for (let n = 0; n < N; n++) {
    const ve = SVG('g', { transform: `rotate(${(n * 360) / N})` }, SVG('line', { x1: 0, x2: 0, y1: -k + 2, y2: -k + (n % 5 ? 7 : 11) }));
    if (n % (i === 2 ? 5 : i === 1 ? 2 : 1) === 0 || n === gy[i]) { const s = SVG('text', { y: -(k + b) / 2 + 3, 'font-size': [19, 18, 17][i], class: n === gy[i] ? 'most' : '' }); s.textContent = n; ve.append(s); }
    g.append(ve);
  }
  g.style.rotate = `${(-gy[i] * 360) / N}deg`;
  g.addEventListener('click', () => { valasztott = i; szefRajz(); });
  g.addEventListener('wheel', (x) => { x.preventDefault(); valasztott = i; teker(x.deltaY > 0 ? 1 : -1); }, { passive: false });
  return g;
}
const teker = (d) => { gy[valasztott] = (gy[valasztott] + d + sz.szamok) % sz.szamok; hang(1500, 0.02, 0.08, 'square'); szefRajz(); };
const JEL = { jo: 'talált', kozel: 'egészen közel', langyos: 'nem messze', hideg: 'messze' };
function szefRajz() {
  const s = SVG('svg', { viewBox: '-215 -222 430 437', class: 'fszef' }, SVG('circle', { r: 208, class: 'keret' }), gyuru(0), gyuru(1), gyuru(2), SVG('circle', { r: 56, class: 'kozep' }), SVG('path', { d: 'M-11 -221 L11 -221 L0 -198Z', class: 'mutato' }));
  const NEV = ['Külső', 'Középső', 'Belső'], el = l(sz.elozmeny);
  lap({ cim: 'Széf', alcim: 'Forgasd a gyűrűket, és figyelj a kattanásra', jobb: [sz.probak, sz.probak === 1 ? 'próba maradt' : 'próba maradt'], sorok: [e('div.fszefl', null, s, e('div', null,
    [0, 1, 2].map((i) => e('div.fgy' + (i === valasztott ? '.ez' : ''), { on: { click: () => { valasztott = i; szefRajz(); } } }, e('span', null, NEV[i]), e('button', { type: 'button', ariaLabel: 'Vissza', on: { click: (x) => { x.stopPropagation(); valasztott = i; teker(-1); } } }, '−'), e('b', null, gy[i]), e('button', { type: 'button', ariaLabel: 'Előre', on: { click: (x) => { x.stopPropagation(); valasztott = i; teker(1); } } }, '+'))),
    e('div.felo', null, el.length ? [...el].reverse().map((p) => e('div', null, l(p).map((x) => e('span.' + x.j, { title: JEL[x.j] }, x.v)))) : e('p', null, 'A próbáid itt jelennek meg.')),
    e('p.fjelek', null, e('i.jo'), 'talált', e('i.kozel'), 'közel', e('i.langyos'), 'nem messze', e('i.hideg'), 'messze')))], gombok: gomb('Meghúzom a kart', () => kuld('szefProba', sz.id, ...gy), true) });
}
F.szef = (d) => {
  if (!d.friss && sz?.id !== d.id) { gy = [0, 0, 0]; valasztott = 0; }
  if (d.friss) hang(420, 0.09, 0.2, 'triangle');
  sz = d; szefRajz();
};
addEventListener('keydown', (k) => {
  if (!sz || !$('#lap').classList.contains('be') || !$('.fszef')) return;
  if (k.key === 'ArrowUp' || k.key === 'ArrowDown') { valasztott = (valasztott + (k.key === 'ArrowDown' ? 1 : 2)) % 3; szefRajz(); }
  else if (k.key === 'ArrowLeft' || k.key === 'ArrowRight') teker(k.key === 'ArrowRight' ? 1 : -1);
  else if (k.key === 'Enter' && document.activeElement?.tagName !== 'BUTTON') kuld('szefProba', sz.id, ...gy);
  else return;
  k.preventDefault();
});

// Növény ----------------------------------------------------------------------------------------------------------------------
const MIN = ['', 'gyenge', 'jó', 'kiváló'];
F.noveny = (d) => {
  const n = (mit) => kuld('novenyTedd', d.id, mit), sav = (nev, v, le, mit, felirat, megy = true) => e('div.fnov', null, e('div.nev', null, e('b', null, nev), e('span', null, le)), e('div.fsav' + (v < 25 ? '.keves' : ''), null, e('i', { style: `width:${v}%` })), e('b.fsz', null, `${v}%`), mit && gomb(felirat, () => n(mit), v < 60, !megy));
  const sorok = d.halott ? [ures('Elszáradt, ebből már nem lesz semmi.')] : [
    e('div.fno', null, e('div.fnosav', null, e('i', { style: `width:${d.no}%` })), e('p', null, d.erett ? 'Beérett, szüretelhető' : `Kb. ${d.perc} perc múlva érik be, ha végig kap vizet`)),
    sav('Víz', d.viz, d.kanna ? 'Ha kiürül, nem nő tovább' : 'Locsolókanna kell hozzá', 'locsol', 'Öntözöm', d.kanna),
    sav('Tápanyag', d.tap, d.tapoldat ? `${d.tapoldat} tápoldat van nálad` : 'Tápoldat kell hozzá', 'tapoz', 'Tápozom', d.tapoldat > 0),
    sav('Gondozottság', d.gond, `Most ${MIN[d.minoseg]} minőség lenne`, 'metsz', 'Metszem', d.metszheto)];
  lap({ cim: d.halott ? 'Elszáradt növény' : 'Kannabisz', alcim: d.halott ? undefined : d.erett ? 'Érett növény' : 'Növekszik', jobb: d.halott ? undefined : [`${d.no}%`, 'kész'], sorok, gombok: [
    d.rendor && gomb('Lefoglalom', () => n('lefoglal'), true), !d.rendor && gomb('Kiásom', () => n('kias')), d.erett && gomb('Leszüretelem', () => n('betakarit'), !d.rendor)] });
};

// Munkaasztal --------------------------------------------------------------------------------------------------------------------
let adb = {};
F.asztal = (d) => {
  const sorok = l(d.receptek).map((r) => {
    const k = r.r + r.m, db = Math.max(1, Math.min(adb[k] ?? r.legtobb, r.legtobb)), all = (n) => { adb[k] = Math.max(1, Math.min(r.legtobb, db + n)); F.asztal(d); };
    return e('div.sor' + (r.legtobb ? '' : '.tilt'), null, e('div.frec', null, l(r.kell).map((x) => e('div', { title: targy(x.n).nev }, kep(x.n), e('span' + (x.van < x.db ? '.nincs' : ''), null, `${x.van}/${x.db * db}`))), e('u'), e('div', null, kep(r.lesz), e('span', null, r.leszDb * db))),
      e('div.nev', null, e('b', null, targy(r.lesz).nev), e('span', null, r.leiras)),
      e('div.db', null, e('button', { type: 'button', ariaLabel: 'Kevesebb', on: { click: () => all(-1) } }, '−'), e('b', null, r.legtobb ? db : 0), e('button', { type: 'button', ariaLabel: 'Több', on: { click: () => all(1) } }, '+')),
      gomb('Elkészítem', () => kuld('keszit', d.id, r.r, r.m, db), true, !r.legtobb));
  });
  lap({ cim: 'Munkaasztal', alcim: 'Válaszd ki, mit készítesz', sorok, gombok: (d.sajat || d.rendor) && gomb('Összecsomagolom', () => kuld('asztalFel', d.id)) });
};

// Feketepiac ------------------------------------------------------------------------------------------------------------------------
let vdb = {}, cdb = {};
const leptet = (hol, k, db, max, fn) => { const all = (n) => { hol[k] = Math.max(1, Math.min(max, db + n)); fn(); }; return e('div.db', null, e('button', { type: 'button', ariaLabel: 'Kevesebb', on: { click: () => all(-1) } }, '−'), e('b', null, db), e('button', { type: 'button', ariaLabel: 'Több', on: { click: () => all(1) } }, '+')); };
F.vevo = (d) => {
  const v = l(d.lista);
  lap({ cim: 'Vevő', alcim: '„Mutasd, mid van, de gyorsan.”', jobb: [penz(d.fekete), 'fekete pénzed'], sorok: v.length ? v.map((x) => {
    const max = Math.min(x.van, d.egyszerre), db = Math.max(1, Math.min(vdb[x.n] ?? max, max));
    return e('div.sor', null, kep(x.n), e('div.nev', null, e('b', null, targy(x.n).nev), e('span', null, `${x.van} db van nálad, darabja ${penz(x.ar)}`)), leptet(vdb, x.n, db, max, () => F.vevo(d)), e('div.ar', null, penz(db * x.ar)), gomb('Eladom', () => kuld('elad', d.id, x.n, db), true));
  }) : [ures('Nincs nálad semmi, ami érdekelné. Füvet, órát, ékszert és hasonlókat vesz.')] });
};
F.csempesz = (d) => lap({ cim: 'Csempész', alcim: '„Nem kérdezek, te se kérdezz.”', jobb: [penz(d.cash), `készpénz, ${penz(d.fekete)} fekete`], sorok: l(d.lista).map((x, i) => {
  const db = Math.max(1, Math.min(cdb[x.n] ?? 1, 20, x.van || 1));
  return e('div.sor' + (x.van ? '' : '.tilt'), null, kep(x.n), e('div.nev', null, e('b', null, targy(x.n).nev), e('span', null, x.van ? `${penz(x.ar)}, még ${x.van} db van nála` : 'Elfogyott')), leptet(cdb, x.n, db, Math.min(20, x.van || 1), () => F.csempesz(d)), e('div.ar', null, penz(db * x.ar)),
    gomb('Készpénz', () => kuld('csempeszVesz', d.id, i + 1, db, 'cash'), true, d.cash < db * x.ar || !x.van), gomb('Fekete', () => kuld('csempeszVesz', d.id, i + 1, db, 'fekete'), false, d.fekete < db * x.ar || !x.van));
}) });

// Mosoda -------------------------------------------------------------------------------------------------------------------------------
let mo = '', mOra = 0;
F.mosoda = (d) => {
  clearInterval(mOra);
  const m = d.mosas, sorok = [], n = +mo || 0;
  if (d.be) {
    sorok.push(e('h2.fcim', null, 'Hátsó helyiség'));
    if (m) {
      const vege = Date.now() + m.mp * 1000, fel = e('b', null), g = gomb('Átveszem', () => kuld('mosas', d.hely, 'ki'), true, true);
      const ir = () => { const mp = Math.max(0, Math.ceil((vege - Date.now()) / 1000)); fel.textContent = !m.itt ? 'Másik mosodában van' : mp ? `Még ${ora(mp)}` : 'Elkészült'; g.disabled = !m.itt || mp > 0; };
      ir(); mOra = setInterval(ir, 500);
      sorok.push(e('div.sor', null, e('div.nev', null, fel, e('span', null, m.itt ? 'Ennyi tiszta pénzt kapsz vissza' : m.hol)), e('div.ar', null, penz(m.osszeg)), g));
    } else sorok.push(e('div.mezo', null, e('label', null, `Fekete pénz, ${penz(d.min)} és ${penz(d.max)} között. A mosoda része ma ${d.resz}%.`, e('input', { value: mo, inputMode: 'numeric', placeholder: 'Összeg', on: { input: (x) => { mo = x.target.value = x.target.value.replace(/\D/g, '').slice(0, 7); const v = +mo || 0; $('.fkap').textContent = v ? `Visszakapsz ${penz(Math.floor(v * (1 - d.resz / 100)))}, kb. ${Math.max(1, Math.ceil((v / 1000) * d.perc))} perc múlva` : ''; } } }), e('span.fkap', null, n ? `Visszakapsz ${penz(Math.floor(n * (1 - d.resz / 100)))}, kb. ${Math.max(1, Math.ceil((n / 1000) * d.perc))} perc múlva` : '')),
      gomb('Mind', () => { mo = String(Math.min(d.max, d.fekete)); F.mosoda(d); }), gomb('Leadom', () => { kuld('mosas', d.hely, 'be', +mo); mo = ''; }, true)));
  }
  if (d.piac) sorok.push(e('h2.fcim', null, 'Kérdezősködés'), sor('Hol találok vevőt?', 'Füvet, órát, ékszert vesz fekete pénzért', gomb(`Megkérdezem, ${penz(d.kerdezes)}`, () => kuld('kerdezoskodik', d.hely, 'vevo'))), sor('Hol van a csempész?', 'Mag, zárnyitó, feszítővas', gomb(`Megkérdezem, ${penz(d.kerdezes)}`, () => kuld('kerdezoskodik', d.hely, 'csempesz'))));
  lap({ cim: d.nev, alcim: 'Mosás, vasalás, és ami még kell', jobb: [penz(d.fekete), 'fekete pénzed'], sorok });
};
window.FrakcioLap = F;

// Hangok: beépített szintetizátor, nem kell hozzá hangfájl -------------------------------------------------------------------------------
let ac = null, sziren = null;
function hang(frek, hossz, ero, fajta = 'sine') {
  try { ac ??= new AudioContext(); const o = ac.createOscillator(), g = ac.createGain(); o.type = fajta; o.frequency.value = frek; g.gain.setValueAtTime(ero * 0.5, ac.currentTime); g.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + hossz); o.connect(g).connect(ac.destination); o.start(); o.stop(ac.currentTime + hossz); } catch { /* nincs hang */ }
}

// Ügyességi próba -----------------------------------------------------------------------------------------------------------------------------
let j = null;
function jatekUj() { j.kell = 20 + Math.random() * 60; j.sz = Math.max(8, 17 - j.ok * 3); $('#jatek b').style.cssText = `left:${j.kell - j.sz / 2}%;width:${j.sz}%`; $('#jatek p span').textContent = `Állítsd meg a sávban (${j.ok + 1}/${j.kor})`; }
const R = {
  frakcioAdat(d) { btk = l(d.btk); },
  jatek(d) {
    cancelAnimationFrame(j?.raf); be('#jatek', !!d.kor); j = null;
    if (!d.kor) return;
    j = { kor: d.kor, ok: 0, kezd: performance.now() }; $('#jatek kbd').textContent = d.gomb; jatekUj();
    const megy = (most) => { if (!j) return; const f = ((most - j.kezd) / (1150 - j.ok * 170)) % 2; j.hol = (f > 1 ? 2 - f : f) * 100; $('#jatek i').style.left = j.hol + '%'; j.raf = requestAnimationFrame(megy); };
    j.raf = requestAnimationFrame(megy);
  },
  jatekE() {
    if (!j) return;
    if (Math.abs(j.hol - j.kell) <= j.sz / 2 + 0.8) { hang(880, 0.12, 0.25, 'triangle'); if (++j.ok >= j.kor) { j = null; post('jatekKesz', { jo: true }); return; } j.kezd = performance.now(); jatekUj(); }
    else { hang(130, 0.25, 0.35, 'sawtooth'); j = null; post('jatekKesz', { jo: false }); }
  },
  hivas(d) {
    clearTimeout(R.h); hang(990, 0.18, 0.25, 'triangle'); setTimeout(() => hang(1320, 0.3, 0.25, 'triangle'), 170);
    $('#hivas').replaceChildren(e('b', null, d.szoveg), e('span', null, d.hol), e('p', null, e('kbd', null, d.gomb), 'tablet'));
    be('#hivas', true); R.h = setTimeout(() => be('#hivas', false), 12000);
  },
  borton(d) {
    clearInterval(R.b); be('#borton', !!d.mp);
    if (!d.mp) return;
    const vege = Date.now() + d.mp * 1000, ir = () => { $('#borton b').textContent = ora(Math.max(0, (vege - Date.now()) / 1000)); };
    $('#borton span').textContent = d.ok ?? ''; ir(); R.b = setInterval(ir, 500);
  },
  riaszto(d) {
    clearInterval(sziren); sziren = null;
    if (!(d.ero > 0)) return;
    let n = 0; sziren = setInterval(() => hang(n++ % 2 ? 1480 : 1180, 0.24, 0.16 * d.ero, 'square'), 260);
  },
};
addEventListener('message', ({ data: d }) => { if (d && typeof d.r === 'string' && Object.hasOwn(R, d.r) && typeof R[d.r] === 'function') R[d.r](d); });
})();
