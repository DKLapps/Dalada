// ВРЕМЕННО: MapLibre Native (движок приложения) рисует новую карту: node native.js SPOTS OUT
const mbgl = require("@maplibre/maplibre-gl-native"), fs = require("fs"), sharp = require("sharp");
const spots = JSON.parse(process.argv[2]), out = process.argv[3], base = "http://127.0.0.1:8082";
mbgl.on("message", m => { if (m.severity !== "INFO" && !seen.has(m.text)) { seen.add(m.text); console.log("NATIVE", m.severity, m.class, m.text.slice(0, 200)); } });
const seen = new Set(), codes = {};
(async () => {
  for (const lang of ["ru", "kk", "en"]) {
    const map = new mbgl.Map({ ratio: 1, request: async (req, cb) => {
      try { const r = await fetch(req.url); codes[r.status] = (codes[r.status] || 0) + 1;
        if (r.status === 404 || r.status === 204) return cb(); if (!r.ok) return cb(new Error(req.url + " " + r.status));
        cb(null, { data: Buffer.from(await r.arrayBuffer()) }); } catch (e) { cb(e); } } });
    map.load(await (await fetch(`${base}/styles/liberty.${lang}.json`)).json());
    for (const s of lang === "ru" ? spots : spots.slice(0, 2)) {
      const px = await new Promise((ok, no) => map.render({ zoom: s.zoom, center: [s.lon, s.lat], width: 700, height: 760 }, (e, b) => e ? no(e) : ok(b)));
      await sharp(px, { raw: { width: 700, height: 760, channels: 4 } }).flatten({ background: "#fff" }).jpeg({ quality: 78 }).toFile(`${out}/native-${lang}-${s.name}.jpg`);
      console.log("DRAWN", lang, s.name);
    }
    map.release();
  }
  console.log("CODES", JSON.stringify(codes)); process.exit(0);
})().catch(e => { console.log("FAIL", e); process.exit(1); });
