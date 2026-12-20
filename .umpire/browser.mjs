import { chromium } from "playwright-core";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { mkdirSync, writeFileSync } from "node:fs";

// Exercise the exported game on the running preview. No mouse moves on the phone:
// they clear the synthetic hover left by a tap and mask the stuck tooltip.
async function phoneCheck(page, output, errors, changedPixels, desktop = false) {
  const inspect = async (label, menu) => {
    await page.waitForTimeout(label === "PhoneBuild0" ? 2100 : 900);
    const png = await page.screenshot({ scale: "css" });
    if (output) {
      mkdirSync(output, { recursive: true });
      writeFileSync(join(output, label + ".png"), png);
    }
    const { width, height } = page.viewportSize();
    const state = await page.evaluate(async image => {
      const box = document.querySelector("#canvas").getBoundingClientRect();
      const bounds = [innerWidth, innerHeight, visualViewport.width, visualViewport.height,
        visualViewport.scale, box.width, box.height, devicePixelRatio];
      const bmp = await createImageBitmap(await (await fetch("data:image/png;base64," + image)).blob());
      const { width: w, height: h } = bmp;
      const ctx = new OffscreenCanvas(w, h).getContext("2d");
      ctx.drawImage(bmp, 0, 0);
      bmp.close();
      const data = ctx.getImageData(0, 0, w, h).data;
      const portrait = h > w;
      const scale = portrait ? w / 450 : h / 750;
      // Sample the construction header above the deck, away from moving icons.
      // The tooltip has a distinctive solid gold 32-unit rule at its top left.
      const top = Math.floor(h - (portrait ? 324 : w < 900 ? 282 : 228) * scale);
      const deck = h - (portrait ? 138 : w < 900 ? 126 : 94) * scale;
      let dark = 0, total = 0, tip = false;
      for (let y = top; y < deck; y++) {
        let run = 0;
        for (let x = Math.floor(w * (portrait ? 0.19 : 0.58)); x < w - 12; x++) {
          const i = (y * w + x) * 4;
          const r = data[i], g = data[i + 1], b = data[i + 2];
          run = r > 238 && g > 193 && g < 224 && b > 118 && b < 153 ? run + 1 : 0;
          if (run >= 22 * scale) tip = true;
          if (y < top + 25 * scale && x > w * 0.36) {
            total++;
            if (r < 35 && b > r + 4) dark++;
          }
        }
      }
      // The Resume button and armed command stripe use the same orange.
      const orange = (x, y1, y2) => {
        for (let y = y1; y < y2; y++) {
          let hits = 0;
          for (let dx = -13; dx <= 13; dx++) {
            const i = (y * w + x + dx) * 4;
            if (data[i] > 220 && data[i + 1] > 130 && data[i + 1] < 190 && data[i + 2] < 125) hits++;
          }
          if (hits > 22) return true;
        }
        return false;
      };
      return { bounds, tray: dark > total * 0.65, tip,
        paused: orange(344, 82, 155), moving: orange(259, 319, 350) };
    }, png.toString("base64"));
    const { bounds, tray, tip } = state;
    const expected = [width, height, width, height, 1, width, height, desktop ? 1 : 2];
    if (bounds.some((v, i) => Math.abs(v - expected[i]) > 0.01))
      errors.push(label + " viewport " + JSON.stringify(bounds));
    if (menu !== undefined && tray !== menu) errors.push(label + " construction tray " + tray);
    if (menu !== undefined && tip !== (desktop && !menu)) errors.push(label + " tooltip " + tip);
    return state;
  };
  if (desktop) {
    await page.mouse.click(984, 687);
    await page.waitForTimeout(1000);
    await page.mouse.move(1005, 699);
    await inspect("DesktopBuildHover", false);
    await page.mouse.click(1005, 699);
    await inspect("DesktopBuildOpen", true);
    return;
  }
  await inspect("PhoneSetup");
  await page.touchscreen.tap(265, 813);
  await inspect("PhoneLanding", false);
  await page.touchscreen.tap(320, 60);
  if (!(await inspect("PhonePaused", false)).paused) errors.push("Pause did not show Resume");
  // This is the card hidden by the old Build tooltip. The portrait must change
  // to placement and return to the same selection when the order is cancelled.
  const identity = () => page.screenshot({ clip: { x: 52, y: 738, width: 145, height: 32 }, scale: "css" });
  const selected = await identity();
  const session = await page.context().newCDPSession(page);
  const surface = () => page.screenshot({ scale: "css", clip: { x: 91, y: 354, width: 215, height: 150 } });
  const fingers = async (type, touchPoints) => {
    await session.send("Input.dispatchTouchEvent", { type, touchPoints });
    await page.waitForTimeout(70);
  };
  const pinch = async (label, start, end, lift) => {
    const pair = span => [0,1].map(id => ({ id, x:195 + (id - 0.5) * span, y:434 }));
    const current = await identity(), before = await surface();
    await fingers("touchStart", [pair(start)[0]]);
    await fingers("touchStart", pair(start));
    for (let i = 1; i <= 6; i++) await fingers("touchMove", pair(start + (end - start) * i / 6));
    if (lift < 0) await fingers("touchCancel", []);
    else {
      await fingers("touchEnd", [pair(end)[lift]]);
      await fingers("touchEnd", []);
    }
    await inspect(label);
    if (await changedPixels(current, await identity()) > 10) errors.push(label + " lost the pending order");
    if (await changedPixels(before, await surface()) < 4000) errors.push(label + " did not move the camera");
  };
  await page.touchscreen.tap(30, 803);
  await inspect("PhoneMoveArmed");
  if (await changedPixels(selected, await identity()) < 40) errors.push("Move button did not arm");
  await pinch("PhoneSpread", 120, 204, 0);
  await pinch("PhonePinch", 204, 120, 1);
  const ground = await surface();
  await page.touchscreen.tap(361, 500);
  await page.waitForTimeout(450);
  if (await changedPixels(ground, await surface()) < 2000) errors.push("Zoom button did not move the camera");
  await page.touchscreen.tap(361, 546);
  await page.touchscreen.tap(30, 803);
  await page.touchscreen.tap(251, 752);
  await inspect("PhoneConstruction", true);
  await page.touchscreen.tap(331, 682);
  await inspect("PhoneOutpost", false);
  if (await changedPixels(selected, await identity()) < 300) errors.push("Outpost did not enter placement");
  await pinch("PhonePlacementCancel", 120, 190, -1);
  await page.touchscreen.tap(195, 800);
  await inspect("PhoneCancel", false);
  if (await changedPixels(selected, await identity()) > 10) errors.push("Cancel lost the selection");
  const rates = new Set();
  for (let i = 0; i < 3; i++) {
    await page.touchscreen.tap(275, 60);
    await page.waitForTimeout(350);
    const glyph = await page.screenshot({ clip: { x: 265, y: 52, width: 20, height: 16 } });
    rates.add(glyph.toString("base64"));
  }
  if (rates.size !== 3) errors.push("Speed did not cycle three rates");
  await page.touchscreen.tap(320, 60);
  const sizes = [[390,844],[844,390],[390,844],[780,360],[360,780],[667,375],[375,667],[390,844]];
  for (const [i, [width, height]] of sizes.entries()) {
    await page.setViewportSize({ width, height });
    const state = await inspect("Phone" + i + "-" + width, false);
    if (i === 0 && state.paused) errors.push("Resume did not dismiss pause");
    if (i === 1) {
      await page.touchscreen.tap(259, 356);
      if (state.moving || !(await inspect("PhoneMove", false)).moving) errors.push("Move did not arm");
    }
    if (i === 0 || i === 1 || i === sizes.length - 1) {
      const build = width === 390 ? [251, 752] : [707, 356];
      await page.touchscreen.tap(...build);
      await inspect("PhoneBuild" + i, true);
      await page.touchscreen.tap(...build);
      await inspect("PhoneClosed" + i, false);
    }
  }
}

async function safeCheck(page, output, boot, changedPixels) {
  const session = await page.context().newCDPSession(page);
  const view = async (label, width, height, top, right, bottom, left, cold = false) => {
    await page.setViewportSize({width, height});
    await session.send("Emulation.setSafeAreaInsetsOverride", {
      insets: {top, right, bottom, left, topMax:top, rightMax:right, bottomMax:bottom, leftMax:left}
    });
    if (cold) await boot();
    await page.waitForTimeout(600);
    const metrics = await page.evaluate(() => {
      const c = document.querySelector("#canvas"), box = c.getBoundingClientRect();
      return [box.x, box.y, box.width, box.height, c.width, c.height, visualViewport.scale];
    });
    const w = width - left - right, h = height - top - bottom;
    if (metrics.some((v,i) => v !== [left, top, w, h, w*2, h*2, 1][i]))
      throw new Error(label + " unsafe or stretched canvas " + JSON.stringify(metrics));
    await capture(label);
  };
  const capture = async label => {
    if (!output) return;
    mkdirSync(output, {recursive:true});
    await page.screenshot({path:join(output, label + ".png"), scale:"css"});
  };
  const tap = async (x,y) => {
    await page.touchscreen.tap(x,y);
    await page.waitForTimeout(450);
  };
  const clip = (x,y,width,height) => page.screenshot({scale:"css", clip:{x,y,width,height}});
  const portrait = () => clip(51,704,145,32);
  await view("SafeCold",390,844,47,0,34,0,true);
  // The final download callback can arrive after the landing screen has closed.
  await page.evaluate(() => window.onProgress(1, 1));
  await tap(265,779);
  await page.waitForTimeout(650);
  await tap(320,107);
  const selected = await portrait();
  await tap(251,718);
  await capture("SafeBuild");
  await tap(331,648);
  const preview = await portrait();
  if (await changedPixels(selected,preview) < 300) throw new Error("Cannot arm Outpost inside safe area");
  await view("SafeWide",844,390,0,47,21,47);
  const ground = () => clip(328,100,218,162);
  const far = await ground();
  await tap(772,208);
  if (await changedPixels(far,await ground()) < 4000) throw new Error("Inset zoom missed");
  await tap(772,250);
  await view("SafeReturn",390,844,47,0,34,0);
  if (await changedPixels(preview,await portrait()) > 10) throw new Error("Rotation lost placement");
  await tap(195,768);
  if (await changedPixels(selected,await portrait()) > 10) throw new Error("Cancel missed");
  await tap(30,768);
  await view("SafeBottom",390,844,0,0,24,0);
  await view("SafeMove",320,698,40,0,29,0);
  const stripe = () => clip(15,565,118,6);
  const aim = async (label, cancel) => {
    const finger = async (type, touchPoints) => {
      await session.send("Input.dispatchTouchEvent", {type, touchPoints});
      await page.waitForTimeout(120);
    };
    await finger("touchStart", [{x:167,y:440,id:0}]);
    await finger("touchMove", [{x:247,y:391,id:0}]);
    await capture(label);
    await finger(cancel ? "touchCancel" : "touchEnd", []);
    await page.waitForTimeout(220);
  };
  const order = await stripe();
  await aim("TouchMoveAim",true);
  if (await changedPixels(order,await stripe()) > 10) throw new Error("Canceled drag lost Move");
  await tap(102,587);
  await capture("SafeAttack");
  const attack = await stripe();
  if (await changedPixels(order,attack) < 100) throw new Error("Move and Attack did not switch");
  await aim("TouchAttackAim",false);
  await capture("TouchAttackOrder");
  if (await changedPixels(attack,await stripe()) < 50) throw new Error("Attack drag still armed");
  await tap(42,587);
  if (await changedPixels(order,await stripe()) > 10) throw new Error("Attack drag lost selection");
  await tap(42,587);
  await view("SafeReset",320,698,0,0,0,0);
  await view("SafePortrait",390,844,47,0,34,0);
  const balance = () => clip(7,107,44,16);
  const credits = await balance();
  await tap(251,718);
  await tap(148,581);
  await tap(74,389);
  await capture("SafeSite");
  if (await changedPixels(credits,await balance()) > 10) throw new Error("Site preview spent credits");
  await tap(195,768);
  await capture("SafeRefinery");
  if (await changedPixels(credits,await balance()) < 12) throw new Error("Placement tap missed the shelf");
}

// Instrument the test response only. Count shortages at the audio device's render
// quantum, since animation frame timings alone miss short interruptions.
async function monitorMix(page) {
  await page.addInitScript(() => {
    const load = Worklet.prototype.addModule;
    Worklet.prototype.addModule = async function (url, ...args) {
      if (!/index\.audio\.worklet\.js/.test(url)) return load.call(this, url, ...args);
      const source = await (await fetch(url)).text();
      const check = "if (this.output.data_left() >= chunk) {";
      if (!source.includes(check)) throw new Error("Godot audio worklet signature changed");
      const body = source.replace(check, `
        if (this.output.data_left() < chunk) this.missing = (this.missing || 0) + output[0].length;
        if (currentFrame % 2048 === 0)
          this.port.postMessage({cmd:"mix_probe", time:currentFrame / sampleRate, lost:(this.missing || 0) / sampleRate});
        ${check}`);
      const probe = URL.createObjectURL(new Blob([body], { type: "text/javascript" }));
      try { return await load.call(this, probe, ...args); }
      finally { URL.revokeObjectURL(probe); }
    };
    window.AudioWorkletNode = class extends window.AudioWorkletNode {
      constructor(...args) {
        super(...args);
        this.port.addEventListener("message", event => {
          if (event.data.cmd !== "mix_probe") return;
          event.stopImmediatePropagation();
          window.mix = event.data;
        });
        this.port.start();
      }
    };
  });
}

async function checkHitches(page, titan, slow) {
  if (titan) {
    await page.mouse.click(668, 36);
    await page.mouse.click(1090, 313);
    await page.mouse.click(1115, 389);
  } else await page.mouse.click(100, 400); // Wake Web Audio on the backdrop, clear of Practice.
  await page.waitForTimeout(900);
  await page.evaluate(() => {
    if (!window.mix) throw new Error("Missing browser audio telemetry");
    window.before = window.mix;
    window.tasks = [];
    new PerformanceObserver(list => {
      for (const task of list.getEntries()) window.tasks.push(Math.round(task.duration));
    }).observe({ type: "longtask" });
  });
  await page.mouse.click(984, 687);
  await page.mouse.move(350, 530);
  await page.waitForTimeout(2900);
  if (!slow) {
    for (let i = 0; i < 2; i++) {
      await page.mouse.click(911, 25);
      await page.waitForTimeout(230);
    }
    await page.mouse.move(350, 530);
  }
  await page.waitForTimeout(19500);
  const report = await page.evaluate(() => ({
    seconds: window.mix?.time - window.before?.time,
    missingMs: Math.round(1000 * (window.mix?.lost - window.before?.lost)),
    longTasksMs: window.tasks
  }));
  console.log(JSON.stringify(report));
  if (!(report.seconds >= 21) || report.missingMs >= 50 || report.longTasksMs.length)
    throw new Error("Check audio worklet and main thread stalls on an idle machine");
}

async function check() {
  const battle = process.argv[2] === "--battle";
  const sentry = process.argv[2] === "--sentry";
  const phone = process.argv[2] === "--phone";
  const safe = process.argv[2] === "--safe";
  const pages = process.argv[2] === "--pages";
  if (!battle && !sentry && !pages) execFileSync("python3", [join(import.meta.dirname, "game.py"), "preview"]);
  const output = process.env.UMPIRE_VERIFICATION_OUTPUT_DIR || process.env.UMPIRE_E2E_OUTPUT_DIR;
  const browser = await chromium.launch({ channel: "chrome", args: ["--enable-unsafe-swiftshader"] });
  let page;
  try {
    const errors = [];
    const open = async (options = { viewport: { width: 1200, height: 750 } }) => {
      page = await browser.newPage(options);
      page.on("pageerror", e => errors.push(String(e)));
      page.on("console", m => {
        if (m.type() === "error" || /SCRIPT ERROR/.test(m.text())) errors.push(m.text());
      });
    };
    if (phone || safe) await open({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
    else if (sentry) await open({ viewport: { width: 450, height: 760 }, hasTouch: true });
    else await open();
    if (sentry) {
      const events = [];
      page.on("console", m => { if (m.text().startsWith("SENTRY ")) events.push(m.text().slice(7)); });
      const step = async (label, count) => {
        for (let i = 0; i < 250 && !events.length && !errors.length; ++i) await page.waitForTimeout(100);
        if (!events.length || errors.length) throw new Error(errors.join("\n") || "No view for " + label);
        const info = JSON.parse(events.shift());
        if (info.view !== label || info.reports !== count || (label === "crawler" && (info.x !== 41 || info.y !== 42)))
          throw new Error("Wrong target " + JSON.stringify(info));
        if (output) {
          mkdirSync(output, {recursive: true});
          await page.screenshot({path: join(output, "Sentry-" + label + ".png")});
        }
      };
      await page.goto("http://127.0.0.1:" + Number(process.argv[3]) + "/");
      await step("alerts", 2);
      await page.touchscreen.tap(302, 196);
      await step("crawler", 1);
      await page.keyboard.press("Comma");
      await step("core", 0);
      await page.mouse.click(302, 116);
      await step("breach", 0);
      if (events.shift() !== "done" || errors.length) throw new Error("Lost orders or selection " + errors.join("\n"));
      console.log("SENTRY Build, tap, comma, breach and retained commands passed");
      return;
    }
    if (battle) {
      const report = page.waitForEvent("console", { predicate: msg => msg.text().startsWith("BATTLE "), timeout: 85000 });
      await page.goto("http://127.0.0.1:" + Number(process.argv[3]) + "/");
      const stats = JSON.parse((await report).text().slice(7));
      if (errors.length || !(stats.peak_shots > 0 && stats.frame_ms > 0)) throw new Error(errors.join("\n") || "No live fire");
      if (stats.peak_wakes <= 0 || stats.peak_wakes > 40 * 12) throw new Error("Missing or excessive wheel wakes " + JSON.stringify(stats));
      if (stats.pairs_under_2m !== 0) throw new Error("Overlapping hulls at frame 174 " + JSON.stringify(stats));
      const captures = process.env.UMPIRE_E2E_OUTPUT_DIR || output;
      if (captures) {
        mkdirSync(captures, { recursive: true });
        let volley;
        for (const zoom of [stats.zoom, 86]) for (const motion of [true, false]) {
          const rendered = page.waitForEvent("console", { predicate: msg => msg.text().startsWith("BATTLE_FRAME "), timeout: 5000 });
          await page.keyboard.press("Period");
          const view = JSON.parse((await rendered).text().slice("BATTLE_FRAME ".length));
          volley ??= view;
          if (view.zoom !== zoom || view.motion !== motion || view.clock !== volley.clock ||
              view.units !== stats.units || view.shots !== volley.shots || !view.shots)
            throw new Error("Battle capture lost the measured volley " + JSON.stringify(view));
          if (!motion && view.wakes) throw new Error("Wheel wakes in reduced motion");
          const name = "Battle" + zoom + "Motion" + (motion ? "On" : "Off");
          await page.screenshot({path: join(captures, name + ".png")});
          await page.screenshot({path: join(captures, name + "Gray.png"), style: "canvas { filter: grayscale(1) !important; }"});
        }
        if (errors.length) throw new Error(errors.join("\n"));
      }
      console.log("BATTLE " + JSON.stringify(stats));
      return;
    }
    const fieldMeters = [[565, 6, 280, [27, 35, 45]]];
    const activeOrder = x => [x, 664, 30, [255, 171, 85]];
    // Software WebGL on a hosted runner can take several seconds per frame.
    const frame = async (label, active, inactive = [], timeout = pages ? 60000 : 15000) => {
      if (pages) console.time(label);
      await page.mouse.move(36, 67);
      const end = Date.now() + timeout;
      do {
        await page.waitForTimeout(timeout > 60000 ? 1000 : 120);
        const png = await page.screenshot();
        const matches = await page.evaluate(async ({ image, active, inactive }) => {
          const bitmap = await createImageBitmap(await (await fetch("data:image/png;base64," + image)).blob());
          const ctx = new OffscreenCanvas(bitmap.width, bitmap.height).getContext("2d", { willReadFrequently: true });
          ctx.drawImage(bitmap, 0, 0);
          bitmap.close();
          const filled = ([x, y, span = 1, rgb]) => {
            const [r, g, b] = ctx.getImageData(x, y, 1, 1).data;
            if (span > 1) {
              const edge = ctx.getImageData(x, y, span, 1).data;
              for (let i = 4; i < edge.length; i += 4)
                if (edge[i] !== r || edge[i + 1] !== g || edge[i + 2] !== b) return false;
            }
            if (rgb) return [r, g, b].every((v, i) => Math.abs(v - rgb[i]) <= 2);
            if (r > 245 && g >= 200 && g < 213 && b >= 120 && b < 139) return true;
            return r > 230 && g > 125 && g < 185 && b < 115;
          };
          return active.every(filled) && !inactive.some(filled);
        }, { image: png.toString("base64"), active, inactive });
        if (output) {
          mkdirSync(output, { recursive: true });
          writeFileSync(join(output, label + ".png"), png);
        }
        if (matches) {
          if (pages) console.timeEnd(label);
          return png;
        }
      } while (Date.now() < end);
      throw new Error("Unexpected active controls in " + label);
    };
    const click = async (x, y) => {
      await page.mouse.click(x, y);
      await page.waitForTimeout(120);
    };
    const key = async k => {
      await page.keyboard.press(k);
      await page.waitForTimeout(150);
    };
    const changedPixels = (first, last) => page.evaluate(async images => {
      const [a, b] = await Promise.all(images.map(async image => {
        const bmp = await createImageBitmap(await (await fetch("data:image/png;base64," + image)).blob());
        const ctx = new OffscreenCanvas(bmp.width, bmp.height).getContext("2d");
        ctx.drawImage(bmp, 0, 0);
        const bytes = ctx.getImageData(0, 0, bmp.width, bmp.height).data;
        bmp.close();
        return bytes;
      }));
      let changed = 0;
      for (let i = 0; i < a.length; i += 4)
        if (Math.max(Math.abs(a[i]-b[i]), Math.abs(a[i+1]-b[i+1]), Math.abs(a[i+2]-b[i+2])) > 2) changed++;
      return changed;
    }, [first, last].map(png => png.toString("base64")));
    const origin = "http://127.0.0.1:" + (pages ? Number(process.argv[3]) : 8078);
    const base = origin + (pages ? "/dustclaim/" : "/");
    if (pages) {
      await page.route("**/*", route => route.request().url().startsWith(base) ? route.continue() : route.abort());
      page.on("requestfailed", request => errors.push("Failed to load " + request.url()));
      page.on("response", response => {
        if (response.status() >= 400) errors.push(response.status() + " " + response.url());
        if (response.url().endsWith(".wasm") && !response.headers()["content-type"]?.startsWith("application/wasm"))
          errors.push("Incorrect WebAssembly media type");
      });
    }
    const boot = async () => {
      await page.goto(base);
      await page.waitForSelector("#status", { state: "hidden", timeout: pages ? 90000 : 30000 });
      await page.waitForTimeout(650);
    };
    if (process.argv.includes("--hitches")) {
      await monitorMix(page);
      await boot();
      await checkHitches(page, process.argv.includes("--titan"), process.argv.includes("--1x"));
      if (errors.length) throw new Error(errors.join("\n"));
      return;
    }
    if (safe) {
      await safeCheck(page, output, boot, changedPixels);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("SAFE cold launch, placement, rotation, zoom, dynamic insets, canceled Move and issued Attack passed");
      return;
    }
    await boot();
    if (phone) {
      await phoneCheck(page, output, errors, changedPixels);
      await page.goto("about:blank");
      await open();
      await boot();
      await phoneCheck(page, output, errors, changedPixels, true);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("PHONE pinch, both lift orders, touch cancellation, zoom keys, eight viewport states, Pause, speed, Move, Build, Outpost, Cancel and desktop hover passed");
      return;
    }
    await frame("Setup", [[949, 674]]);
    if (process.argv.includes("--still")) {
      const stable = async (label, x, y, width, height) => {
        await frame(label, [[522, 83, 136]]);
        await page.waitForTimeout(420);
        const first = await page.screenshot({clip: {x, y, width, height}});
        await page.waitForTimeout(2400);
        const last = await page.screenshot({clip: {x, y, width, height}});
        const count = await changedPixels(first, last);
        console.log(label, count, "changed pixels of", width * height);
        if (count) throw new Error("Unwanted decorative motion in " + label);
      };
      for (const mode of ["Original", "Frontier"]) {
        if (mode === "Frontier") {
          await boot();
          await key("f");
        }
        await click(287, 224);
        await click(984, 687);
        await frame(mode + "Landing", fieldMeters);
        await key("p");
        await stable(mode + "Ground", 685, 135, 135, 120);
        for (let i = 0; i < 9; i++) await key("-");
        await stable(mode + "Mist", 914, 205, 172, 140);
      }
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Paused ground and fog stable in both campaigns");
      return;
    }
    if (process.argv.includes("--field")) {
      const held = [522, 83, 136];
      for (const zone of ["Sable", "Oris"]) {
        if (zone === "Oris") await boot();
        await key("f");
        await key("8");
        await frame(zone + "Survey", [[797, 115, 80]]);
        if (zone === "Oris") await click(555, 613);
        await click(986, 656);
        await frame(zone + "Setup", [[949, 674]]);
        await click(984, 687);
        const landing = await frame(zone + "Landing", fieldMeters);
        const highlights = await page.evaluate(async data => {
          const image = await createImageBitmap(await (await fetch("data:image/png;base64," + data)).blob());
          const ctx = new OffscreenCanvas(image.width, image.height).getContext("2d");
          ctx.drawImage(image, 0, 0);
          image.close();
          const white = (x, y, w, h) => {
            const pixels = ctx.getImageData(x, y, w, h).data;
            let count = 0;
            for (let i = 0; i < pixels.length; i += 4)
              if (Math.min(pixels[i], pixels[i + 1], pixels[i + 2]) >= 250) count++;
            return count;
          };
          const hull = ctx.getImageData(522, 433, 114, 82).data;
          let orange = 0, ceramic = 0;
          for (let i = 0; i < hull.length; i += 4) {
            const r = hull[i], g = hull[i + 1], b = hull[i + 2];
            if (r >= 210 && g >= 55 && g <= 148 && b < 73) orange++;
            if (r >= 195 && g >= 170 && b >= 138 && b <= 225) ceramic++;
          }
          return {hq: white(365, 195, 220, 216), rover: white(522, 433, 115, 82), dish: white(890, 266, 136, 128), orange, ceramic};
        }, landing.toString("base64"));
        console.log(zone + " clipped highlights and rover paint", highlights);
        if (highlights.orange < 200 || highlights.ceramic < 400 || highlights.rover > 100)
          throw new Error(zone + " rover lost faction trim or panel detail");
        await key("0");
        await key("v");
        await click(907, 552);
        await page.waitForTimeout(420);
        await key("p");
        await frame(zone + "Order", [held]);
        for (let i = 0; i < 9; i++) await key("-");
        await frame(zone + "Overview", [held]);
      }
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Two Frontier landings, rover order and strategic zoom captured in Chrome");
      return;
    }
    if (process.argv.includes("--flight")) {
      const land = async () => {
        await key("f");
        await click(984, 687);
        await frame("Landing", fieldMeters);
        await key("p");
      };
      const entries = () => page.screenshot({clip:{x:760, y:288, width:388, height:310}});
      const review = async name => {
        await key("7");
        await frame("Claim", [[790, 116, 52]]);
        await click(1093, 204);
        await frame(name, [[785, 636, 120]]);
        return entries();
      };
      await land();
      await click(910, 24);
      await click(910, 24);
      await key("i");
      await click(1081, 574);
      await frame("FlightAuto", [[1009, 560]]);
      await key("i");
      await frame("FirstResult", [[790, 116, 52], [785, 636, 120]], [], 280000);
      await click(878, 647);
      await frame("NextLanding", fieldMeters);
      await key("p");
      const archive = await review("Voyage");
      await key("ArrowRight");
      await frame("CurrentLanding", [[785, 636, 120]]);
      if (!await changedPixels(archive, await entries())) throw new Error("Cannot return to the current landing");
      await key("ArrowLeft");
      await frame("PastLanding", [[785, 636, 120]]);
      if (await changedPixels(archive, await entries())) throw new Error("Cannot return to the archived landing");
      await page.setViewportSize({width:450, height:760});
      await frame("CompactVoyage", [[42, 403, 60]]);
      await page.setViewportSize({width:1200, height:750});
      await boot();
      await frame("Reboot", [[949, 674]]);
      await land();
      // The translucent panel picks up the new terrain. Compare glyphs with the still-frame tolerance.
      if (await changedPixels(archive, await review("RecoveredVoyage"))) throw new Error("Flight log changed after browser reload");
      if (errors.length) throw new Error(errors.join("\n"));
      await click(845, 645);
      const recover = [570, 692, 70];
      await frame("DeadDrop", [[790, 116, 52], recover]);
      await page.setViewportSize({width:450, height:760});
      await frame("CompactDrop", [[42, 403, 60], [348, 337, 66]]);
      await click(380, 349);
      await page.setViewportSize({width:1200, height:750});
      await frame("DropRoute", fieldMeters);
      await click(910, 24);
      await click(910, 24);
      await key("p");
      await key("7");
      await frame("DropRecovered", [[790, 116, 52]], [recover], 45000);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Full Auto settlement, transfer, flight log, reload, compact dispatch and dead drop pickup passed in Chrome");
      return;
    }
    if (process.argv.includes("--siege")) {
      await key("f");
      await key("8");
      await frame("Sector", [[797, 115, 80]]);
      await key("ArrowLeft");
      await key("Enter");
      await frame("SiegeSetup", [[949, 674]]);
      await click(984, 687);
      await frame("SiegeOpening", fieldMeters);
      await key("p");
      await click(910, 24);
      await click(910, 24);
      await key("i");
      await click(1081, 574);
      await frame("SiegeAuto", [[1009, 560]]);
      await key("i");
      // The uplink moves below the higher-priority threat card during simultaneous alerts.
      const deadline = Date.now() + 180000;
      let locate = 0;
      while (!locate && Date.now() < deadline) {
        await page.waitForTimeout(900);
        const row = await page.screenshot({clip:{x:20, y:80, width:337, height:205}});
        locate = await page.evaluate(async data => {
          const image = await createImageBitmap(await (await fetch("data:image/png;base64," + data)).blob());
          const ctx = new OffscreenCanvas(image.width,image.height).getContext("2d");
          ctx.drawImage(image, 0, 0);
          image.close();
          const ink = (x,y,w,h,red,green,blue) => {
            const pixels = ctx.getImageData(x,y,w,h).data;
            let n = 0;
            for (let i=0; i<pixels.length; i+=4) {
              if (Math.abs(pixels[i]-red)+Math.abs(pixels[i+1]-green)+Math.abs(pixels[i+2]-blue)<48) n++;
            }
            return n;
          };
          if (ink(120,55,87,14,255,171,85)>20 && ink(266,35,60,14,255,171,85)>18) return 132;
          for (const y of [85,159]) {
            if (ink(263,y+13,60,16,255,206,132)>38 && ink(42,y+13,190,16,255,242,217)>72) return y+102;
          }
          return 0;
        },row.toString("base64"));
        if (output) writeFileSync(join(output, "Watch.png"),row);
      }
      await key("p");
      await frame("SiegeAlarm", [[522, 83, 136]]);
      if (!locate) throw new Error("No launch warning during Siege");
      const field = () => page.screenshot({clip:{x:420,y:180,width:440,height:330}});
      const before = await field();
      await click(301,locate);
      await frame("SiegeLocate", [[522,83,136]]);
      if (await changedPixels(before,await field()) < 12000) throw new Error("Locate did not center on the charged post");
      await page.setViewportSize({width:450,height:760});
      await frame("SiegeCompact", []);
      await key("7");
      await frame("SiegeClaim", [[42,403,60]]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Siege launch warning, paused Locate and compact Claim passed in Chrome");
      return;
    }
    if (process.argv.includes("--stars")) {
      await key("f");
      await key("8");
      await frame("Sector", [[797, 115, 80]]);
      await key("ArrowRight");
      await key("ArrowRight");
      await key("Enter");
      await frame("StarSetup", [[949, 674]]);
      await click(984, 687);
      await frame("StarField", fieldMeters);
      await key("0");
      await click(910, 24);
      await click(910, 24);
      await key("7");
      const claim = [790, 116, 52];
      const heart = [867, 453], wing = [998, 453], tail = [1130, 453];
      await frame("StarMap", [claim, heart, wing, tail]);
      await page.setViewportSize({width:450, height:760});
      await frame("CompactStars", [[42, 403, 60], [138, 606]]);
      await click(67, 614);
      await page.setViewportSize({width:1200, height:750});
      await frame("StarRoute", fieldMeters);
      await key("7");
      await frame("HeartRecovered", [claim, wing, tail], [heart], 18000);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("STARS Morrow Fall opened, compact Heart order returned a reading");
      return;
    }
    if (process.argv.includes("--frontier")) {
      await key("f");
      await frame("FrontierSetup", [[949, 674]]);
      await key("8");
      await frame("FrontierGalaxy", [[797, 115, 80]]);
      await click(986, 656);
      await frame("Destination", [[949, 674]]);
      await click(984, 687);
      await frame("FrontierField", fieldMeters);
      await key("p");
      await key("7");
      await frame("Charter", [[790, 116, 52]]);
      await page.setViewportSize({width:450, height:760});
      await frame("CompactCharter", [[42, 403, 60]]);
      await key("7");
      await page.setViewportSize({width:1200, height:750});
      await frame("Holding", [[522, 83, 136]]);
      await click(910, 24);
      await click(910, 24);
      await key("p");
      await page.waitForTimeout(12500);
      await key("9");
      await key("p");
      await frame("Transmission", [[522, 83, 136]]);
      // Both numbered shortcuts sit on dark buttons. A gold Sundial marker can lie beneath one of them.
      const options = async () => {
        const sample = await page.screenshot({clip:{x:1138,y:258,width:33,height:88}});
        return page.evaluate(async data => {
          const image = await createImageBitmap(await (await fetch("data:image/png;base64," + data)).blob());
          const ctx = new OffscreenCanvas(image.width, image.height).getContext("2d");
          ctx.drawImage(image, 0, 0);
          image.close();
          const pixels = ctx.getImageData(0, 0, 33, 88).data;
          const gold = [0, 0];
          let dark = 0;
          for (let i = 0; i < pixels.length; i += 4) {
            if (pixels[i] < 60 && pixels[i+1] < 65 && pixels[i+2] < 75) dark++;
            if (pixels[i] > 220 && pixels[i+1] > 155 && pixels[i+1] < 225 && pixels[i+2] < 160)
              gold[Number(i >= pixels.length / 2)]++;
          }
          return dark > 2000 && gold.every(count => count > 10);
        }, sample.toString("base64"));
      };
      if (!await options()) throw new Error("Missing radio choices");
      await key("7");
      await frame("HeldTape", [[790, 116, 52]]);
      await key("7");
      await frame("RestoredTape", [[522, 83, 136]]);
      if (!await options()) throw new Error("Opening World discarded the radio decision");
      await key("1");
      await frame("Answered", [[522, 83, 136]]);
      if (await options()) throw new Error("Missing dispatch response");
      await key("7");
      await frame("Recorded", [[790, 116, 52]]);
      await click(1093, 204);
      await frame("RadioLog", [[785, 636, 120]]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Frontier galaxy, launch, live charter at two widths and a radio decision passed");
      return;
    }
    if (process.argv.includes("--motion")) {
      const sample = async (x, y, width, height) => page.screenshot({clip: {x, y, width, height}});
      const moving = async (name, clip, expected) => {
        await page.mouse.move(36, 67);
        await page.waitForTimeout(360);
        const first = await sample(...clip);
        await page.waitForTimeout(440);
        const second = await sample(...clip);
        if (first.equals(second) === expected) throw new Error("Unexpected motion in " + name);
        if (output) writeFileSync(join(output, name + ".png"), await page.screenshot());
      };
      await moving("Flight", [80, 260, 470, 240], true);
      await click(287, 224);
      await moving("Still", [80, 260, 470, 240], false);
      await key("8");
      await frame("StillGalaxy", [[797, 115, 80]]);
      await moving("StillGlobe", [249, 167, 224, 240], false);
      const chartCrop = [250, 169, 220, 226];
      const scan = await sample(...chartCrop);
      await key("s");
      if (scan.equals(await sample(...chartCrop))) throw new Error("Scanner did not change surface view");
      await click(52, 104);
      if (!scan.equals(await sample(...chartCrop))) throw new Error("Scanner did not restore the orbital view");
      await key("Escape");
      await click(287, 224);
      await key("8");
      await frame("Orbit", [[797, 115, 80]]);
      await moving("Spin", [249, 167, 224, 240], true);
      await key("Escape");
      await click(984, 687);
      await frame("Landing", fieldMeters);
      await key("p");
      await key("b");
      const held = [522, 83, 136];
      await frame("Construction", [held]);
      await click(904, 584);
      await page.mouse.move(613, 389);
      await page.waitForTimeout(320);
      if (output) writeFileSync(join(output, "TurretRange.png"), await page.screenshot());
      await key("Escape");
      await key("c");
      await page.mouse.move(672, 404);
      await page.waitForTimeout(240);
      if (output) writeFileSync(join(output, "Aim.png"), await page.screenshot());
      const attacking = activeOrder(490);
      await frame("Attack", [held, attacking]);
      await key("Escape");
      await frame("Restored", [held], [attacking]);
      const title = async () => {
        // Compare only the ivory heading. Animated terrain is visible through the glass.
        const image = await sample(...(page.viewportSize().width === 450 ? [66, 637, 174, 23] : [269, 679, 141, 22]));
        const mask = await page.evaluate(async data => {
          const bitmap = await createImageBitmap(await (await fetch("data:image/png;base64," + data)).blob());
          const ctx = new OffscreenCanvas(bitmap.width, bitmap.height).getContext("2d");
          ctx.drawImage(bitmap, 0, 0);
          const pixels = ctx.getImageData(0, 0, bitmap.width, bitmap.height).data;
          bitmap.close();
          const bits = [];
          for (let i = 0; i < pixels.length; i += 4)
            bits.push(Number(pixels[i] > 220 && pixels[i+1] > 200 && pixels[i+2] > 160));
          return bits;
        }, image.toString("base64"));
        if (!mask.includes(1)) throw new Error("Missing unit title");
        return Buffer.from(mask);
      };
      const rover = await title();
      await click(39, 98);
      await frame("ClearField", [held]);
      await click(439, 322);
      await frame("Core", [held]);
      if ((await title()).equals(rover)) throw new Error("Core did not replace rover orders");
      await page.mouse.move(449, 689);
      await page.waitForTimeout(460);
      if (output) writeFileSync(join(output, "Upgrade.png"), await page.screenshot());
      await click(39, 98);
      await click(1059, 632);
      const scout = await title();
      if (scout.equals(rover)) throw new Error("Unit portrait did not switch selection");
      await page.keyboard.down("Shift");
      await click(1106, 632);
      await page.keyboard.up("Shift");
      await frame("Fleet", [held]);
      const combined = await title();
      await click(1012, 632);
      await frame("Army", [held]);
      const all = await title();
      if (combined.equals(scout) || combined.equals(rover) || combined.filter((v, i) => v !== all[i]).length > 8)
        throw new Error("Shift-click should select both rovers and the saboteur together");
      await page.setViewportSize({width: 450, height: 760});
      await frame("CompactFleet", [[374, 103, 44]]);
      const compactArmy = await title();
      await click(371, 602);
      await frame("CompactPick", [[374, 103, 44]]);
      if (compactArmy.equals(await title())) throw new Error("Compact portrait did not change selection");
      const closed = await sample(37, 442, 122, 94);
      await click(290, 651);
      await frame("CompactBuild", [[300, 635, 15]], [[374, 103, 44]]);
      const construction = await sample(37, 442, 122, 94);
      if (construction.equals(closed)) throw new Error("Missing compact blueprints");
      await key("Escape");
      await click(407, 653);
      await frame("CompactRoster", [], [[374, 103, 44]]);
      if (construction.equals(await sample(37, 442, 122, 94))) throw new Error("Owned roster did not replace blueprints");
      if (errors.length) throw new Error(errors.join("\n"));
      console.log(JSON.stringify({actual: "Landing, reduced motion, scanner, turret preview, order cancellation and combined fleet selection passed in Chrome"}));
      return;
    }
    if (process.argv.includes("--galaxy")) {
      const survey = [797, 115, 80], unlocks = [990, 115, 80];
      await click(116, 225);
      await frame("Galaxy", [survey], [unlocks]);
      await click(555, 613);
      await page.mouse.move(368, 314);
      await page.mouse.down();
      await page.mouse.move(447, 324, {steps: 8});
      await page.mouse.up();
      await frame("Vesper", [survey], [unlocks]);
      await click(1033, 134);
      await frame("Unlocks", [unlocks], [survey]);
      await page.setViewportSize({ width: 450, height: 760 });
      await frame("CompactUnlocks", [[247, 395, 75]], [[46, 395, 75]]);
      await click(100, 415);
      await frame("CompactGalaxy", [[46, 395, 75]], [[247, 395, 75]]);
      await click(224, 713);
      await frame("CompactDestination", [[322, 726, 20]]);
      await page.setViewportSize({ width: 1200, height: 750 });
      await frame("Destination", [[949, 674]]);
      await key("Enter");
      await frame("RiftLanding", fieldMeters);
      await key("7");
      await frame("RiftAtlas", [[783, 116, 88]]);
      await key("8");
      await frame("InOrbit", [survey], [unlocks]);
      await key("u");
      await frame("Career", [unlocks], [survey]);
      await key("Escape");
      await key("Escape");
      await frame("BackOnRift", fieldMeters, [unlocks]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log(JSON.stringify({actual: "Galaxy, unlocks, compact selection, Vesper landing and in-game chart passed in Chrome"}));
      return;
    }
    if (process.argv.includes("--pilot") || process.argv.includes("--signals")) await click(666, 36);
    await key("Enter");
    await frame("Field", fieldMeters);
    await key("p");
    const frozen = [522, 83, 136];
    if (pages) {
      await frame("Paused", [frozen]);
      await key("b");
      const build = [985, 679, 30];
      await frame("Construction", [frozen, build]);
      await key("Escape");
      await frame("Cancelled", [frozen], [build]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log("Pages subpath, landfall, pause, construction and cancel passed");
      return;
    }
    if (process.argv.includes("--planet")) {
      await key("7");
      const missions = [783, 116, 88], output = [913, 116, 88];
      await frame("World", [missions], [output]);
      await click(1079, 126);
      await frame("Technology", [[1046, 116, 88]], [missions, output]);
      await click(947, 126);
      await frame("Standings", [output], [missions]);
      await click(833, 572);
      await frame("Share", [output]);
      await click(1090, 644);
      await frame("ConfirmConflict", [output, [1011, 636]]);
      await click(847, 125);
      await page.setViewportSize({ width: 450, height: 760 });
      await frame("CompactWorld", [[51, 403, 84]]);
      await click(366, 418);
      await frame("CompactTech", [[314, 403, 84]], [[51, 403, 84]]);
      await click(232, 418);
      await frame("CompactStandings", [[185, 403, 84]], [[51, 403, 84]]);
      await click(90, 418);
      await page.setViewportSize({ width: 1200, height: 750 });
      await frame("ResumeExpedition", [missions]);
      await click(960, 386);
      await frame("AwayTeam", [frozen], [missions]);
      await key("p");
      await frame("Journey", fieldMeters, [frozen]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log(JSON.stringify({actual: "Campaign, world chart, pooling, conflict confirmation and expedition dispatch passed in Chrome"}));
      return;
    }
    if (process.argv.includes("--pilot")) {
      await key("6");
      await frame("PausedAtDesk", [[920, 85]]);
      await key("Escape");
      await frame("PausedAtSundial", [frozen]);
      await key("3");
      await click(840, 367);
      await click(893, 405);
      await click(1081, 405);
      await click(1081, 405);
      await frame("CyberOrders", [frozen, [826, 359]]);
      await page.setViewportSize({ width: 450, height: 760 });
      await frame("CompactCyberOrders", [[77, 315]]);
      await page.setViewportSize({ width: 1200, height: 750 });
      await frame("DesktopCyber", [frozen]);
      await key("3");
      await key("i");
      await frame("AutoFromPause", [frozen, [828, 560]]);
      await click(1070, 99);
      await click(944, 371);
      await frame("HoldTalks", [frozen, [936, 369]]);
      await click(1090, 569);
      await frame("AutoRunning", [[1009, 560]], [frozen]);
      await key("i");
      await frame("AwaitingApproval", [[1134, 6, 32]], [frozen], 24000);
      await key("6");
      await frame("InterceptApproval", [[733, 518], [1030, 140]]);
      await page.setViewportSize({ width: 450, height: 760 });
      await frame("CompactApproval", [[34, 621], [317, 414]]);
      await click(99, 630);
      await frame("ApprovedLink", [[246, 327]]);
      await frame("Debrief", [[317, 414]], [[246, 327], [34, 621]], 14000);
      await key("Escape");
      await page.setViewportSize({ width: 1200, height: 750 });
      await frame("PastSundial", fieldMeters, [frozen, [1134, 6, 32]]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log(JSON.stringify({ actual: "Full Auto resumed Sundial, requested approval and completed the intercept in Chrome" }));
      return;
    }
    if (process.argv.includes("--signals")) {
      const resume = [920, 85];
      const listen = [59, 540];
      const abort = [380, 540];
      const watch = [1030, 140];
      await key("6");
      await frame("Intercept", [resume], [listen, abort, watch]);
      await click(640, 154);
      await click(81, 459);
      await frame("Signals", [resume, listen, [54, 446]], [abort, watch]);
      await click(120, 551);
      await frame("Transmitting", [resume, abort], [listen]);
      await click(406, 551);
      await frame("Aborted", [resume, listen], [abort]);
      await click(1105, 147);
      await frame("Watch", [resume, listen, watch]);
      await page.setViewportSize({ width: 450, height: 760 });
      await frame("CompactSignals", [[266, 76], [48, 327], [317, 414]]);
      await click(85, 335);
      await frame("CompactTransmit", [[246, 327]], [[48, 327]]);
      await click(298, 85);
      await frame("Report", [[317, 414]], [[266, 76], [246, 327], [48, 327]]);
      await key("Escape");
      await page.setViewportSize({ width: 1200, height: 750 });
      await frame("ReturnToMap", fieldMeters);
      await click(1145, 32);
      await frame("Reopened", [watch], [resume, listen, abort]);
      await click(1098, 92);
      await frame("Shell", [], [watch]);
      await page.keyboard.type("ops");
      await key("Enter");
      await frame("ConsoleOps", [watch]);
      if (errors.length) throw new Error(errors.join("\n"));
      console.log(JSON.stringify({ actual: "Signal Desk controls, watch, abort, report and shell passed in Chrome" }));
      return;
    }
    const approve = [52, 275];
    await click(177, 190);
    await frame("Plans", [approve]);
    await click(195, 284);
    await frame("Redirect", [], [approve]);
    await key("Escape");
    await frame("Review", [approve]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("CompactPlans", [[35, 290]]);
    await page.setViewportSize({ width: 1200, height: 750 });
    await key("2");
    await key("i");
    const full = [1009, 560];
    const pause = [248, 180];
    const high = [[1126, 163], [1126, 266], [1126, 471]];
    const choices = [...high, [1000, 368]];
    await frame("Assisted", [[828, 560], [1047, 171]], [full, pause]);
    await click(950, 97);
    await click(1147, 165);
    await click(1147, 265);
    await click(850, 368);
    await click(850, 490);
    await click(1034, 490);
    const review = [150, 179];
    await frame("Standing", [[826, 359], [826, 480], [1007, 480], review], [[918, 480], [1099, 480]]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("CompactStanding", [[77, 315], [77, 415], [259, 415]]);
    await page.setViewportSize({ width: 1200, height: 750 });
    const slot = [827, 187];
    const save = [1053, 440];
    const apply = [827, 477];
    await key("4");
    await frame("NewSlot", [slot, save], [apply]);
    await click(893, 448);
    await page.keyboard.press("ControlOrMeta+a");
    await page.keyboard.type("Fortify", { delay: 32 });
    await click(1090, 448);
    await frame("Presets", [slot, apply], [save]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("CompactPresets", [[77, 190], [77, 441]]);
    await page.setViewportSize({ width: 1200, height: 750 });
    await frame("DesktopPresets", [slot, apply, review]);
    await click(1095, 159);
    await frame("Standard", [slot, apply], [review]);
    await click(913, 485);
    await frame("Applied", [slot, apply, review]);
    await key("2");
    await frame("Required", [approve, [55, 134]]);
    await key("3");
    await click(1057, 265);
    await click(850, 368);
    await click(1090, 100);
    await frame("OrdersSaved", [review, [828, 560]], [full, pause]);
    await click(1070, 99);
    await frame("Normal", [[1064, 163], [1064, 266], [1064, 368], [1064, 471]], choices);
    for (const [x, y] of choices) await click(x, y);
    await click(1081, 574);
    await frame("Priorities", [full, ...choices], [pause, frozen]);
    await key("p");
    await key("0");
    await frame("Paused", [full, pause]);
    await key("0");
    await frame("Resumed", [full, ...choices], [pause]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("Compact", [[374, 171], [374, 246], [249, 321], [374, 396], [261, 470]]);
    await click(331, 487);
    await page.setViewportSize({ width: 1200, height: 750 });
    await frame("Takeover", [[828, 560], ...choices], [full, pause]);
    await key("i");
    await key("p");
    await key("v");
    await frame("Move", [activeOrder(430)]);
    await click(635, 535);
    await key("i");
    await frame("Returned", [[828, 560], [1047, 171]], [full]);
    await key("p");
    await key("2");
    await frame("Approve", [approve]);
    await click(86, 284);
    await frame("Approved", fieldMeters, [approve]);
    await boot();
    await click(1122, 616);
    await frame("PresetSetup", [[949, 674]]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("CompactSetup", [[322, 725, 12]]);
    await page.setViewportSize({ width: 1200, height: 750 });
    await frame("DesktopSetup", [[949, 674]]);
    await key("Enter");
    await frame("PresetLoaded", [review]);
    await key("p");
    await key("3");
    await frame("PresetRules", [[826, 359], [826, 480], [1007, 480], review]);
    await click(1147, 165);
    await key("3");
    const alert = [36, 351];
    await frame("Warning", [alert, review]);
    await click(165, 365);
    await frame("Resolve", [[826, 359], [1007, 480]]);
    await key("4");
    const second = [1009, 187];
    await frame("Changed", [second, save], [slot, apply]);
    await click(893, 448);
    await page.keyboard.press("ControlOrMeta+a");
    await page.keyboard.type("Hold funds", { delay: 32 });
    await click(1090, 448);
    await frame("Second", [second, apply], [slot, save]);
    await click(870, 194);
    await frame("Recalled", [slot, apply]);
    await click(920, 488);
    await frame("Switched", [alert, slot, apply, review]);
    await click(1095, 159);
    await frame("Unblocked", [slot], [alert, review]);
    await click(1080, 194);
    await click(1100, 489);
    await frame("ConfirmDelete", [second, [1052, 480]]);
    await click(1100, 489);
    await frame("Deleted", [second, save], [apply, [1052, 480]]);
    const low = [1005, 329];
    const pin = [828, 508];
    const revert = [1009, 508];
    await click(1017, 157);
    await click(1151, 225);
    await click(1151, 334);
    await click(1143, 393);
    await click(1143, 393);
    await frame("SwitchRules", [], [low, pin, revert, review]);
    await key("p");
    await frame("AutoSwitch", [low, revert, review], [pin]);
    await page.setViewportSize({ width: 450, height: 760 });
    await frame("CompactSwitch", [[254, 329], [258, 455]], [[77, 455]]);
    await click(305, 462);
    await frame("CompactOverride", [[77, 455]], [[254, 329], [258, 455]]);
    await page.setViewportSize({ width: 1200, height: 750 });
    await frame("Override", [pin], [low, revert, review]);
    await click(884, 502);
    await frame("RulesResumed", [low, revert, review], [pin]);
    await click(1068, 102);
    await frame("TemporaryPreset", [slot, apply, review]);
    await click(1132, 158);
    await key("5");
    await frame("ManualOverride", [pin], [low, revert, review]);
    if (errors.length) throw new Error(errors.join("\n"));
    console.log(JSON.stringify({ actual: "AEGIS conditional presets, live overrides, reload, setup, rule warnings, priorities and control passed in Chrome" }));
  } finally {
    // Release the running WebGL scene before Chrome shuts down the audio worklet.
    if (page && !page.isClosed()) await page.goto("about:blank", { timeout: 5000 }).catch(() => {});
    // Chrome can disconnect before its audio utility releases the last pipe.
    if (browser.isConnected()) {
      const disconnected = new Promise((resolve, reject) => {
        browser.once("disconnected", resolve);
        setTimeout(() => reject(new Error("Chrome did not disconnect")), 15000).unref();
      });
      await Promise.race([browser.close(), disconnected]);
    }
  }
}

check().then(() => process.exit(0), error => { console.error(error); process.exit(1); });
