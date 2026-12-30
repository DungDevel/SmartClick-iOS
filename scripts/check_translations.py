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
        if not os.path.exists(path):
            print(f"Missing {lang}.json")
            continue
        with open(path, 'r', encoding='utf-8') as f:
            d = json.load(f)

        identical = 0
        total = len(en_dict)
        for k, v in en_dict.items():
            if k in d and d[k] == v:
                identical += 1
        print(f"Lang {lang}: {identical} identical out of {total} keys")

if __name__ == "__main__":
    main()
