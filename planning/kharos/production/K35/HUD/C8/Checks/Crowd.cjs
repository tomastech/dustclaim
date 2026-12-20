// Launch entirely new browser processes. No storageState, persistent profile, local server or shared preview.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { chromium } = require(process.env.PLAYWRIGHT_CORE || path.resolve(".umpire/node_modules/playwright-core"));
const root = fs.realpathSync("build/web");
assert(root.startsWith("/private/tmp/"), "run this inside the staged scratch project");
const origin = "http://127.0.0.1:" + process.env.PORT;
let checkpoint = "";
async function run(variant) {
  const b = await chromium.launch({channel: "chrome", args:["--enable-unsafe-swiftshader"]});
  try {
    const page = await b.newPage({viewport:{width:1440,height:960},serviceWorkers:"block"});
    await page.addInitScript(text=>{window.k33Probe="disposable";window.k33Checkpoint=text;},variant==="resume"?checkpoint:"");
    console.log("CASE",variant,b.version());
    const errors = [];
    page.on("pageerror",err=>{errors.push(String(err));console.error(err)});
    page.on("console",m=>{
      if (/^(BOOT |WINDOW |SEEDED |LIGHT |K33FAIL)|ERROR|WARNING|GPU|GL /.test(m.text())) console.log(m.text());
      if (/ERROR|K33FAIL/.test(m.text())) errors.push(m.text());
    });
    const result = page.waitForEvent("console",{predicate:m=>/^(LIGHT |SEEDED |K33FAIL)|SCRIPT ERROR/.test(m.text()),timeout:45000});
    await page.goto(origin+"/#"+variant);
    const line = (await result).text();
    assert.deepEqual(errors,[]);
    if (variant==="seed") {
      assert(line.startsWith("SEEDED "));
      checkpoint=await page.evaluate(()=>window.k33Checkpoint);
      const {world}=JSON.parse(checkpoint);
      assert.equal(world.seed,173);
      assert.equal(world.planet.biome,0);
    } else {
      assert(line.startsWith("LIGHT "));
      const [tag,kharos,max,lag,lit,count,shots,median,p95,p99] = JSON.parse(line.slice(6));
      assert.equal(tag,"#"+variant);
      assert.equal(kharos,true);
      assert(count>=30 && count<=40);
      assert(shots>0);
      if(variant.includes("fast"))assert(lit.length>0);
      console.log("SUMMARY",JSON.stringify({variant,max,median,p95,p99,lights:lit.length,shots,count}));
    }
  } finally { await b.close(); }
}
(async()=>{
  const cases=process.argv.slice(2);
  for(const name of (cases.length?cases:["crowd","crowd-fast","crowd-fast-storm"])) {
    assert(["crowd","crowd-fast","crowd-fast-storm"].includes(name));
    if(name==="resume") await run("seed");
    await run(name);
  }
})().catch(err=>{console.error(err);process.exitCode=1;});

