#!/usr/bin/env python3
"""Render 20 App Store screenshots (1290x2796) across EN, DE, ES, FR for LeaseSnap (zero pricing claims per Guideline 2.3.7)."""
import base64
import html
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/LeaseSnap")
ASSETS = ROOT / "docs/assets"
OUT_ROOT = ROOT / "AppStore/Screenshots"
DOCS_OUT_ROOT = ROOT / "docs/assets/screenshots"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

LOCALES = {
    "en": {
        "in": "MOVE-IN", "out": "MOVE-OUT", "ghost": "Ghost 35%",
        "s1_tag": "GHOST OVERLAY ALIGNMENT",
        "s1_h": "Exact Move-In &\nMove-Out Angles",
        "s1_sub": "Overlay Move-In photos live so Move-Out matches every corner in seconds.",
        "s2_tag": "DEPOSIT PROTECTION",
        "s2_h": "Room-by-Room Proof\nZero Cell Signal Needed",
        "s2_sub": "Rate room condition and circle pre-existing scuffs. Works in basements.",
        "s2_title": "742 Oak St · Unit 4B", "s2_r1": "Kitchen & Appliances", "s2_r2": "Living Room Floor",
        "s2_mk": "Existing scuff noted", "s2_d1": "DEPOSIT", "s2_d2": "ROOMS", "s2_d3": "KEYS",
        "s3_tag": "UTILITY METERS & KEYS",
        "s3_h": "Log Meter Readings\n& Key Counts Fast",
        "s3_sub": "Photo-verify electricity, water, gas & heating meters plus handed-over keys.",
        "s3_elec": "Electricity", "s3_wat": "Water", "s3_gas": "Gas", "s3_keys": "Keys Logged",
        "s4_tag": "DUAL SIGNATURES",
        "s4_h": "Landlord & Tenant\nSign-Off On Screen",
        "s4_sub": "Capture both signatures and lock the report with a SHA-256 tamper seal.",
        "s4_l": "Landlord Signature", "s4_t": "Tenant Signature", "s4_signed": "VERIFIED SEALED",
        "s5_tag": "TAMPER-EVIDENT PDF",
        "s5_h": "Clean Handover PDF\nReady For Any Lease",
        "s5_sub": "Auto Letter / A4 pagination with zero app ads, deductions & SHA-256 hash.",
        "s5_sum": "DEPOSIT SUMMARY", "s5_dep": "Security Deposit", "s5_ded": "Deductions", "s5_ref": "Est. Refund",
    },
    "de": {
        "in": "EINZUG", "out": "AUSZUG", "ghost": "Überl. 35%",
        "s1_tag": "ÜBERLAGERUNGS-KAMERA",
        "s1_h": "Identische Einzugs- &\nAuszugswinkel",
        "s1_sub": "Einzugsfotos live überlagern – perfekte Vergleichswinkel in Sekunden.",
        "s2_tag": "KAUTIONSSCHUTZ",
        "s2_h": "Raum-für-Raum-Doku\n100 % Ohne Empfang",
        "s2_sub": "Zustand bewerten & Vorschäden markieren. Läuft auch im Keller sofort.",
        "s2_title": "Hauptstraße 12 · 3. OG", "s2_r1": "Küche & Geräte", "s2_r2": "Wohnzimmer Parkett",
        "s2_mk": "Vorschaden markiert", "s2_d1": "KAUTION", "s2_d2": "RÄUME", "s2_d3": "SCHLÜSSEL",
        "s3_tag": "ZÄHLER & SCHLÜSSEL",
        "s3_h": "Zählerstände & Schlüssel\nschnell per Foto sichern",
        "s3_sub": "Strom, Wasser, Gas & Heizung mit Foto-Nachweis plus Schlüsselanzahl.",
        "s3_elec": "Strom", "s3_wat": "Wasser", "s3_gas": "Gas", "s3_keys": "Schlüssel erfasst",
        "s4_tag": "DOPPEL-UNTERSCHRIFT",
        "s4_h": "Vermieter & Mieter\ndirekt signieren",
        "s4_sub": "Beide Unterschriften erfassen & mit SHA-256-Siegel abschließen.",
        "s4_l": "Unterschrift Vermieter", "s4_t": "Unterschrift Mieter", "s4_signed": "VERSIEGELT",
        "s5_tag": "SAUBERES A4-PDF",
        "s5_h": "Übergabeprotokoll\nwerbefrei als PDF",
        "s5_sub": "Automatisch im A4-Format mit Kautionsübersicht & SHA-256-Prüfsumme.",
        "s5_sum": "KAUTIONSÜBERSICHT", "s5_dep": "Kaution", "s5_ded": "Abzüge", "s5_ref": "Rückzahlung",
    },
    "es": {
        "in": "ENTRADA", "out": "SALIDA", "ghost": "Guía 35%",
        "s1_tag": "CÁMARA CON GUÍA",
        "s1_h": "Ángulos Exactos de\nEntrada y Salida",
        "s1_sub": "Superpón la foto de entrada para comparar el mismo ángulo al instante.",
        "s2_tag": "PROTEGE TU DEPÓSITO",
        "s2_h": "Reporte por Cuarto\nSin Señal Celular",
        "s2_sub": "Evalúa el estado y marca daños previos. Funciona perfecto en sótanos.",
        "s2_title": "742 Oak St · Depto 4B", "s2_r1": "Cocina y Equipos", "s2_r2": "Piso de Sala",
        "s2_mk": "Marca previa anotada", "s2_d1": "DEPÓSITO", "s2_d2": "CUARTOS", "s2_d3": "LLAVES",
        "s3_tag": "MEDIDORES Y LLAVES",
        "s3_h": "Registra Lecturas y\nLlaves con Foto",
        "s3_sub": "Documenta luz, agua, gas y calefacción junto con todas las llaves.",
        "s3_elec": "Electricidad", "s3_wat": "Agua", "s3_gas": "Gas", "s3_keys": "Llaves entregadas",
        "s4_tag": "DOBLE FIRMA DIGITAL",
        "s4_h": "Firma de Propietario\ne Inquilino en Pantalla",
        "s4_sub": "Ambas firmas en el teléfono con sello criptográfico SHA-256.",
        "s4_l": "Firma Arrendador", "s4_t": "Firma Inquilino", "s4_signed": "SELLADO",
        "s5_tag": "PDF INALTERABLE",
        "s5_h": "Reporte PDF Limpio\nSin Anuncios",
        "s5_sub": "Formato Letter/A4 con cálculo de depósito y huella digital SHA-256.",
        "s5_sum": "RESUMEN DEPÓSITO", "s5_dep": "Depósito", "s5_ded": "Deducciones", "s5_ref": "Reembolso",
    },
    "fr": {
        "in": "ENTRÉE", "out": "SORTIE", "ghost": "Calque 35%",
        "s1_tag": "CAMÉRA AVEC CALQUE",
        "s1_h": "Angles Entrée et\nSortie Identiques",
        "s1_sub": "Superposez l'entrée en transparence pour un constat au millimètre.",
        "s2_tag": "DÉPÔT PROTÉGÉ",
        "s2_h": "Constat par Pièce\n100 % Hors Ligne",
        "s2_sub": "Notez l'état et entourez les défauts existants. Rapide en sous-sol.",
        "s2_title": "18 Rue Victor · Appt 4B", "s2_r1": "Cuisine & Équipements", "s2_r2": "Parquet Salon",
        "s2_mk": "Défaut existant noté", "s2_d1": "DÉPÔT", "s2_d2": "PIÈCES", "s2_d3": "CLÉS",
        "s3_tag": "COMPTEURS & CLÉS",
        "s3_h": "Relevés & Clés\nProuvés par Photo",
        "s3_sub": "Électricité, eau, gaz, chauffage et nombre exact de clés remises.",
        "s3_elec": "Électricité", "s3_wat": "Eau", "s3_gas": "Gaz", "s3_keys": "Clés remises",
        "s4_tag": "DOUBLE SIGNATURE",
        "s4_h": "Bailleur & Locataire\nSignent à l'Écran",
        "s4_sub": "Verrouillez votre état des lieux avec un sceau SHA-256 infalsifiable.",
        "s4_l": "Signature Bailleur", "s4_t": "Signature Locataire", "s4_signed": "SCELLÉ",
        "s5_tag": "PDF PRO A4",
        "s5_h": "État des Lieux PDF\nSans Publicité",
        "s5_sub": "Pagination A4 propre avec calcul de restitution et sceau SHA-256.",
        "s5_sum": "SYNTHÈSE DÉPÔT", "s5_dep": "Dépôt", "s5_ded": "Retenues", "s5_ref": "Restitution",
    },
}


def img_uri(name):
    p = ASSETS / name
    mime = "image/jpeg" if p.suffix.lower() in (".jpg", ".jpeg") else "image/png"
    return f"data:{mime};base64,{base64.b64encode(p.read_bytes()).decode('ascii')}"


def css(bg, text="#FFFFFF", sub="rgba(255,255,255,0.84)"):
    return f"""
    * {{ box-sizing:border-box; margin:0; padding:0; }}
    html, body {{ width:1290px; height:2796px; overflow:hidden; font-family:-apple-system, BlinkMacSystemFont, "SF Pro Display", sans-serif; background:{bg}; color:{text}; }}
    .canvas {{ width:1290px; height:2796px; padding:132px 84px 0; display:flex; flex-direction:column; align-items:center; }}
    .tag {{ font-size:31px; font-weight:800; letter-spacing:0.1em; padding:14px 32px; border-radius:999px; margin-bottom:40px;
      background:rgba(94,234,212,0.16); color:#99F6E4; border:2px solid rgba(94,234,212,0.45); }}
    .tag-light {{ background:#F0FDFA; color:#0F766E; border:2px solid #5EEAD4; }}
    h1 {{ font-size:96px; line-height:1.07; font-weight:900; text-align:center; letter-spacing:-0.03em; white-space:pre-line; margin-bottom:32px; }}
    .sub {{ font-size:39px; line-height:1.32; font-weight:500; text-align:center; color:{sub}; max-width:1020px; margin-bottom:70px; }}
    .phone {{ width:980px; height:1960px; border-radius:112px; background:#0B0F17; padding:26px; box-shadow:0 48px 120px rgba(0,0,0,0.40), 0 0 0 4px rgba(255,255,255,0.18); }}
    .screen {{ width:100%; height:100%; border-radius:88px; overflow:hidden; background:#F6F7F9; position:relative; color:#0F172A; }}
    .island {{ position:absolute; top:24px; left:50%; transform:translateX(-50%); width:240px; height:64px; border-radius:999px; background:#000; z-index:20; }}
    .badge {{ position:absolute; padding:10px 22px; border-radius:999px; font-size:24px; font-weight:900; color:#fff; }}
    """


def build_html(idx, d, imgs):
    e = html.escape
    if idx == 1:
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("linear-gradient(160deg, #0F172A 0%, #115E59 100%)")}</style></head><body>
        <div class="canvas"><div class="tag">{e(d['s1_tag'])}</div><h1>{e(d['s1_h'])}</h1><p class="sub">{e(d['s1_sub'])}</p>
        <div class="phone"><div class="screen" style="background:#0B0F17;"><div class="island"></div>
        <img src="{imgs['ko']}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;">
        <img src="{imgs['ki']}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:0.44;clip-path:inset(0 50% 0 0);">
        <div style="position:absolute;top:0;bottom:0;left:50%;width:6px;background:#0D9488;box-shadow:0 0 24px #14B8A6;"></div>
        <div style="position:absolute;top:118px;left:50%;transform:translateX(-50%);background:#0F766E;color:#fff;padding:16px 40px;border-radius:999px;font-size:30px;font-weight:900;">{e(d['out'])}</div>
        <div style="position:absolute;bottom:290px;left:48px;right:48px;background:rgba(11,15,23,0.78);border-radius:36px;padding:28px 36px;display:flex;align-items:center;gap:26px;">
          <div style="background:#0D9488;color:#fff;padding:14px 28px;border-radius:999px;font-size:28px;font-weight:800;white-space:nowrap;">◎ {e(d['ghost'])}</div>
          <div style="flex:1;height:10px;border-radius:999px;background:rgba(255,255,255,0.28);position:relative;"><div style="width:45%;height:100%;border-radius:999px;background:#14B8A6;"></div><div style="position:absolute;left:45%;top:50%;transform:translate(-50%,-50%);width:48px;height:48px;border-radius:50%;background:#fff;"></div></div>
        </div>
        <div style="position:absolute;bottom:76px;left:0;right:0;display:flex;justify-content:center;align-items:center;gap:120px;">
          <div style="width:110px;height:110px;border-radius:50%;background:rgba(255,255,255,0.2);display:grid;place-items:center;color:#fff;font-size:48px;">▦</div>
          <div style="width:168px;height:168px;border-radius:50%;border:10px solid #fff;display:grid;place-items:center;"><div style="width:130px;height:130px;border-radius:50%;background:#0D9488;"></div></div>
          <div style="width:110px;height:110px;border-radius:50%;background:rgba(255,255,255,0.2);display:grid;place-items:center;color:#fff;font-size:48px;">⚡</div>
        </div></div></div></div></body></html>"""
    if idx == 2:
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("linear-gradient(170deg, #F6F7F9 0%, #CCFBF1 100%)", "#0F172A", "#475569")}</style></head><body>
        <div class="canvas"><div class="tag tag-light">{e(d['s2_tag'])}</div><h1>{e(d['s2_h'])}</h1><p class="sub">{e(d['s2_sub'])}</p>
        <div class="phone"><div class="screen" style="padding:118px 42px 0;"><div class="island"></div>
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:22px;">
          <div><div style="font-size:42px;font-weight:900;">{e(d['s2_title'])}</div><div style="font-size:25px;font-weight:700;color:#0F766E;">LS-2026-0001 • 100% Offline</div></div>
          <div style="background:#DCFCE7;color:#15803D;padding:12px 24px;border-radius:999px;font-size:24px;font-weight:800;">✓ Sealed</div>
        </div>
        <div style="display:grid;grid-template-columns:1.25fr 0.85fr 0.85fr;gap:14px;margin-bottom:24px;">
          <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;"><div style="font-size:19px;font-weight:800;color:#64748B;">{e(d['s2_d1'])}</div><div style="font-size:38px;font-weight:900;color:#0F766E;">$2,200</div></div>
          <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;"><div style="font-size:19px;font-weight:800;color:#64748B;">{e(d['s2_d2'])}</div><div style="font-size:38px;font-weight:900;">5</div></div>
          <div style="background:#fff;border-radius:24px;padding:18px 22px;border:2px solid #E2E8F0;"><div style="font-size:19px;font-weight:800;color:#64748B;">{e(d['s2_d3'])}</div><div style="font-size:38px;font-weight:900;">5</div></div>
        </div>
        <div style="background:#fff;border-radius:36px;padding:26px;border:2px solid #E2E8F0;margin-bottom:24px;">
          <div style="display:flex;justify-content:space-between;margin-bottom:18px;"><div style="font-size:32px;font-weight:800;">{e(d['s2_r1'])}</div><div style="background:#DCFCE7;color:#15803D;padding:6px 18px;border-radius:999px;font-size:22px;font-weight:800;">GOOD</div></div>
          <div style="display:grid;grid-template-columns:1fr 1fr;gap:18px;">
            <div style="position:relative;border-radius:24px;overflow:hidden;height:420px;"><img src="{imgs['ki']}" style="width:100%;height:100%;object-fit:cover;"><div class="badge" style="top:16px;left:16px;background:rgba(15,23,42,0.86);">{e(d['in'])}</div></div>
            <div style="position:relative;border-radius:24px;overflow:hidden;height:420px;"><img src="{imgs['ko']}" style="width:100%;height:100%;object-fit:cover;"><div class="badge" style="top:16px;left:16px;background:#0F766E;">{e(d['out'])}</div></div>
          </div>
        </div>
        <div style="background:#fff;border-radius:36px;padding:26px;border:2px solid #E2E8F0;">
          <div style="display:flex;justify-content:space-between;margin-bottom:18px;"><div style="font-size:32px;font-weight:800;">{e(d['s2_r2'])}</div><div style="background:#FEF3C7;color:#B45309;padding:6px 18px;border-radius:999px;font-size:22px;font-weight:800;">FAIR</div></div>
          <div style="position:relative;border-radius:24px;overflow:hidden;height:430px;">
            <img src="{imgs['fl']}" style="width:100%;height:100%;object-fit:cover;">
            <div style="position:absolute;top:215px;left:315px;width:190px;height:110px;border:8px solid #DC2626;border-radius:50%;"></div>
            <div class="badge" style="top:16px;left:16px;background:rgba(15,23,42,0.86);">{e(d['in'])}</div>
          </div>
          <div style="margin-top:16px;display:inline-block;background:#FEE2E2;color:#B91C1C;padding:8px 20px;border-radius:999px;font-size:22px;font-weight:800;">● {e(d['s2_mk'])}</div>
        </div></div></div></div></body></html>"""
    if idx == 3:
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("linear-gradient(160deg, #0F766E 0%, #0D9488 100%)")}</style></head><body>
        <div class="canvas"><div class="tag" style="background:rgba(255,255,255,0.2);color:#fff;border-color:rgba(255,255,255,0.45);">{e(d['s3_tag'])}</div><h1>{e(d['s3_h'])}</h1><p class="sub">{e(d['s3_sub'])}</p>
        <div class="phone"><div class="screen" style="padding:124px 44px 0;"><div class="island"></div>
        <div style="background:#fff;border-radius:36px;padding:34px;border:2px solid #E2E8F0;margin-bottom:28px;">
          <div style="font-size:34px;font-weight:900;margin-bottom:20px;">⚡ {e(d['s3_elec'])}</div>
          <div style="border-radius:26px;overflow:hidden;height:520px;margin-bottom:22px;"><img src="{imgs['mt']}" style="width:100%;height:100%;object-fit:cover;"></div>
          <div style="display:flex;justify-content:space-between;background:#F0FDFA;border:2px solid #5EEAD4;padding:22px 28px;border-radius:20px;font-size:34px;font-weight:900;color:#0F766E;">
            <span>EL-48215</span><span>048215 kWh</span>
          </div>
        </div>
        <div style="background:#fff;border-radius:36px;padding:34px;border:2px solid #E2E8F0;margin-bottom:28px;display:grid;gap:18px;">
          <div style="display:flex;justify-content:space-between;font-size:32px;font-weight:800;"><span>💧 {e(d['s3_wat'])}</span><span style="color:#0F766E;">142.6 m³</span></div>
          <div style="height:2px;background:#E2E8F0;"></div>
          <div style="display:flex;justify-content:space-between;font-size:32px;font-weight:800;"><span>🔥 {e(d['s3_gas'])}</span><span style="color:#0F766E;">884.1 m³</span></div>
        </div>
        <div style="background:#fff;border-radius:36px;padding:34px;border:2px solid #E2E8F0;">
          <div style="font-size:34px;font-weight:900;margin-bottom:18px;">🔑 {e(d['s3_keys'])}</div>
          <div style="display:flex;justify-content:space-between;font-size:30px;font-weight:700;margin-bottom:14px;"><span>Main Entry</span><span style="color:#0F766E;">2</span></div>
          <div style="display:flex;justify-content:space-between;font-size:30px;font-weight:700;margin-bottom:14px;"><span>Mailbox #4B</span><span style="color:#0F766E;">1</span></div>
          <div style="display:flex;justify-content:space-between;font-size:30px;font-weight:700;"><span>Building Fob</span><span style="color:#0F766E;">2</span></div>
        </div></div></div></div></body></html>"""
    if idx == 4:
        return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("linear-gradient(170deg, #0F172A 0%, #134E4A 100%)")}</style></head><body>
        <div class="canvas"><div class="tag">{e(d['s4_tag'])}</div><h1>{e(d['s4_h'])}</h1><p class="sub">{e(d['s4_sub'])}</p>
        <div class="phone"><div class="screen" style="padding:126px 46px 0;"><div class="island"></div>
        <div style="background:#fff;border-radius:36px;padding:38px;border:2px solid #E2E8F0;margin-bottom:28px;">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:22px;"><div style="font-size:32px;font-weight:900;">{e(d['s4_l'])}</div><div style="background:#DCFCE7;color:#15803D;padding:8px 20px;border-radius:999px;font-size:20px;font-weight:900;">✓ SIGNED</div></div>
          <div style="background:#F8FAFC;border:3px dashed #CBD5E1;border-radius:24px;height:300px;display:grid;place-items:center;"><svg viewBox="0 0 600 180" width="660" height="200" fill="none"><path d="M50 130 C95 50, 140 155, 195 75 C245 10, 270 150, 340 90 C395 45, 445 120, 545 85" stroke="#0F172A" stroke-width="11" stroke-linecap="round"/></svg></div>
        </div>
        <div style="background:#fff;border-radius:36px;padding:38px;border:2px solid #E2E8F0;margin-bottom:32px;">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:22px;"><div style="font-size:32px;font-weight:900;">{e(d['s4_t'])}</div><div style="background:#DCFCE7;color:#15803D;padding:8px 20px;border-radius:999px;font-size:20px;font-weight:900;">✓ SIGNED</div></div>
          <div style="background:#F8FAFC;border:3px dashed #CBD5E1;border-radius:24px;height:300px;display:grid;place-items:center;"><svg viewBox="0 0 600 180" width="660" height="200" fill="none"><path d="M60 115 C110 140, 150 40, 210 105 C260 150, 315 55, 390 110 C455 145, 505 70, 545 90" stroke="#0F766E" stroke-width="11" stroke-linecap="round"/></svg></div>
        </div>
        <div style="background:#DCFCE7;border:4px solid #16A34A;border-radius:32px;padding:36px;text-align:center;">
          <div style="font-size:34px;font-weight:900;color:#15803D;margin-bottom:10px;">🔒 {e(d['s4_signed'])}</div>
          <div style="font-size:26px;font-family:ui-monospace,Menlo,monospace;font-weight:800;color:#166534;">SHA-256: 8A4F91C2-E7B03D5F</div>
        </div></div></div></div></body></html>"""
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>{css("linear-gradient(155deg, #1E293B 0%, #0F172A 100%)")}</style></head><body>
    <div class="canvas"><div class="tag">{e(d['s5_tag'])}</div><h1>{e(d['s5_h'])}</h1><p class="sub">{e(d['s5_sub'])}</p>
    <div class="phone"><div class="screen" style="background:#E2E8F0;padding:120px 38px 0;"><div class="island"></div>
    <div style="background:#fff;border-radius:28px;padding:48px;box-shadow:0 24px 60px rgba(15,23,42,.18);height:1640px;">
      <div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:24px;">
        <div><div style="font-size:40px;font-weight:900;">LeaseSnap Handover</div><div style="font-size:24px;color:#64748B;">742 Oak St · Unit 4B</div></div>
        <div style="text-align:right;"><div style="font-size:26px;font-weight:900;color:#0F766E;">LS-2026-0001</div><div style="background:#DCFCE7;color:#15803D;padding:6px 14px;border-radius:999px;font-size:19px;font-weight:900;display:inline-block;margin-top:8px;">✓ SHA-256</div></div>
      </div>
      <div style="height:8px;background:#0F766E;border-radius:99px;margin-bottom:32px;"></div>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:20px;margin-bottom:38px;">
        <div style="position:relative;border-radius:18px;overflow:hidden;height:480px;"><img src="{imgs['ki']}" style="width:100%;height:100%;object-fit:cover;"><div class="badge" style="top:14px;left:14px;background:rgba(15,23,42,0.86);">{e(d['in'])}</div></div>
        <div style="position:relative;border-radius:18px;overflow:hidden;height:480px;"><img src="{imgs['ko']}" style="width:100%;height:100%;object-fit:cover;"><div class="badge" style="top:14px;left:14px;background:#0F766E;">{e(d['out'])}</div></div>
      </div>
      <div style="font-size:24px;font-weight:800;color:#64748B;letter-spacing:0.08em;margin-bottom:16px;">{e(d['s5_sum'])}</div>
      <div style="background:#0F172A;color:#fff;padding:18px 24px;border-radius:14px 14px 0 0;display:flex;justify-content:space-between;font-size:24px;font-weight:800;"><span>Item</span><span>Amount</span></div>
      <div style="padding:24px;border-bottom:2px solid #E2E8F0;display:flex;justify-content:space-between;font-size:30px;font-weight:600;"><span>{e(d['s5_dep'])}</span><span>$2,200.00</span></div>
      <div style="padding:24px;background:#F8FAFC;border-bottom:2px solid #E2E8F0;display:flex;justify-content:space-between;font-size:30px;font-weight:600;color:#DC2626;"><span>{e(d['s5_ded'])}</span><span>-$0.00</span></div>
      <div style="padding:32px 24px;display:flex;justify-content:space-between;align-items:center;"><span style="font-size:34px;font-weight:900;">{e(d['s5_ref'])}</span><span style="font-size:50px;font-weight:900;color:#0F766E;">$2,200.00</span></div>
      <div style="margin-top:42px;background:#F0FDFA;border:3px solid #5EEAD4;border-radius:20px;padding:24px;text-align:center;font-size:25px;font-weight:800;color:#0F766E;">Zero App Ads • Tamper-Evident SHA-256</div>
    </div></div></div></div></body></html>"""


def main():
    imgs = {
        "ki": img_uri("demo_kitchen_movein.jpg"),
        "ko": img_uri("demo_kitchen_moveout.jpg"),
        "fl": img_uri("demo_floor_movein.jpg"),
        "mt": img_uri("demo_meter.jpg"),
    }
    with tempfile.TemporaryDirectory() as tmp:
        td = pathlib.Path(tmp)
        for lang, d in LOCALES.items():
            out_dir = OUT_ROOT / lang
            docs_dir = DOCS_OUT_ROOT / lang
            out_dir.mkdir(parents=True, exist_ok=True)
            docs_dir.mkdir(parents=True, exist_ok=True)
            for idx in range(1, 6):
                hf = td / f"{lang}_0{idx}.html"
                out_png = out_dir / f"0{idx}.png"
                hf.write_text(build_html(idx, d, imgs), encoding="utf-8")
                subprocess.run([
                    CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--window-size=1290,2796", "--virtual-time-budget=2000",
                    f"--screenshot={out_png}", hf.as_uri()
                ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                (docs_dir / f"0{idx}.png").write_bytes(out_png.read_bytes())
                print(f"Rendered {lang}/0{idx}.png ({out_png.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
