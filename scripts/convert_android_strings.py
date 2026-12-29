import os
import json
import xml.etree.ElementTree as ET
import re

ANDROID_RES_DIR = "../../android/app/src/main/res"
OUTPUT_DIR = "Sources/SmartClickCore/Resources"

# Map Android resource folder suffixes to language codes
FOLDER_TO_LANG = {
    "values": "en",
    "values-ar": "ar",
    "values-de": "de",
    "values-es": "es",
    "values-fr": "fr",
    "values-hi": "hi",
    "values-in": "id",
    "values-it": "it",
    "values-ja": "ja",
    "values-ko": "ko",
    "values-nl": "nl",
    "values-pl": "pl",
    "values-pt-rBR": "pt-BR",
    "values-ru": "ru",
    "values-th": "th",
    "values-tr": "tr",
    "values-vi": "vi",
    "values-zh-rCN": "zh-CN"
}

def convert_format(text):
    if not text:
        return ""
    # Convert Android string formatting %1$s, %2$s -> %@
    text = re.sub(r'%\d+\$s', '%@', text)
    text = re.sub(r'%s', '%@', text)
    # Convert Android string formatting %1$d -> %d
    text = re.sub(r'%\d+\$d', '%d', text)
    # Unescape quotes and newlines
    text = text.replace(r'\'', "'").replace(r'\"', '"').replace(r'\\n', '\n')
    return text

def parse_strings_xml(file_path):
    strings = {}
    try:
        tree = ET.parse(file_path)
        root = tree.getroot()
        for child in root:
            if child.tag == 'string':
                name = child.get('name')
                val = child.text or ""
                strings[name] = convert_format(val)
            elif child.tag == 'plurals':
                name = child.get('name')
                for item in child:
                    if item.tag == 'item':
                        q = item.get('quantity')
                        val = item.text or ""
                        strings[f"{name}_{q}"] = convert_format(val)
    except Exception as e:
        print(f"Error parsing {file_path}: {e}")
    return strings

def main():
    os.makedirs(OUTPUT_DIR, exist_ok=True)

    for folder, lang_code in FOLDER_TO_LANG.items():
        xml_path = os.path.join(ANDROID_RES_DIR, folder, "strings.xml")
        if os.path.exists(xml_path):
            data = parse_strings_xml(xml_path)
            res_name = lang_code.replace("-", "_")
            out_path = os.path.join(OUTPUT_DIR, f"{res_name}.json")
            with open(out_path, 'w', encoding='utf-8') as f:
                json.dump(data, f, ensure_ascii=False, indent=2)
            print(f"Converted {xml_path} -> {out_path} ({len(data)} keys)")
        else:
            print(f"Warning: {xml_path} not found")

if __name__ == "__main__":
    main()
