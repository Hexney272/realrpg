// Az öv hangjai és az ütközés képernyőhatása
(() => {
'use strict';
let ac;
const kell = () => { ac ??= new AudioContext(); if (ac.state === 'suspended') ac.resume(); return ac; };
// Rövid zaj szűrőn át: szövet súrlódása, csat kattanása
function zaj(mikor, hossz, frek, q, ero, felfut = 0.002) {
  const a = kell(), n = Math.ceil(a.sampleRate * hossz), b = a.createBuffer(1, n, a.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const s = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain(), t = a.currentTime + mikor;
  s.buffer = b; f.type = 'bandpass'; f.frequency.value = frek; f.Q.value = q;
  g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(ero, t + felfut); g.gain.exponentialRampToValueAtTime(0.0001, t + hossz);
  s.connect(f).connect(g).connect(a.destination); s.start(t);
}
function hang(mikor, hossz, frek, ero, fajta = 'sine') {
  const a = kell(), o = a.createOscillator(), g = a.createGain(), t = a.currentTime + mikor;
  o.type = fajta; o.frequency.value = frek;
  g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(ero, t + 0.008); g.gain.exponentialRampToValueAtTime(0.0001, t + hossz);
  o.connect(g).connect(a.destination); o.start(t); o.stop(t + hossz + 0.02);
}
const HANG = {
  huz: (e) => { zaj(0, 0.5, 2600, 0.8, e * 0.35, 0.12); zaj(0.3, 0.3, 3400, 1, e * 0.25, 0.08); },
  be: (e) => { zaj(0, 0.03, 3200, 2, e * 2.2); hang(0, 0.05, 1900, e * 0.4, 'triangle'); zaj(0.045, 0.04, 1700, 2, e * 2.6); },
  ki: (e) => { zaj(0, 0.035, 2100, 2, e * 2.4); hang(0, 0.04, 1300, e * 0.35, 'triangle'); zaj(0.08, 0.35, 3000, 0.8, e * 0.35, 0.03); },
  jelez: (e) => { for (const [m, f] of [[0, 988], [0.28, 784]]) { hang(m, 0.5, f, e * 0.45); hang(m, 0.3, f * 2, e * 0.12); } },
};
const u = document.getElementById('utes');
addEventListener('message', ({ data: d }) => {
  if (HANG[d?.hang] && d.ero > 0) HANG[d.hang](Math.min(1, d.ero));
  if (typeof d?.utes === 'number') u.animate([{ opacity: 0 }, { opacity: d.utes, offset: 0.04 }, { opacity: d.utes * 0.55, offset: 0.35 }, { opacity: d.utes * 0.7, offset: 0.5 }, { opacity: 0 }], { duration: 1800 + 2600 * d.utes, easing: 'ease-out' });
});
})();
