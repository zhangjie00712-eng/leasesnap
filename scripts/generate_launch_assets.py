#!/usr/bin/env python3
"""Render OG image (1200x630), IAP Review Screenshot (1290x2796), and Reddit Comparison Card (1200x675)."""
import pathlib
import subprocess
import tempfile

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/LeaseSnap")
ASSETS = ROOT / "docs/assets"
KI = (ASSETS / "demo_kitchen_movein.jpg").resolve().as_uri()
KO = (ASSETS / "demo_kitchen_moveout.jpg").resolve().as_uri()
FL = (ASSETS / "demo_floor_movein.jpg").resolve().as_uri()
MT = (ASSETS / "demo_meter.jpg").resolve().as_uri()


def render(html: str, out_path: pathlib.Path, w: int, h: int):
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as f:
        f.write(html)
        hp = pathlib.Path(f.name)
    try:
        subprocess.run([
            CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
            "--hide-scrollbars", f"--window-size={w},{h}", "--force-device-scale-factor=1",
            "--virtual-time-budget=2500", f"--screenshot={out_path}", hp.as_uri()
        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print(f"OK: {out_path.relative_to(ROOT)} ({w}x{h}, {out_path.stat().st_size // 1024} KB)")
    finally:
        hp.unlink(missing_ok=True)


OG_HTML = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
* {{ box-sizing:border-box; margin:0; padding:0; }}
body {{ width:1200px; height:630px; overflow:hidden; font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display",sans-serif; background:linear-gradient(135deg,#0F172A 0%,#115E59 100%); color:#fff; }}
.wrap {{ width:1200px; height:630px; padding:50px 56px; display:grid; grid-template-columns:1.08fr 0.92fr; gap:38px; align-items:center; }}
.brand {{ display:inline-flex; align-items:center; gap:12px; margin-bottom:22px; }}
.icon {{ width:48px; height:48px; border-radius:13px; background:linear-gradient(135deg,#14B8A6,#0F766E); display:grid; place-items:center; font-weight:900; font-size:20px; }}
.eyebrow {{ display:inline-block; background:rgba(94,234,212,0.18); border:1px solid rgba(94,234,212,0.45); color:#99F6E4; padding:6px 14px; border-radius:999px; font-size:14px; font-weight:700; margin-bottom:18px; }}
h1 {{ font-size:46px; line-height:1.08; font-weight:900; letter-spacing:-1px; margin-bottom:18px; }}
h1 span {{ color:#5EEAD4; }}
.sub {{ font-size:20px; line-height:1.4; color:#CBD5E1; margin-bottom:26px; }}
.pills {{ display:flex; flex-wrap:wrap; gap:10px; }}
.pill {{ background:rgba(255,255,255,0.1); border:1px solid rgba(255,255,255,0.18); border-radius:12px; padding:10px 15px; font-size:15px; font-weight:700; }}
.pill.acc {{ background:#0D9488; border-color:#5EEAD4; }}
.card {{ background:#fff; border-radius:22px; padding:14px; color:#0F172A; box-shadow:0 24px 60px rgba(0,0,0,0.45); }}
.pair {{ display:grid; grid-template-columns:1fr 1fr; gap:8px; }}
.ph {{ position:relative; height:340px; border-radius:12px; overflow:hidden; }}
.ph img {{ width:100%; height:100%; object-fit:cover; }}
.bdg {{ position:absolute; top:10px; left:10px; padding:4px 10px; border-radius:8px; font-size:11px; font-weight:800; color:#fff; }}
.foot {{ margin-top:12px; padding:10px 12px; background:#F0FDFA; border:1.5px solid #5EEAD4; border-radius:12px; display:flex; justify-content:space-between; align-items:center; }}
</style></head><body><div class="wrap">
  <div><div class="brand"><div class="icon">LS</div><div style="font-size:26px;font-weight:800;">LeaseSnap</div></div>
    <div class="eyebrow">iOS • Landlords • Tenants • Airbnb Hosts</div>
    <h1>Move-In / Move-Out <span>Deposit Proof</span> &amp; SHA-256 PDF</h1>
    <p class="sub">Ghost Overlay room alignment, utility meter photos, key logs &amp; dual on-screen signatures — 100% offline.</p>
    <div class="pills"><div class="pill acc">$29.99/yr · $49.99 Once</div><div class="pill">100% Offline</div><div class="pill">EN / DE / ES / FR</div></div>
  </div>
  <div class="card"><div class="pair">
    <div class="ph"><img src="{KI}"><div class="bdg" style="background:rgba(15,23,42,0.85);">MOVE-IN</div></div>
    <div class="ph"><img src="{KO}"><div class="bdg" style="background:#0F766E;">MOVE-OUT</div></div>
  </div><div class="foot"><div><div style="font-size:14px;font-weight:800;">Unit 4B · 742 Oak St</div><div style="font-size:12px;color:#475569;">Meters • Keys • Dual Signed PDF</div></div><div style="background:#DCFCE7;color:#15803D;padding:4px 10px;border-radius:8px;font-size:12px;font-weight:900;">SHA-256 ✓</div></div></div>
</div></body></html>"""

IAP_HTML = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
* {{ box-sizing:border-box; margin:0; padding:0; }}
body {{ width:1290px; height:2796px; overflow:hidden; font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display",sans-serif; background:#F6F7F9; color:#0F172A; }}
.status {{ height:120px; padding:48px 72px 0; display:flex; justify-content:space-between; font-size:38px; font-weight:700; }}
.hero {{ padding:40px 72px 0; text-align:center; }}
.icon {{ width:176px; height:176px; border-radius:42px; margin:0 auto 32px; background:linear-gradient(135deg,#14B8A6,#0F766E); display:grid; place-items:center; color:#fff; font-size:70px; font-weight:900; box-shadow:0 24px 56px rgba(15,118,110,0.32); }}
h1 {{ font-size:80px; font-weight:900; letter-spacing:-2px; margin-bottom:20px; }}
.sub {{ font-size:38px; color:#475569; line-height:1.35; max-width:1020px; margin:0 auto 44px; }}
.feat {{ margin:0 72px 44px; background:#fff; border:3px solid #E2E8F0; border-radius:40px; padding:36px 46px; display:grid; gap:24px; }}
.fr {{ display:flex; align-items:center; gap:24px; font-size:35px; font-weight:600; }}
.chk {{ width:54px; height:54px; border-radius:50%; background:#DCFCE7; color:#16A34A; display:grid; place-items:center; font-size:30px; font-weight:900; flex-shrink:0; }}
.plans {{ margin:0 72px; display:grid; gap:26px; }}
.plan {{ background:#fff; border:4px solid #E2E8F0; border-radius:36px; padding:36px 44px; display:flex; align-items:center; justify-content:space-between; position:relative; }}
.plan.sel {{ border-color:#0F766E; background:#F0FDFA; }}
.rib {{ position:absolute; top:-22px; right:40px; background:#0F766E; color:#fff; padding:9px 24px; border-radius:999px; font-size:25px; font-weight:800; }}
.pid {{ font-size:22px; color:#64748B; font-family:ui-monospace,Menlo,monospace; margin-top:6px; }}
.cta {{ margin:48px 72px 0; background:linear-gradient(135deg,#0D9488,#0F766E); color:#fff; text-align:center; padding:40px; border-radius:34px; font-size:44px; font-weight:900; }}
.legal {{ margin:38px 86px 0; font-size:24px; line-height:1.45; color:#64748B; text-align:center; }}
.links {{ margin:30px 72px 0; display:flex; justify-content:center; gap:48px; font-size:30px; font-weight:700; color:#0F766E; }}
</style></head><body>
  <div class="status"><span>9:41</span><span>5G &nbsp; 100%</span></div>
  <div class="hero"><div class="icon">LS</div><h1>Unlock LeaseSnap Pro</h1><p class="sub">Unlimited properties, utility meters, key logs, dual signatures &amp; SHA-256 tamper-evident PDFs.</p></div>
  <div class="feat">
    <div class="fr"><div class="chk">✓</div><span>Unlimited rental units &amp; Move-In/Out turnovers</span></div>
    <div class="fr"><div class="chk">✓</div><span>Utility meter readings, photos &amp; key handover log</span></div>
    <div class="fr"><div class="chk">✓</div><span>Dual landlord/tenant signatures &amp; SHA-256 seal</span></div>
    <div class="fr"><div class="chk">✓</div><span>Deposit deductions, CSV export &amp; 100% offline privacy</span></div>
  </div>
  <div class="plans">
    <div class="plan sel"><div class="rib">SAVE 58% • 7-DAY FREE TRIAL</div><div><div style="font-size:42px;font-weight:800;">Annual Pro</div><div style="font-size:29px;color:#475569;">7 days free, then billed annually</div><div class="pid">io.github.zhangjie00712.leasesnap.pro.annual</div></div><div style="text-align:right;"><div style="font-size:48px;font-weight:900;">$29.99/yr</div><div style="font-size:28px;color:#0F766E;font-weight:800;">Only $2.50 / mo</div></div></div>
    <div class="plan"><div><div style="font-size:42px;font-weight:800;">Lifetime Unlock</div><div style="font-size:29px;color:#475569;">One-time payment • Pay once, own forever</div><div class="pid">io.github.zhangjie00712.leasesnap.pro.lifetime</div></div><div style="text-align:right;"><div style="font-size:48px;font-weight:900;">$49.99</div><div style="font-size:28px;color:#16A34A;font-weight:800;">No subscription</div></div></div>
    <div class="plan"><div><div style="font-size:42px;font-weight:800;">Monthly Pro</div><div style="font-size:29px;color:#475569;">Flexible billing for active moves</div><div class="pid">io.github.zhangjie00712.leasesnap.pro.monthly</div></div><div style="text-align:right;"><div style="font-size:48px;font-weight:900;">$5.99/mo</div><div style="font-size:28px;color:#64748B;font-weight:700;">Auto-renews</div></div></div>
  </div>
  <div class="cta">Start 7-Day Free Trial</div>
  <p class="legal">Payment is charged to your Apple ID account at confirmation of purchase (or after the 7-day free trial for Annual Pro). Subscriptions auto-renew unless canceled at least 24 hours before the end of the current period. Manage or cancel anytime in Account Settings. Lifetime Unlock is a one-time non-consumable purchase.</p>
  <div class="links"><span>Restore Purchases</span><span>Terms of Use (EULA)</span><span>Privacy Policy</span></div>
</body></html>"""

REDDIT_HTML = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
* {{ box-sizing:border-box; margin:0; padding:0; }}
body {{ width:1200px; height:675px; overflow:hidden; font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display",sans-serif; background:#F6F7F9; color:#0F172A; }}
.page {{ width:1200px; height:675px; padding:26px 34px 20px; display:flex; flex-direction:column; }}
.top {{ height:48px; display:flex; justify-content:space-between; align-items:center; }}
.logo {{ width:42px; height:42px; border-radius:11px; background:linear-gradient(135deg,#14B8A6,#0F766E); display:grid; place-items:center; color:#fff; font-weight:900; }}
.grid {{ display:grid; grid-template-columns:1.02fr 0.98fr; gap:20px; margin-top:16px; height:528px; }}
.vis {{ display:grid; grid-template-rows:257px 257px; gap:14px; }}
.sc {{ background:#fff; border:1.5px solid #E2E8F0; border-radius:16px; padding:8px; display:grid; grid-template-columns:1fr 1fr; gap:8px; position:relative; height:257px; overflow:hidden; }}
.ph {{ position:relative; border-radius:10px; overflow:hidden; height:238px; }}
.ph img {{ width:100%; height:100%; object-fit:cover; }}
.cap {{ position:absolute; bottom:14px; left:50%; transform:translateX(-50%); background:rgba(15,23,42,0.88); color:#fff; padding:4px 12px; border-radius:999px; font-size:11px; font-weight:700; white-space:nowrap; }}
.tbl {{ background:#fff; border:1.5px solid #E2E8F0; border-radius:16px; padding:18px 22px; display:flex; flex-direction:column; justify-content:space-between; }}
table {{ width:100%; border-collapse:collapse; }}
th, td {{ padding:10px 6px; border-bottom:1px solid #E2E8F0; font-size:14px; text-align:left; }}
tbody tr:last-child td {{ border-bottom:none; }}
th {{ font-size:12px; color:#64748B; text-transform:uppercase; }}
.ok {{ color:#0F766E; font-weight:800; }}
.no {{ color:#64748B; }}
.sav {{ background:#F0FDFA; border:2px solid #5EEAD4; border-radius:13px; padding:12px 16px; display:flex; justify-content:space-between; align-items:center; }}
.foot {{ margin-top:12px; display:flex; justify-content:space-between; font-size:13px; color:#475569; font-weight:600; }}
</style></head><body><div class="page">
  <div class="top"><div style="display:flex;align-items:center;gap:12px;"><div class="logo">LS</div><h1 style="font-size:26px;font-weight:900;">Move-In / Out Deposit Proof — Without Monthly SaaS Bloat</h1></div><div style="background:#0F172A;color:#fff;padding:8px 16px;border-radius:999px;font-size:13px;font-weight:800;">iOS • 100% Offline</div></div>
  <div class="grid">
    <div class="vis">
      <div class="sc"><div class="ph"><img src="{KI}"></div><div class="ph"><img src="{KO}"></div><div class="cap">Ghost Overlay Move-In vs Move-Out Alignment</div></div>
      <div class="sc"><div class="ph"><img src="{FL}"></div><div class="ph"><img src="{MT}"></div><div class="cap">Scuff Circles + Utility Meter Photo Proof</div></div>
    </div>
    <div class="tbl">
      <div><div style="font-size:18px;font-weight:900;margin-bottom:8px;">LeaseSnap vs Typical Property SaaS</div>
        <table><thead><tr><th>Feature</th><th style="color:#0F766E;">LeaseSnap</th><th>Typical SaaS</th></tr></thead>
        <tbody>
          <tr><td>Pricing (1–5 units)</td><td class="ok">$29.99/yr · $49.99 once</td><td class="no">$50–$150/mo</td></tr>
          <tr><td>Works Offline (Basements)</td><td class="ok">✓ 100% Local</td><td class="no">Cloud-only</td></tr>
          <tr><td>Ghost Move-Out Camera</td><td class="ok">✓ Built-In</td><td class="no">—</td></tr>
          <tr><td>Utility Meters &amp; Keys</td><td class="ok">✓ Photo Proof</td><td class="no">Add-on</td></tr>
          <tr><td>Dual Signatures + SHA-256</td><td class="ok">✓ Built-In</td><td class="no">Higher Tier</td></tr>
          <tr><td>Account Required</td><td class="ok">None</td><td class="no">Required</td></tr>
          <tr><td>Languages</td><td class="ok">EN / DE / ES / FR</td><td class="no">Mostly EN</td></tr>
        </tbody></table>
      </div>
      <div class="sav"><div><div style="font-size:12px;font-weight:800;color:#0F766E;">NO FORCED MONTHLY SUBSCRIPTION</div><div style="font-size:12px;color:#475569;">1 full property free • Zero PDF app ads</div></div><div style="font-size:25px;font-weight:900;color:#0F766E;">$49.99 Once</div></div>
    </div>
  </div>
  <div class="foot"><span>Built for Indie Landlords • Renters • Airbnb Hosts • DE Übergabeprotokoll • FR État des lieux</span><span>Live preview → zhangjie00712-eng.github.io/leasesnap</span></div>
</div></body></html>"""


if __name__ == "__main__":
    render(OG_HTML, ASSETS / "og-image.png", 1200, 630)
    render(IAP_HTML, ROOT / "AppStore/IAP_Review_Screenshot.png", 1290, 2796)
    render(REDDIT_HTML, ROOT / "AppStore/MarketingAssets/reddit_comparison_card.png", 1200, 675)
