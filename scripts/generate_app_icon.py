#!/usr/bin/env python3
"""Generate crisp 1024x1024 Trust Teal AppIcon.png for LeaseSnap + realistic sample floor & utility meter images."""
import math
import pathlib
import struct
import subprocess
import tempfile
import zlib

ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/LeaseSnap")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ICON_OUT = ROOT / "LeaseSnapApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
FLOOR_DOCS = ROOT / "docs/assets/demo_floor_movein.jpg"
FLOOR_ASSET = ROOT / "LeaseSnapApp/Resources/Assets.xcassets/SampleFloorMoveIn.imageset/SampleFloorMoveIn.jpg"
METER_DOCS = ROOT / "docs/assets/demo_meter.jpg"
METER_ASSET = ROOT / "LeaseSnapApp/Resources/Assets.xcassets/SampleMeter.imageset/SampleMeter.jpg"


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def blend(bg, fg, a):
    a = clamp(a)
    return (int(bg[0]*(1-a)+fg[0]*a), int(bg[1]*(1-a)+fg[1]*a), int(bg[2]*(1-a)+fg[2]*a))


def sd_round_box(px, py, cx, cy, hw, hh, r):
    qx = abs(px - cx) - hw + r
    qy = abs(py - cy) - hh + r
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r


def sd_segment(px, py, ax, ay, bx, by):
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    h = clamp((pax * bax + pay * bay) / (bax * bax + bay * bay))
    return math.hypot(pax - bax * h, pay - bay * h)


def write_png(path, w, h, rows):
    def chunk(tag, data):
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack("!IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(rows), 6)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def render_icon():
    W = H = 1024
    raw = bytearray()
    for y in range(H):
        raw.append(0)
        ny = y / (H - 1)
        for x in range(W):
            nx = x / (W - 1)
            # Deep Trust Teal gradient (#0D9488 -> #0F766E -> #115E59)
            r = int(13 * (1 - ny * 0.4) + 8 * (1 - nx) * 0.25)
            g = int(148 * (1 - ny * 0.34) + 12 * (1 - nx) * 0.2)
            b = int(136 * (1 - ny * 0.32) + 10 * (1 - nx) * 0.2)
            col = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))

            # Split inspection card (Move-In slate vs Move-Out white)
            d_card = sd_round_box(x, y, 512, 540, 286, 224, 62)
            if d_card < 1.5:
                inner = (15, 23, 42) if x < 512 else (248, 250, 252)
                col = blend(col, inner, clamp(1.0 - d_card / 1.5))

            # Subtle pitched roof triangle silhouette on top of card
            if 220 <= y <= 370:
                half_span = (y - 205) * 2.18
                if abs(x - 512) <= half_span and half_span <= 336:
                    roof_col = (20, 184, 166) if abs(x - 512) < 12 else ((30, 41, 59) if x < 512 else (241, 245, 249))
                    col = blend(col, roof_col, 1.0)

            # Center teal divider
            if d_card < 0 and abs(x - 512) < 12:
                col = blend(col, (13, 148, 136), clamp((12 - abs(x - 512)) / 2.0))

            # Center green seal badge with crisp checkmark
            d_outer = math.hypot(x - 512, y - 540) - 116
            if d_outer < 1.5:
                col = blend(col, (255, 255, 255), clamp(1.0 - d_outer / 1.5))
            d_inner = math.hypot(x - 512, y - 540) - 90
            if d_inner < 1.5:
                col = blend(col, (22, 163, 74), clamp(1.0 - d_inner / 1.5))

            d_chk1 = sd_segment(x, y, 470, 544, 502, 576) - 17
            d_chk2 = sd_segment(x, y, 502, 576, 560, 508) - 17
            d_chk = min(d_chk1, d_chk2)
            if d_chk < 1.5:
                col = blend(col, (255, 255, 255), clamp(1.0 - d_chk / 1.5))
            raw.extend(col)
    write_png(ICON_OUT, W, H, raw)
    print(f"Generated {ICON_OUT} ({ICON_OUT.stat().st_size} B)")


def render_html_jpg(html: str, out_jpg: pathlib.Path, copy_jpg: pathlib.Path, w=1200, h=900):
    with tempfile.TemporaryDirectory() as tmp:
        hp = pathlib.Path(tmp) / "p.html"
        pp = pathlib.Path(tmp) / "p.png"
        hp.write_text(html, encoding="utf-8")
        subprocess.run([
            CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
            "--hide-scrollbars", "--force-device-scale-factor=1",
            f"--window-size={w},{h}", "--virtual-time-budget=1500",
            f"--screenshot={pp}", hp.as_uri()
        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        out_jpg.parent.mkdir(parents=True, exist_ok=True)
        copy_jpg.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "86", str(pp), "--out", str(out_jpg)], check=True, stdout=subprocess.DEVNULL)
        copy_jpg.write_bytes(out_jpg.read_bytes())
        print(f"Generated {out_jpg.name} ({out_jpg.stat().st_size // 1024} KB)")


FLOOR_HTML = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>
* { box-sizing:border-box; margin:0; padding:0; }
body { width:1200px; height:900px; overflow:hidden; background:#D8DFE6; position:relative; }
.wall { position:absolute; top:0; left:0; right:0; height:360px; background:linear-gradient(180deg, #E7ECEF 0%, #D7DDE3 100%); }
.light-wash { position:absolute; top:-40px; right:80px; width:560px; height:420px; background:radial-gradient(circle, rgba(255,253,240,0.65), transparent 70%); }
.baseboard { position:absolute; top:340px; left:0; right:0; height:78px; background:linear-gradient(180deg, #F8FAFC 0%, #E2E8F0 85%, #CBD5E1 100%); box-shadow:0 8px 18px rgba(15,23,42,0.18); }
.baseboard::before { content:""; position:absolute; top:12px; left:0; right:0; height:6px; background:rgba(148,163,184,0.45); }
.floor { position:absolute; top:418px; left:0; right:0; bottom:0;
  background:repeating-linear-gradient(90deg, #C8A276 0px, #B98E60 118px, #8E6943 120px, #C69E70 122px, #B38859 240px, #8E6943 242px),
             linear-gradient(180deg, rgba(0,0,0,0.10), rgba(255,244,224,0.08) 45%, rgba(0,0,0,0.16));
  background-blend-mode:multiply; }
.grain { position:absolute; top:418px; left:0; right:0; bottom:0;
  background:repeating-linear-gradient(3deg, rgba(92,62,36,0.09) 0px, transparent 6px, rgba(255,236,205,0.07) 14px, transparent 22px); }
.sunbeam { position:absolute; top:418px; right:0; width:760px; bottom:0; background:linear-gradient(125deg, rgba(255,250,235,0.28), transparent 65%); }
.scuff { position:absolute; top:565px; left:490px; width:215px; height:24px; transform:rotate(-7deg);
  background:radial-gradient(ellipse at center, rgba(45,28,16,0.72) 0%, rgba(65,40,22,0.45) 55%, transparent 80%); border-radius:999px; filter:blur(1.2px); }
.scuff2 { position:absolute; top:572px; left:520px; width:155px; height:5px; transform:rotate(-5deg); background:rgba(28,16,8,0.8); border-radius:99px; }
</style></head><body>
<div class="wall"></div><div class="light-wash"></div><div class="baseboard"></div><div class="floor"></div><div class="grain"></div><div class="sunbeam"></div>
<div class="scuff"></div><div class="scuff2"></div>
</body></html>"""

METER_HTML = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>
* { box-sizing:border-box; margin:0; padding:0; font-family:-apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif; }
body { width:1200px; height:900px; overflow:hidden; background:linear-gradient(160deg, #E2E8F0 0%, #CBD5E1 100%); display:grid; place-items:center; }
.box { width:720px; height:640px; border-radius:42px; background:linear-gradient(145deg, #F8FAFC 0%, #DCE3EA 100%);
  box-shadow:0 38px 70px rgba(15,23,42,0.28), inset 0 4px 10px rgba(255,255,255,0.9); border:8px solid #94A3B8; padding:52px; display:flex; flex-direction:column; align-items:center; justify-content:space-between; }
.top { width:100%; display:flex; justify-content:space-between; align-items:center; color:#334155; font-size:24px; font-weight:800; letter-spacing:0.06em; }
.led { width:26px; height:26px; border-radius:50%; background:#DC2626; box-shadow:0 0 18px rgba(220,38,38,0.85); }
.screen { width:100%; height:235px; border-radius:20px; background:#0B1220; border:10px solid #475569; padding:24px 36px; display:flex; flex-direction:column; justify-content:space-between; box-shadow:inset 0 10px 30px rgba(0,0,0,0.65); }
.lcd { background:#A7C4A0; border-radius:10px; height:136px; display:flex; align-items:center; justify-content:space-between; padding:0 30px; box-shadow:inset 0 4px 12px rgba(0,0,0,0.28); }
.digits { font-family:ui-monospace, Menlo, monospace; font-size:94px; font-weight:900; color:#112214; letter-spacing:6px; }
.unit { font-size:34px; font-weight:900; color:#1A331E; }
.meta { color:#94A3B8; font-size:19px; font-weight:700; display:flex; justify-content:space-between; letter-spacing:0.06em; }
.plate { width:100%; display:flex; justify-content:space-between; align-items:center; background:#E2E8F0; border-radius:14px; padding:18px 26px; border:2px solid #CBD5E1; color:#1E293B; font-size:21px; font-weight:700; }
.serial { font-family:ui-monospace, Menlo, monospace; font-weight:900; color:#0F766E; }
</style></head><body>
<div class="box">
  <div class="top"><span>RESIDENTIAL ELECTRIC METER</span><div class="led"></div></div>
  <div class="screen">
    <div class="lcd"><span class="digits">048215</span><span class="unit">kWh</span></div>
    <div class="meta"><span>T1 TOTAL ACTIVE</span><span>230V · 50/60Hz</span></div>
  </div>
  <div class="plate"><span>UNIT 4B · SERIAL</span><span class="serial">EL-48215-TX</span></div>
</div>
</body></html>"""


if __name__ == "__main__":
    render_icon()
    render_html_jpg(FLOOR_HTML, FLOOR_DOCS, FLOOR_ASSET)
    render_html_jpg(METER_HTML, METER_DOCS, METER_ASSET)
