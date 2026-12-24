"""Create the game's in-app purchases in App Store Connect (safe to run again: it fills in what is missing).

For each product: create it, add Arabic and English names, set the price (Saudi riyal base, Apple
converts for every other country), make it available everywhere, and attach the review screenshot.
Reads the API key from env (ASC_KEY_ID, ASC_ISSUER_ID, key file at ASC_KEY_PATH), as in CI.

python3 tools/asc_iap.py <app id> [review screenshot.png]
"""
import hashlib, json, os, sys, time, urllib.error, urllib.request
import jwt

APP = sys.argv[1]
SHOT = sys.argv[2] if len(sys.argv) > 2 else None   # can be added later by running again
PREFIX = "com.tahaddaniquiz.app.pack."
# id, type, SAR price, Arabic name, Arabic description, English name, English description
PRODUCTS = [
    ("gulf", "NON_CONSUMABLE", "2.99", "السعودية والخليج", "أسئلة عن المدن والتاريخ والعادات", "Saudi and Gulf Pack", "Questions on cities, history, customs"),
    ("kora", "NON_CONSUMABLE", "2.99", "كورة", "أسئلة عن الدوري وكأس العالم", "Football Pack", "Questions on the league and World Cup"),
    ("deen", "NON_CONSUMABLE", "2.99", "دين", "أسئلة عن القرآن والسيرة", "Islamic Pack", "Questions on the Quran and Seerah"),
    ("gen80", "NON_CONSUMABLE", "2.99", "جيل الثمانينات", "أسئلة عن رسوم ومسلسلات الطيبين", "80s Generation Pack", "Questions on 80s cartoons and shows"),
    ("gen90", "NON_CONSUMABLE", "2.99", "جيل التسعينات", "أسئلة عن ذكريات التسعينات", "90s Generation Pack", "Questions on 90s memories"),
    ("gen2000", "NON_CONSUMABLE", "2.99", "جيل الألفين", "أسئلة عن ذكريات الألفين", "2000s Generation Pack", "Questions on 2000s memories"),
    ("all", "NON_CONSUMABLE", "9.99", "الباقة الكاملة", "كل المواضيع، واللي بتنزل بعدين", "Full Access", "Every topic, including future ones"),
]

KEY = open(os.environ["ASC_KEY_PATH"]).read()
def token():
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
                      KEY, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})

def api(method, path, body=None):
    url = path if path.startswith("http") else "https://api.appstoreconnect.apple.com" + path
    req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            t = r.read()
            return json.loads(t) if t else {}
    except urllib.error.HTTPError as e:
        msg = e.read().decode()[:600]
        print(f"   ! {method} {path.split('?')[0]} -> {e.code} {msg}")
        return None

def all_pages(path):
    out, nxt = [], path
    while nxt:
        r = api("GET", nxt)
        if not r: break
        out += r.get("data", [])
        nxt = r.get("links", {}).get("next")
    return out

territories = [t["id"] for t in all_pages("/v1/territories?limit=200")]
print("territories:", len(territories))
shot = open(SHOT, "rb").read() if SHOT else None
failed = 0

for pid, kind, price, ar_name, ar_desc, en_name, en_desc in PRODUCTS:
    full = PREFIX + pid
    print("==", full, price, "SAR")
    found = api("GET", f"/v1/apps/{APP}/inAppPurchasesV2?filter[productId]={full}")
    if found and found["data"]:
        iap = found["data"][0]["id"]
        print("   exists", iap, found["data"][0]["attributes"].get("state"))
    else:
        r = api("POST", "/v2/inAppPurchases", {"data": {"type": "inAppPurchases",
            "attributes": {"name": en_name, "productId": full, "inAppPurchaseType": kind,
                           "reviewNote": "Open the shop and tap the price button next to the pack."},
            "relationships": {"app": {"data": {"type": "apps", "id": APP}}}}})
        if not r: failed += 1; continue
        iap = r["data"]["id"]
        print("   created", iap)

    # names
    have = {l["attributes"]["locale"] for l in all_pages(f"/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations")}
    for loc, n, d in (("ar-SA", ar_name, ar_desc), ("en-US", en_name, en_desc)):
        if loc not in have:
            api("POST", "/v1/inAppPurchaseLocalizations", {"data": {"type": "inAppPurchaseLocalizations",
                "attributes": {"locale": loc, "name": n, "description": d},
                "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap}}}}})

    # price (Saudi base; other countries follow Apple's equalisation)
    points = all_pages(f"/v2/inAppPurchases/{iap}/pricePoints?filter[territory]=SAU&limit=200")
    best = min(points, key=lambda p: abs(float(p["attributes"]["customerPrice"]) - float(price)), default=None)
    if best:
        print("   price point", best["attributes"]["customerPrice"])
        r = api("POST", "/v1/inAppPurchasePriceSchedules", {
            "data": {"type": "inAppPurchasePriceSchedules", "relationships": {
                "inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap}},
                "baseTerritory": {"data": {"type": "territories", "id": "SAU"}},
                "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${p0}"}]}}},
            "included": [{"type": "inAppPurchasePrices", "id": "${p0}", "attributes": {"startDate": None},
                          "relationships": {"inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": best["id"]}}}}]})
        if r is None: failed += 1
    else:
        print("   ! no SAU price points"); failed += 1

    # every country
    api("POST", "/v1/inAppPurchaseAvailabilities", {"data": {"type": "inAppPurchaseAvailabilities",
        "attributes": {"availableInNewTerritories": True},
        "relationships": {"inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap}},
                          "availableTerritories": {"data": [{"type": "territories", "id": t} for t in territories]}}}})

    # review screenshot
    cur = shot and api("GET", f"/v2/inAppPurchases/{iap}/appStoreReviewScreenshot")
    if shot and not (cur and cur.get("data")):
        r = api("POST", "/v1/inAppPurchaseAppStoreReviewScreenshots", {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots",
            "attributes": {"fileName": "shop.png", "fileSize": len(shot)},
            "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap}}}}})
        if r:
            sid = r["data"]["id"]
            for op in r["data"]["attributes"]["uploadOperations"]:
                part = shot[op["offset"]:op["offset"] + op["length"]]
                req = urllib.request.Request(op["url"], method=op["method"], data=part,
                                             headers={h["name"]: h["value"] for h in op.get("requestHeaders", [])})
                urllib.request.urlopen(req).read()
            api("PATCH", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{sid}", {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots",
                "id": sid, "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(shot).hexdigest()}}})
            print("   screenshot uploaded")
        else:
            failed += 1

    state = api("GET", f"/v2/inAppPurchases/{iap}")
    print("   state:", state and state["data"]["attributes"].get("state"))

print("FAILED STEPS:", failed)
sys.exit(failed > 0)
