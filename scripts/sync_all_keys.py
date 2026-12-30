import os
import json

RES_DIR = "Sources/SmartClickCore/Resources"
LANGS = ["ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN", "vi"]

def main():
    en_path = os.path.join(RES_DIR, "en.json")
    with open(en_path, 'r', encoding='utf-8') as f:
        en_dict = json.load(f)

    for lang in LANGS:
        path = os.path.join(RES_DIR, f"{lang}.json")
        if not os.path.exists(path):
            d = {}
        else:
            with open(path, 'r', encoding='utf-8') as f:
                d = json.load(f)

        added = 0
        for k, v in en_dict.items():
            if k not in d:
                d[k] = v
                added += 1

        with open(path, 'w', encoding='utf-8') as f:
            json.dump(d, f, ensure_ascii=False, indent=2)
        print(f"Synced {lang}.json: added {added} missing keys")

if __name__ == "__main__":
    main()
