#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "=== 1. Swift typecheck (Sources/LeaseKit) ==="
SDK="$(xcrun --show-sdk-path 2>/dev/null || true)"
swiftc -typecheck -sdk "$SDK" $(find Sources/LeaseKit -name '*.swift')
echo "OK: LeaseKit typecheck passed"

echo "=== 2. Swift parse (LeaseSnapApp + Tests) ==="
find LeaseSnapApp Tests -name '*.swift' -print0 | xargs -0 swiftc -parse
echo "OK: LeaseSnapApp & Tests syntax passed"

echo "=== 3. plutil lint ==="
plutil -lint \
  LeaseSnap.xcodeproj/project.pbxproj \
  LeaseSnapApp/Resources/Info.plist \
  LeaseSnapApp/Resources/PrivacyInfo.xcprivacy \
  LeaseSnapApp/Resources/*.lproj/Localizable.strings \
  LeaseSnapApp/Resources/*.lproj/InfoPlist.strings

echo "=== 4. JSON validation ==="
for jf in LeaseSnapApp/Resources/LeaseSnap.storekit $(find LeaseSnapApp/Resources/Assets.xcassets -name 'Contents.json'); do
  python3 -m json.tool "$jf" > /dev/null
done
echo "OK: All JSON files valid"

echo "=== 5. Localization parity, pbxproj coverage, trademarks & iOS 16 compat ==="
python3 - << 'PY'
import pathlib, plistlib, re, subprocess
from collections import defaultdict

root = pathlib.Path(".")
pbx = (root / "LeaseSnap.xcodeproj/project.pbxproj").read_text()
swift_files = sorted(list((root / "Sources/LeaseKit").rglob("*.swift")) + list((root / "LeaseSnapApp").rglob("*.swift")))
missing = [f.as_posix() for f in swift_files if f.as_posix() not in pbx]
assert not missing, f"Missing Swift files in pbxproj: {missing}"
for req in ["PrivacyInfo.xcprivacy", "InfoPlist.strings", "LeaseSnap.storekit"]:
    assert req in pbx, f"{req} missing from pbxproj"
print(f"OK: pbxproj covers all {len(swift_files)} Swift files + PrivacyInfo + InfoPlist + storekit")

langs = ["en", "de", "es", "fr"]
for name in ["Localizable.strings", "InfoPlist.strings"]:
    tables = {}
    for lang in langs:
        p = root / f"LeaseSnapApp/Resources/{lang}.lproj/{name}"
        xml = subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(p)])
        tables[lang] = plistlib.loads(xml)
    en_keys = set(tables["en"].keys())
    spec_re = re.compile(r"%(?:\d+\$)?[@dDuUxXfFeEgGcCsSp]|%lld|%ld|%llu")
    for lang in langs:
        t = tables[lang]
        assert set(t.keys()) == en_keys, f"{name} [{lang}] key mismatch"
        for k, v in t.items():
            assert v.strip(), f"{name} [{lang}] empty value for {k}"
            assert sorted(spec_re.findall(v)) == sorted(spec_re.findall(tables["en"][k])), f"{name} [{lang}] specifier mismatch for {k}"
    print(f"OK: {name} parity verified ({len(en_keys)} keys x 4 languages)")
    if name == "Localizable.strings":
        code_keys = set()
        for p in swift_files:
            for m in re.findall(r'L10n\.(?:tr|format)\("([^"]+)"', p.read_text()):
                code_keys.add(m)
        miss = sorted(code_keys - en_keys)
        assert not miss, f"Missing L10n keys: {miss}"
        print(f"OK: All {len(code_keys)} L10n references exist")

decls = defaultdict(list)
for f in swift_files:
    for idx, line in enumerate(f.read_text().splitlines(), 1):
        m = re.match(r'^(?:public |private |internal |fileprivate )?(?:final )?(?:struct|class|enum|protocol|actor)\s+([A-Za-z_]\w*)', line)
        if m:
            decls[m.group(1)].append(f"{f.as_posix()}:{idx}")
dups = {k: v for k, v in decls.items() if len(v) > 1}
assert not dups, f"Duplicate top-level Swift types: {dups}"
print("OK: Zero duplicate top-level Swift types")

# Trademark check inside app binary & ASO
trademarks = ["rentcheck", "zinspector", "ztenant", "happyco", "companycam"]
for target in list((root / "Sources").rglob("*.swift")) + list((root / "LeaseSnapApp").rglob("*")) + [root / "AppStore/ASO_METADATA.md"]:
    if target.is_file() and target.suffix in {".swift", ".strings", ".plist", ".md"}:
        txt = target.read_text(encoding="utf-8", errors="ignore").lower()
        for tm in trademarks:
            assert tm not in txt, f"Forbidden trademark '{tm}' in {target}"
print("OK: Zero third-party trademarks in binary & ASO")
PY

if grep -rn "import LeaseKit" LeaseSnapApp/ >/dev/null; then
  echo "FAIL: Found 'import LeaseKit' inside LeaseSnapApp/"
  exit 1
fi
if grep -rnE "@Observable|#Preview|#Predicate|ContentUnavailableView|\.contentMargins|\.scrollBounceBehavior|navigationDestination\(item:" LeaseSnapApp/ Sources/ >/dev/null; then
  echo "FAIL: Found iOS 17+/Swift 5.9+ incompatible API"
  exit 1
fi
echo "OK: Module boundaries & iOS 16 compatibility clean"

echo "=== 6. App Store screenshots (1290x2796) ==="
SHOT_COUNT=0
for lang in en de es fr; do
  for idx in 01 02 03 04 05; do
    for base in "AppStore/Screenshots" "docs/assets/screenshots"; do
      f="$base/$lang/$idx.png"
      test -f "$f" || { echo "FAIL: Missing $f"; exit 1; }
      dims="$(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixelWidth/{w=$2} /pixelHeight/{h=$2} END{print w"x"h}')"
      test "$dims" = "1290x2796" || { echo "FAIL: $f is $dims"; exit 1; }
      SHOT_COUNT=$((SHOT_COUNT + 1))
    done
  done
done
echo "OK: All $SHOT_COUNT screenshot copies verified at 1290x2796"

echo "=== 7. docs/ zero broken-image audit ==="
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$CHROME" ]; then
  for page in "docs/index.html" "docs/move-in-inspection-app.html" "docs/wohnungsuebergabeprotokoll-app.html" "docs/etat-des-lieux-app.html"; do
    dom="$("$CHROME" --headless=new --disable-gpu --no-sandbox --virtual-time-budget=2500 --dump-dom "file://$ROOT/$page" 2>/dev/null)"
    python3 - "$page" "$dom" "$ROOT/docs" << 'PY'
import pathlib, re, sys
page, dom, docs_root = sys.argv[1], sys.argv[2], pathlib.Path(sys.argv[3])
dom_no_js = re.sub(r'<script\b[^>]*>.*?</script>', '', dom, flags=re.S | re.I)
srcs = re.findall(r'<img[^>]+src="([^"]+)"', dom_no_js)
assert srcs, f"No images in {page}"
for s in srcs:
    if s.startswith("data:") or s.startswith("http"): continue
    target = (docs_root / s).resolve()
    assert target.exists() and target.stat().st_size > 0, f"Broken image in {page}: {s}"
print(f"OK: {page} ({len(srcs)} images verified)")
PY
  done
fi

if [ -d "/Applications/Xcode.app" ]; then
  echo "=== 8. swift test + xcodebuild Debug Simulator ==="
  export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  swift test
  xcodebuild -project LeaseSnap.xcodeproj -scheme LeaseSnap -destination 'generic/platform=iOS Simulator' CODE_SIGN_ALLOWED=NO build
  echo "OK: swift test & xcodebuild succeeded"
fi
echo "=== ALL CHECKS PASSED ==="
