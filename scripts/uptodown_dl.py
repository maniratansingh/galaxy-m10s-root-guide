#!/usr/bin/env python3
"""Download an app from Uptodown via real Chrome (passes Cloudflare Turnstile)."""
import sys, os, time
from playwright.sync_api import sync_playwright

url = sys.argv[1]
outdir = sys.argv[2] if len(sys.argv) > 2 else "apks"
os.makedirs(outdir, exist_ok=True)

downloads = []
with sync_playwright() as p:
    browser = p.chromium.launch(channel="chrome", headless=False,
                                args=["--no-first-run", "--no-default-browser-check"])
    ctx = browser.new_context(accept_downloads=True, locale="en-US",
                              viewport={"width": 1280, "height": 900})
    page = ctx.new_page()
    page.on("download", lambda d: downloads.append(d))
    print("goto", url, flush=True)
    page.goto(url, wait_until="domcontentloaded", timeout=90000)
    page.wait_for_timeout(3000)
    btn = page.locator("#detail-download-button")
    if btn.count() == 0:
        print("download button not found; title:", page.title()); page.screenshot(path=os.path.join(outdir, "dl_err.png")); browser.close(); sys.exit(2)
    print("clicking download button...", flush=True)
    btn.first.click()
    deadline = time.time() + 150
    while time.time() < deadline and not downloads:
        page.wait_for_timeout(2000)
        # Try to click a Turnstile checkbox if one shows up
        for fr in page.frames:
            try:
                if "challenges.cloudflare.com" in (fr.url or ""):
                    box = fr.locator("input[type=checkbox], #challenge-stage, .ctp-checkbox-label").first
                    box.click(timeout=1500)
                    print("clicked turnstile in iframe", flush=True)
            except Exception:
                pass
    if not downloads:
        print("no download event. title:", page.title()); page.screenshot(path=os.path.join(outdir, "dl_err2.png")); browser.close(); sys.exit(3)
    d = downloads[0]
    name = d.suggested_filename
    path = os.path.join(outdir, name)
    print("downloading ->", name, flush=True)
    d.save_as(path)
    print("saved", path, os.path.getsize(path), flush=True)
    browser.close()
