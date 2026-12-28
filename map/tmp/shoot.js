// ВРЕМЕННО: node shoot.js '[{"name","lat","lon","zoom"}]' OUT — снимки «было» (8081) и «стало» (8082)
const puppeteer = require("puppeteer-core"), fs = require("fs");
const spots = JSON.parse(process.argv[2]), out = process.argv[3];
(async () => {
  const b = await puppeteer.launch({ executablePath: "/usr/bin/google-chrome", args: ["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
  for (const s of spots) for (const [k, port] of [["was", 8081], ["now", 8082]]) {
    const p = await b.newPage(); await p.setViewport({ width: 700, height: 760 }); await p.bringToFront();
    p.on("pageerror", e => console.log("ERR", s.name, k, String(e).slice(0, 200)));
    await p.goto(`http://127.0.0.1:${port}/`);
    await p.setContent('<body style="margin:0"><div id=m style="width:700px;height:760px"></div>');
    await p.addScriptTag({ path: require.resolve("maplibre-gl/dist/maplibre-gl.js") });
    const errors = await p.evaluate((s, port) => new Promise(done => {
      const errors = [];
      const map = new maplibregl.Map({ container: "m", style: `http://127.0.0.1:${port}/styles/liberty.ru.json`, center: [s.lon, s.lat], zoom: s.zoom, attributionControl: false, fadeDuration: 0, preserveDrawingBuffer: true });
      map.on("error", e => { if (!/404/.test(e.error.message)) errors.push(e.error.message.slice(0, 150)); });
      map.on("idle", () => done(errors)); setTimeout(() => done(errors.concat("timeout")), 60000);
    }), s, port);
    if (errors.length) console.log("MAP", s.name, k, [...new Set(errors)].slice(0, 5));
    await p.screenshot({ path: `${out}/${s.name}-${k}.jpg`, type: "jpeg", quality: 78 });
    await p.close();
  }
  await b.close();
})();
