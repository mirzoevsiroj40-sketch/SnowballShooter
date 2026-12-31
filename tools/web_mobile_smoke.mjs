#!/usr/bin/env node
/**
 * Load a Godot web export in headless Chrome with a phone viewport and
 * fail if the page logs a console error or the canvas stays blank.
 *
 * Usage:
 *   node tools/web_mobile_smoke.mjs http://127.0.0.1:8060/index.html [out-dir]
 */
import { chromium } from "playwright";
import fs from "node:fs";
import path from "node:path";

const url = process.argv[2];
const outDir = process.argv[3] || "web-smoke-out";
if (!url) {
  console.error("usage: node tools/web_mobile_smoke.mjs <url> [out-dir]");
  process.exit(2);
}
fs.mkdirSync(outDir, { recursive: true });

const browser = await chromium.launch({
  headless: true,
  channel: process.env.CHROME_CHANNEL || "chrome",
  args: [
    "--use-gl=angle",
    "--use-angle=swiftshader",
    "--enable-unsafe-swiftshader",
    "--enable-webgl",
    "--ignore-gpu-blocklist",
  ],
});
const context = await browser.newContext({
  viewport: { width: 844, height: 390 },
  isMobile: true,
  hasTouch: true,
  userAgent:
    "Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36",
});
const page = await context.newPage();
const errors = [];
page.on("console", (msg) => {
  if (msg.type() === "error" && !msg.text().includes("404")) errors.push(msg.text());
});
page.on("pageerror", (err) => errors.push(String(err)));

await page.goto(url, { waitUntil: "domcontentloaded", timeout: 60000 });
const started = Date.now();
while (Date.now() - started < 90000) {
  if (!(await page.$("#status"))) break;
  await page.waitForTimeout(300);
}
await page.waitForTimeout(2500);

const dataUrl = await page.$eval("canvas", (canvas) => canvas.toDataURL("image/png"));
const png = Buffer.from(dataUrl.split(",")[1], "base64");
fs.writeFileSync(path.join(outDir, "mobile-boot.png"), png);

const sample = await page.$eval("canvas", (canvas) => {
  const probe = document.createElement("canvas");
  probe.width = 32;
  probe.height = 32;
  const ctx = probe.getContext("2d");
  ctx.drawImage(canvas, 0, 0, 32, 32);
  const pixels = ctx.getImageData(0, 0, 32, 32).data;
  let lit = 0;
  for (let i = 0; i < pixels.length; i += 4) {
    if (pixels[i] + pixels[i + 1] + pixels[i + 2] > 24) lit += 1;
  }
  return lit;
});

fs.writeFileSync(path.join(outDir, "console-errors.txt"), errors.join("\n"));
await browser.close();

if (sample < 8) {
  console.error("WEB_MOBILE_SMOKE_FAIL blank canvas");
  process.exit(1);
}
if (errors.length > 0) {
  console.error("WEB_MOBILE_SMOKE_FAIL console errors:\n" + errors.join("\n"));
  process.exit(1);
}
console.log("WEB_MOBILE_SMOKE_OK lit_samples=" + sample);
