"""Check Simplified Chinese key coverage and variadic format compatibility."""
import json
import plistlib
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1] / "LiDARScanner"
pair = re.compile(r'^\s*("(?:[^"\\]|\\.)*")\s*=\s*("(?:[^"\\]|\\.)*");\s*$', re.M)
spec = re.compile(r'%(?:\d+\$)?(?:lld|d|@|f)')
def read(path):
    contents = path.read_text()
    result = {}
    for key, value in pair.findall(contents):
        key = json.loads(key)
        assert key not in result, (path, key)
        result[key] = json.loads(value)
    assert len(result) == sum(1 for line in contents.splitlines() if line.lstrip().startswith('"')), path
    return result

for table in ("InfoPlist", "Localizable"):
    en = read(root / "en.lproj" / f"{table}.strings")
    zh = read(root / "zh-Hans.lproj" / f"{table}.strings")
    assert en and en.keys() <= zh.keys(), (table, en.keys() - zh.keys())
    for key in en:
        assert zh[key] and spec.findall(en[key]) == spec.findall(zh[key]), (table, key)
    print(f"{table}: {len(en)} source keys, {len(zh)} Chinese keys")

with (root / "Info.plist").open("rb") as file:
    assert "zh-Hans" in plistlib.load(file)["CFBundleLocalizations"]
