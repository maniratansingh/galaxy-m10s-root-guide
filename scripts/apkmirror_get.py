#!/usr/bin/env python3
"""Get the newest stable APK for an app from APKMirror through the CDP Chrome (port 9222)."""
import sys, os, re, time, json
from playwright.sync_api import sync_playwright

def andver(t):
    m = re.search(r'Android\s+([0-9]+(?:\.[0-9]+)?)(L\+)?\+', t)
    if not m: return 99.0
    v = float(m.group(1))
    if m.group(2): v = 12.5
    return v

def score(t):
    if 'APK' not in t and 'BUNDLE' not in t: return None
    is_apk = 1 if re.search(r'\bAPK\b', t) and 'BUNDLE' not in t else 0
    av = andver(t)
    if av > 11.0: return None
    arch_ok = 1 if ('arm64' in t or 'universal' in t) else 0
    if not arch_ok: return None
    return (is_apk, av, -len(t))

def main(apppath, name):
    out = os.path.abspath("apks"); os.makedirs(out, exist_ok=True)
    with sync_playwright() as p:
        b = p.chromium.connect_over_cdp("http://127.0.0.1:9222")
        ctx = b.contexts[0]; page = ctx.pages[0]
        cdp = ctx.new_cdp_session(page)
        cdp.send("Browser.setDownloadBehavior", {"behavior":"allow", "downloadPath": out, "eventsEnabled": True})
        while True:
            page.goto("https://www.apkmirror.com" + apppath, wait_until="domcontentloaded", timeout=60000)
            page.wait_for_timeout(2200)
            rows = page.eval_on_selector_all("a.fontBlack", "els => els.map(e => [e.innerText.trim().replace(/\\s+/g,' '), e.getAttribute('href')]).filter(x=>x[1])")
            rel = [r for r in rows if '-release/' in r[1] and 'beta' not in r[0].lower()]
            if not rel:
                rel = [r for r in rows if '-release/' in r[1]]
            if not rel: print("no releases for", name); return
            rel_url = "https://www.apkmirror.com" + rel[0][1]
            print(name, "-> latest release:", rel[0][0], rel_url, flush=True)
            page.goto(rel_url, wait_until="domcontentloaded", timeout=60000)
            page.wait_for_timeout(2500)
            vrows = page.evaluate("""() => [...document.querySelectorAll('div.table-row')].map(r=>({t:r.innerText.trim().replace(/\\s+/g,' ').slice(0,150), h:r.querySelector('a.accent_color')?.getAttribute('href')})).filter(x=>x.h && x.h.includes('android-apk-download'))""")
            best = None
            for r in vrows:
                s = score(r['t'])
                if s is None: continue
                if best is None or s > best[0]:
                    best = (s, r)
            if not best:
                print("no compatible variant. rows were:")
                for r in vrows: print("   ", r['t'])
                return
            print("   variant:", best[1]['t'], flush=True)
            page.goto("https://www.apkmirror.com" + best[1]['h'], wait_until="domcontentloaded", timeout=60000)
            page.wait_for_timeout(2500)
            a = page.locator("a[href*='/download/?key=']").first
            href = a.get_attribute("href")
            page.goto("https://www.apkmirror.com" + href, wait_until="domcontentloaded", timeout=60000)
            # wait for file to finish
            for _ in range(40):
                page.wait_for_timeout(2000)
                files = [f for f in os.listdir(out) if f.lower().endswith(('.apk', '.apkm')) and name.split()[0].lower()[:5] in f.lower()
                         and not os.path.exists(os.path.join(out, f + '.crdownload'))]
                # fallback: any new file without .crdownload
                if files: print("downloaded:", files[-1], os.path.getsize(os.path.join(out, files[-1])), flush=True); break
            else:
                # retry once if nothing matched
                print("   (continuing loop) no file matched yet", flush=True); continue
            break
        b.close()

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
