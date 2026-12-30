import os
import json

RES_DIR = "Sources/SmartClickCore/Resources"
LANGS = ["ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]

EXEMPT_KEYS_PREFIX = ["language_", "app_name", "pro", "premium", "smartclick_premium", "wifi"]
EXEMPT_VALUES = ["SmartClick", "Samsung", "LG", "Roku", "Sony", "Vizio", "Premium", "Wi-Fi", "VPN", "PSK", "OK", "PRO", "Free", "Ad · Sponsored", "$1.99 / week", "$19.99 / year", "$49.99 once", "PNG", "JPEG"]

def main():
    en_path = os.path.join(RES_DIR, "en.json")
    with open(en_path, 'r', encoding='utf-8') as f:
        en_dict = json.load(f)

    for lang in LANGS:
        path = os.path.join(RES_DIR, f"{lang}.json")
        with open(path, 'r', encoding='utf-8') as f:
            d = json.load(f)

        non_exempt_identical = []
        for k, v in en_dict.items():
            if k in d and d[k] == v:
                if any(k.startswith(p) for p in EXEMPT_KEYS_PREFIX) or v in EXEMPT_VALUES or v.isdigit() or not any(c.isalpha() for c in v):
                    continue
                non_exempt_identical.append((k, v))
        print(f"Lang {lang}: {len(non_exempt_identical)} non-exempt identical keys")
        if non_exempt_identical:
            print("  Sample:", non_exempt_identical[:5])

if __name__ == "__main__":
    main()
