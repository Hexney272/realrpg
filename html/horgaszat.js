// Horgászat: a fárasztás, a fogás lapja, a horgászközpont, a halpiac és a kincsesláda
(() => {
'use strict';
const { e, gomb, kuld, post, penz, szam, kep, lap, targy, zar, be, $ } = window.RR;
const l = (x) => (Array.isArray(x) ? x : Object.values(x ?? {}));
const kg = (n) => `${Number(n).toFixed(n < 10 ? 2 : 1).replace('.', ',')} kg`;
const hal = (id) => e('img', { src: `horgasz/${id}.webp`, alt: '', draggable: false, loading: 'lazy' });
let A = { halak: {}, fel: {}, ladak: {}, ritkasag: [], vizek: {}, esely: [] };

// Hangok ---------------------------------------------------------------------------------------------------------------
let ac;
function hang(f, ido, ero = 0.05, fajta = 'triangle', ig) {
  try {
    ac ??= new AudioContext();
    const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime;
    o.type = fajta; o.frequency.setValueAtTime(f, t); if (ig) o.frequency.exponentialRampToValueAtTime(ig, t + ido);
    g.gain.setValueAtTime(ero, t); g.gain.exponentialRampToValueAtTime(0.0001, t + ido);
    o.connect(g).connect(ac.destination); o.start(); o.stop(t + ido);
  } catch { /* hang nélkül is megy */ }
}

// Horgászat a víznél ---------------------------------------------------------------------------------------------------------
let h = null, teker = false, harc = null, kepkocka = 0, mozd = '';
const mozdit = (a) => { if (a !== mozd) { mozd = a; post('horgMozd', { a }); } };
function horg(d) {
  cancelAnimationFrame(kepkocka);
  harc = null; teker = false; h = d.all ? d : null;
  be('#horg', !!h); be('#hharc', false); be('#hfogas', false);
  const u = $('#uszo'); u.className = h ? h.all : '';
  if (!h) return;
  if (h.all === 'var') u.replaceChildren(e('i'), e('p', null, e('b', null, 'Kapásra vársz'), e('span', null, `${h.viz}, ${h.csali.toLowerCase()}`)));
  if (h.all === 'kapas') {
    hang(520, 0.18, 0.09, 'sine', 240);
    u.replaceChildren(e('i'), e('p', null, e('b', null, 'Kapás! Kattints!'), e('em', null, e('s'))));
    u.querySelector('s').animate([{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }], { duration: h.ms, fill: 'forwards' });
  }
  if (h.all === 'harc') kuzd();
  if (h.all === 'dont') fogas();
}
function kuzd() {
  harc = HorgHarc({ r: h.rk, kg: h.kg, orso: h.orso, zsinor: h.zsinor }); mozd = '';
  const b = $('#hharc'); be('#hharc', true);
  b.replaceChildren(e('div.hut', null, e('span', null, 'víz'), e('div.hvonal', null, e('i'), e('b')), e('span', null, 'part')), e('div.hfesz', null, e('div.hsav', null, e('i')), e('p')), e('p.hsug', null, 'Tartsd nyomva az egeret a tekeréshez. Ha kirohan, engedd el.'));
  const ut = b.querySelector('.hvonal i'), pt = b.querySelector('.hvonal b'), f = b.querySelector('.hsav i'), sz = b.querySelector('.hfesz p');
  let elozo = performance.now(), kat = 0;
  const lep = (most) => {
    if (!harc) return;
    let dt = Math.min(0.25, (most - elozo) / 1000); elozo = most;
    while (dt > 0) { harc.lep(Math.min(dt, 1 / 60), teker); dt -= 1 / 60; }
    ut.style.width = pt.style.left = harc.ut + '%'; f.style.left = harc.fesz + '%';
    const all = harc.rant > 0 ? 'rant' : harc.fesz > 80 ? 'sok' : harc.fesz < 15 ? 'laza' : 'jo';
    b.dataset.all = all;
    sz.textContent = { rant: 'Kirohan! Engedd!', sok: 'Mindjárt elszakad', laza: 'Laza a zsinór', jo: 'Jó a feszülés' }[all];
    if (teker && (kat += 1) % 7 === 0) hang(1500 + harc.fesz * 9, 0.02, 0.018, 'square');
    mozdit(teker ? (harc.fesz > 60 ? 'gyors' : 'teker') : 'tart');
    if (harc.vege) { const v = harc.vege; harc = null; be('#hharc', false); $('#uszo').className = ''; kuld('horgVeg', v === 'kifogva', v); hang(v === 'kifogva' ? 440 : 180, 0.35, 0.08, 'sine', v === 'kifogva' ? 880 : 70); return; }
    kepkocka = requestAnimationFrame(lep);
  };
  kepkocka = requestAnimationFrame(lep);
}
function fogas() {
  const x = $('#hfogas'), d = h;
  const dont = (t) => { if (h === d) { kuld('horgDont', t); be('#hfogas', false); } };
  x.className = `el be r${d.rk}`;
  x.replaceChildren(hal(d.hal), e('div.hadat', null, e('p.hrit', null, d.rit), e('h2', null, d.nev),
    e('p', null, [kg(d.kg), d.vedett ? 'védett faj' : `a halpiacon ${penz(d.ar)}`].join(', ')),
    (d.elso || d.rekord) && e('p.huj', null, d.elso ? 'Ilyet még nem fogtál' : 'Ez az eddigi legnagyobb'),
    d.vedett && e('p.hved', null, 'Ha megtartod és elkapnak vele, bírságot kapsz. A feketepiacon viszont keresik.'),
    e('div.hgombok', null, gomb(`Visszaengedem, +${Math.floor(d.xp * 1.5)} XP`, () => dont(false)), gomb(d.fer ? `Megtartom, +${d.xp} XP` : 'Nincs hely a táskádban', () => dont(true), true, !d.fer))));
}
$('#horg').addEventListener('mousedown', (x) => {
  if (x.button || !h) return;
  if (h.all === 'kapas' || h.all === 'var') { kuld('horgBevag'); if (h.all === 'kapas') h.all = 'be'; }
  if (h.all === 'harc') teker = true;
});
addEventListener('mouseup', () => { teker = false; });
addEventListener('blur', () => { teker = false; });
addEventListener('keydown', (k) => { if (h && k.key === 'Escape') { k.preventDefault(); h.all === 'dont' ? kuld('horgDont', true) : kuld('horgMegse'); } });

// Horgászközpont --------------------------------------------------------------------------------------------------------------
let d = null, ful = 'profil', fFajta = 'bot', viz = '', csdb = 10;
const K = (mit, ...a) => kuld(mit, d.hely, ...a);
const FEL = { bot: ['Botok', 'Gyakrabban akad rá ritka hal', (n) => `ritka halak +${szam(n * 4)}%`], orso: ['Orsók', 'Gyorsabban húzod ki', (n) => `behúzás +${n}%`], horog: ['Horgok', 'Több időd van bevágni', (n) => `bevágás +${n}%`],
  zsinor: ['Zsinórok', 'Lassabban feszül, nehezebben szakad', (n) => `teherbírás +${n}%`], csali: ['Csalik', 'Hamarabb harapnak. Dobásonként egy fogy.', (n) => `várakozás −${n}%`] };
const KEP = { tenger: ['Tenger', 'Ritkább halak a nyílt vízen és az öbölben'], folyo: ['Folyó', 'Ritkább halak folyókban és csatornákban'], to: ['Tó', 'Ritkább halak a tavakban'], mocsar: ['Mocsár', 'Ritkább halak a mocsárvidéken'],
  orr: ['Kincskereső', 'Szintenként 10%-kal gyakrabban akad ládára a horog'], alku: ['Alkudozó', 'Szintenként 2%-kal többet kapsz a halpiacon'] };
const FULEK = [['profil', 'Profil'], ['megbizas', 'Megbízások'], ['merules', 'Merülés'], ['felszereles', 'Felszerelés'], ['kepesseg', 'Képességek'], ['hatarozo', 'Halhatározó'], ['verseny', 'Verseny']];
const van = (f, id) => id === l(l(A.fel[f])[0])[0] || d.van?.[id];
const halLista = (k) => e('div.hkell', null, l(k).map(l).map(([id, db, v]) => e('div' + (v >= db ? '.megvan' : ''), { title: A.halak[id]?.nev }, hal(id), e('span', null, A.halak[id]?.nev), e('b', null, `${Math.min(v, db)}/${db}`))));

const LAP = {
  profil() {
    const sor = (cim, le, ...g) => e('div.sor', null, e('div.nev', null, e('b', null, cim), e('span', null, le)), ...g);
    return [
      e('div.hfel', null, Object.entries(FEL).map(([f, [n, , hat]]) => {
        const x = l(l(A.fel[f]).find((y) => l(y)[0] === d.fel[f]) ?? l(A.fel[f])[0]);
        return e('button', { type: 'button', on: { click: () => { ful = 'felszereles'; fFajta = f; rajzol(); } } }, f === 'csali' ? kep('csali_' + x[0]) : hal(x[0]), e('b', null, x[1]), e('span', null, f === 'csali' ? `${d.csalik?.[x[0]] ?? 0} db nálad` : x[3] ? hat(x[3]) : 'alap felszerelés'));
      })),
      !d.bot && sor('Horgászbot', 'Ezzel kezdődik minden. Orsó, horog és zsinór jár hozzá. Vedd elő az inventoryból, és állj a vízhez.', e('div.ar', null, penz(250)), gomb('Megveszem', () => K('horgVesz', 'egyeb', 'bot'), true)),
      !d.buvar && sor('Búvárfelszerelés', 'A merülésekhez kell. Az inventoryból használva nyolc percig elég a levegő.', e('div.ar', null, penz(900)), gomb('Megveszem', () => K('horgVesz', 'egyeb', 'buvar'))),
      sor('Csónakbérlés', `${A.csonak?.nev}, ${A.csonak?.perc} percre. Itt a parton teszik vízre.${d.csonak ? ' A mostani csónakodat ilyenkor visszaviszik.' : ''}`, e('div.ar', null, penz(A.csonak?.ar ?? 0)), gomb('Kibérelem', () => post('horgViz', { mit: 'csonak', hely: d.hely }))),
      e('h2', null, 'Legjobb fogásaid'),
      Object.keys(d.rekord ?? {}).length ? e('div.hrek', null, Object.entries(d.rekord).sort((a, b) => b[1] - a[1]).slice(0, 5).map(([id, k]) => e('div.r' + A.halak[id]?.r, null, hal(id), e('b', null, A.halak[id]?.nev), e('span', null, kg(k))))) : e('p.kmegj', null, 'Még nem fogtál semmit.'),
    ];
  },
  megbizas() {
    const m = d.megbizasom;
    return [
      m && e('div.hmegb.ez', null, e('div', null, e('b', null, m.nev), e('span', null, `Vidd ide: ${m.hova}`)), halLista(m.kell), e('div.ar', null, penz(m.ar)), gomb('Visszamondom', () => K('horgMegbizas', false))),
      l(d.megbizasok).map((x) => e('div.hmegb', null, e('div', null, e('b', null, x.nev), e('span', null, x.hova)), halLista(x.kell), e('div.ar', null, penz(x.ar)), gomb('Elvállalom', () => K('horgMegbizas', x.id), x.kesz, !!m))),
      e('p.kmegj', null, 'A halakat elvállalás után is kifoghatod, határidő nincs. Hárompercenként jön új megbízás.'),
    ];
  },
  merules() {
    const dij = (x) => { const y = l(x); return typeof y[0] === 'string' ? `${y[1] === y[2] ? y[1] : `${y[1]}–${y[2]}`} × ${targy(y[0]).nev}` : `${penz(y[0])}–${szam(y[1])}`; };
    return [
      d.merulok && e('div.sor', null, e('div.nev', null, e('b', null, d.merulok), e('span', null, 'Ezt a merülést vállaltad el, a térképen megtalálod a helyét.')), gomb('Lemondom', () => K('horgMerul', false))),
      l(d.merulesek).map((x) => e('div.sor', null, e('div.nev', null, e('b', null, x.nev), e('span', null, x.le)), e('div.hdij', null, e('b', null, dij(x.dij)), e('span', null, `${x.lada}% eséllyel egy hajósláda is`)),
        gomb('Elvállalom', () => post('horgViz', { mit: 'merul', hely: d.hely, id: x.id }), true, !!d.merulok || !d.buvar))),
      e('p.kmegj', null, d.buvar ? 'A hely a kikötő közelében lesz. Úszva is eléred, csónakkal gyorsabb. Merülés előtt vedd fel a búvárfelszerelést.' : 'Merüléshez búvárfelszerelés kell, a Profil lapon veheted meg.'),
    ];
  },
  felszereles() {
    const [, le, hat] = FEL[fFajta], csali = fFajta === 'csali';
    return [
      e('div.fulek.hful', null, Object.entries(FEL).map(([f, [n]]) => e('button' + (f === fFajta ? '.ez' : ''), { type: 'button', on: { click: () => { fFajta = f; rajzol(true); } } }, n))),
      e('div.hle', null, e('p', null, le), csali && e('div.hdb', null, 'Egyszerre', [10, 25, 50, 100].map((n) => e('button' + (n === csdb ? '.ez' : ''), { type: 'button', on: { click: () => { csdb = n; rajzol(); } } }, n)))),
      e('div.hbolt', null, l(A.fel[fFajta]).map(l).map(([id, nev, ar, h2, sz]) => {
        const enyem = csali ? (d.csalik?.[id] ?? 0) > 0 : van(fFajta, id), ez = d.fel[fFajta] === id, tilt = d.szint < sz;
        return e('div' + (ez ? '.ez' : tilt ? '.tilt' : ''), null, csali ? kep('csali_' + id) : hal(id), e('div', null, e('b', null, nev), e('span', null, h2 ? hat(h2) : 'alap'), csali && enyem && e('span', null, `${d.csalik[id]} db nálad`)),
          tilt ? e('em', null, `${sz}. szinttől`) : [csali || !enyem ? gomb(penz(csali ? ar * csdb : ar), () => K('horgVesz', fFajta, id, csali ? csdb : 1), !csali) : null, enyem && (ez ? e('em', null, 'Ezt használod') : gomb('Ezt használom', () => K('horgFel', fFajta, id)))]);
      })),
    ];
  },
  kepesseg: () => [e('p.kmegj', null, d.pont ? `${d.pont} elosztható képességpontod van.` : 'Nincs elosztható pontod. Szintenként kapsz egyet.'),
    Object.entries(KEP).map(([k, [n, le]]) => {
      const v = d.kep?.[k] ?? 0, es = A.esely.length && ['tenger', 'folyo', 'to', 'mocsar'].includes(k) ? l(l(A.esely)[v]) : null;
      return e('div.hkep', null, e('div.nev', null, e('b', null, n), e('span', null, le)), es && e('div.hes', null, es.map((x, i) => x > 0 && e('i.r' + (i + 1), { style: `flex:${Math.max(x, 2.5)}`, title: `${A.ritkasag[i]}: ${String(x).replace('.', ',')}%` }))),
        e('ol', null, [1, 2, 3, 4, 5].map((i) => e('li' + (i <= v ? '.van' : '')))), gomb('Fejlesztem', () => K('horgKep', k), true, !d.pont || v >= 5));
    }),
    e('div.hjel', null, l(A.ritkasag).map((n, i) => e('span.r' + (i + 1), null, n)))],
  hatarozo() {
    const s = Object.entries(A.halak).filter(([, x]) => !viz || l(x.viz).includes(viz)).sort((a, b) => a[1].r - b[1].r || a[1].ar - b[1].ar), fogott = s.filter(([id]) => d.rekord?.[id]).length;
    return [
      e('div.fulek.hful', null, [['', 'Mind'], ...Object.entries(A.vizek)].map(([v, n]) => e('button' + (v === viz ? '.ez' : ''), { type: 'button', on: { click: () => { viz = v; rajzol(true); } } }, n)), e('span', null, `${fogott} / ${s.length} fajt fogtál ki`)),
      e('div.hhal', null, s.map(([id, x]) => { const r = d.rekord?.[id]; return e(`div.r${x.r}${r ? '' : '.nincs'}`, { title: l(x.viz).map((v) => A.vizek[v]).join(', ') }, hal(id), e('b', null, x.nev), e('span', null, x.vedett ? 'védett' : penz(x.ar)), e('em', null, r ? kg(r) : 'még nem fogtad')); })),
    ];
  },
  verseny() {
    const v = d.verseny;
    if (!v) return [e('p.kures', null, 'Most nincs kiírt verseny.')];
    const perc = Math.max(0, Math.round((v.mikor - v.most) / 60));
    return [e('div.hvers', null, e('div', null, e('span', null, v.fut ? 'Most zajlik' : 'Következő verseny'), e('h1', null, v.fut ? v.hely : v.ido), e('p', null, v.fut ? '' : `${v.hely}, ${perc >= 60 ? `${Math.floor(perc / 60)} óra ` : ''}${perc % 60} perc múlva`)),
        e('div.hkassza', null, e('b', null, penz(v.kassza)), e('span', null, `a kasszában, ${v.db} nevező`))),
      e('ol.hdijak', null, l(v.oszt).map((o, i) => e('li', null, e('span', null, `${i + 1}. hely`), e('b', null, penz(Math.floor(v.kassza * o)))))),
      e('p.kmegj', null, `${v.perc} percig tart. Minden kifogott hal pontot ér a helyszín közelében, a ritkább többet. Legalább ${v.kell} nevező kell, különben elmarad és visszakapod a díjat.`),
      v.nevezett ? e('p.hnev', null, 'Neveztél. Tíz perccel a kezdés előtt szólunk.') : gomb(`Nevezek, ${penz(v.dij)}`, () => K('horgNevez'), true, v.fut)];
  },
};
function rajzol(fel) {
  const x = $('#horgasz'), regi = fel ? 0 : x.querySelector('.sorok')?.scrollTop ?? 0, sav = d.ig ? ((d.xp - d.tol) / (d.ig - d.tol)) * 100 : 100;
  x.replaceChildren(
    e('header', null, e('div', null, e('h1', null, d.nev), e('p', null, `${szam(d.db)} kifogott hal`)), e('div.jobb', null, e('b', null, `${d.szint}. szint`), e('span', null, d.ig ? `${szam(d.xp)} / ${szam(d.ig)} XP` : `${szam(d.xp)} XP`), e('div.xp', null, e('i', { style: `width:${sav}%` })))),
    e('nav', null, FULEK.map(([id, n]) => e('button' + (id === ful ? '.ez' : ''), { type: 'button', on: { click: () => { ful = id; rajzol(true); } } }, n, id === 'kepesseg' && d.pont > 0 && e('i', null, d.pont)))),
    e('div.sorok', null, LAP[ful]()),
    e('footer', null, e('span.esc', null, `Nálad ${penz(d.cash)}, a számládon ${penz(d.bank)}`), gomb('Bezárás', () => zar())));
  x.querySelector('.sorok').scrollTop = regi;
}

// Halpiac ------------------------------------------------------------------------------------------------------------------------
function piac(p) {
  const t = l(p.lista), ossz = t.filter((x) => x.n.startsWith('hal_')).reduce((a, x) => a + x.ar * x.db, 0);
  lap({ cim: p.nev, alcim: 'Halat és vízből előkerült holmit veszünk', jobb: [penz(t.reduce((a, x) => a + x.ar * x.db, 0)), 'körülbelül ennyit ér'],
    sorok: t.length ? [t.map((x) => e('div.sor', null, kep(x.n), e('div.nev', null, e('b', null, targy(x.n).nev), e('span', null, `${x.db} db${x.le ? ', ebből most sokat hoznak, olcsóbb' : ''}`)), e('div.ar', null, penz(x.ar)), gomb('Eladom', () => kuld('halElad', p.hely, x.n)))), p.vedett && e('p.kmegj', null, 'A védett halat itt nem veszik át.')]
      : [e('p.kures', null, p.vedett ? 'A védett halat itt nem veszik át.' : 'Nincs nálad semmi, amit megvennének. Gyere vissza hallal.')],
    gombok: gomb('Az összes halat eladom', () => kuld('halElad', p.hely, true), true, !ossz) });
}

// Kincsesláda -----------------------------------------------------------------------------------------------------------------------
// A szerver már eldöntötte, mi van benne; a szalag oda áll meg.
function kincs(k) {
  const lada = A.ladak[k.lada], t = l(lada.tartalom).map(l), ossz = t.reduce((a, x) => a + x[3], 0), kapott = l(k.kapott).map(l);
  const veletlen = () => { let n = Math.random() * ossz; for (const x of t) if ((n -= x[3]) <= 0) return x; return t[0]; };
  const db = (x) => (x[1] === x[2] ? x[1] : `${x[1]}–${x[2]}`);
  const szalagok = kapott.map(([j, n, mennyi]) => {
    const s = e('div.kszalag'); const cel = 38;
    for (let i = 0; i < 44; i++) { const x = i === cel ? t[j - 1] : veletlen(); s.append(e(`div.r${x[4]}${i === cel ? '.nyert' : ''}`, null, kep(x[0]), i === cel && e('b', null, n === 'money' || n === 'black_money' ? penz(mennyi) : mennyi > 1 ? `${mennyi} db` : ''))); }
    return { s, cel, r: t[j - 1][4], n, mennyi };
  });
  const also = e('div.kalso');
  const esely = e('div.kesely', null, [1, 2, 3, 4, 5].map((r) => { const x = t.filter((y) => y[4] === r), sz = x.reduce((a, y) => a + y[3], 0) / ossz * 100; return x.length > 0 && e('div.r' + r, null, e('h3', null, A.ritkasag[r - 1], e('em', null, `${sz.toFixed(sz < 10 ? 1 : 0).replace('.', ',')}%`)), x.map((y) => e('span', { title: db(y) }, kep(y[0]), targy(y[0]).nev))); }));
  $('#kincs').replaceChildren(e('header', null, e('div', null, e('h1', null, k.nev), e('p', null, kapott.length > 1 ? `${kapott.length} dolog van benne` : 'Nézzük, mi van benne'))), e('div.kgep' + (szalagok.length > 1 ? '.tobb' : ''), null, szalagok.map((x) => e('div.kablak', null, x.s))), also, esely);
  let kesz = false;
  const vege = () => {
    if (kesz) return; kesz = true;
    const leg = Math.max(...szalagok.map((x) => x.r));
    $('#kincs').classList.add('kesz');
    [0, 4, 7, 12, 16].slice(0, leg).forEach((f, i) => setTimeout(() => hang(330 * 2 ** (f / 12), 0.4, 0.06, 'triangle'), i * 90));
    also.replaceChildren(e('p', null, szalagok.map((x, i) => [i > 0 && ', ', e('b.r' + x.r, null, x.n === 'money' || x.n === 'black_money' ? `${penz(x.mennyi)}${x.n === 'money' ? '' : ' fekete pénz'}` : `${x.mennyi > 1 ? x.mennyi + ' × ' : ''}${targy(x.n).nev}`)])), gomb('Elrakom', () => zar(), true));
    kuld('kincsKesz');
  };
  $('#kincs').classList.remove('kesz');
  requestAnimationFrame(() => szalagok.forEach((x, i) => {
    const c = x.s.children, sz = c[1].offsetLeft - c[0].offsetLeft, hely = x.cel * sz + c[0].offsetWidth / 2 - x.s.parentNode.offsetWidth / 2 + (Math.random() - 0.5) * c[0].offsetWidth * 0.7;
    const ido = (matchMedia('(prefers-reduced-motion: reduce)').matches ? 300 : 5200) + i * 1300;
    const a = x.s.animate([{ transform: 'translateX(0)' }, { transform: `translateX(${-hely}px)` }], { duration: ido, easing: 'cubic-bezier(.08,.72,.12,1)', fill: 'forwards' });
    let utolso = 0;
    const figyel = () => { if (kesz || !$('#kincs').classList.contains('be')) return; const p = a.effect.getComputedTiming().progress; const n = Math.floor((hely * (p ?? 1)) / sz); if (n !== utolso) { utolso = n; hang(900, 0.025, 0.03, 'square'); } if (a.playState === 'running') requestAnimationFrame(figyel); };
    figyel();
    a.finished.then(() => { x.s.classList.add('all'); hang(260 + x.r * 90, 0.3, 0.07, 'sine'); if (i === szalagok.length - 1) vege(); }).catch(() => {});
  }));
}

// Verseny állása a képernyő szélén
let vTimer;
function versenySav(v) {
  clearInterval(vTimer); be('#hverseny', !!v);
  if (!v) return;
  const vege = Date.now() + v.hatra * 1000, ora = e('span');
  const ir = () => { const m = Math.max(0, Math.round((vege - Date.now()) / 1000)); ora.textContent = `${Math.floor(m / 60)}:${String(m % 60).padStart(2, '0')}`; };
  $('#hverseny').replaceChildren(e('h2', null, 'Horgászverseny', ora), e('ol', null, l(v.lista).map((x) => e('li' + (x.nev === v.en ? '.en' : ''), null, e('span', null, x.nev), e('b', null, x.pont)))));
  ir(); vTimer = setInterval(ir, 1000);
}

window.HorgaszLap = { nyit(x) { if (!x.friss) ful = ful === 'hatarozo' ? 'profil' : ful; d = x; rajzol(!x.friss); }, piac, kincs };
const R = { horg, horgAdat(x) { A = { ...x, esely: l(x.esely) }; }, horgHol(x) { const u = $('#uszo').style; u.left = `${x.x * 100}%`; u.top = `${x.y * 100}%`; }, horgVerseny: (x) => versenySav(x.v) };
addEventListener('message', ({ data: x }) => { if (x && Object.hasOwn(R, x.r ?? '')) R[x.r](x); });
})();
