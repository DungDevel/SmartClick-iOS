import os
import json

RES_DIR = "Sources/SmartClickCore/Resources"
LANGS = ["ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]

def main():
    en_path = os.path.join(RES_DIR, "en.json")
    with open(en_path, 'r', encoding='utf-8') as f:
        en_dict = json.load(f)

    for lang in LANGS:
        path = os.path.join(RES_DIR, f"{lang}.json")
        with open(path, 'r', encoding='utf-8') as f:
            d = json.load(f)

        identical_keys = [k for k, v in en_dict.items() if k in d and d[k] == v]
        print(f"--- {lang} ({len(identical_keys)} identical) ---")
        print(identical_keys[:15])

if __name__ == "__main__":
    main()
