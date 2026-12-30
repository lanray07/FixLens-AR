"""Validate resource completeness independently of the translation models."""
import json
import re
from pathlib import Path
root = Path(__file__).resolve().parents[1]
app = root / "FixLensAR"
def read(path):
    return json.loads(path.read_text(encoding="utf8"))
def audit(name):
    entries=read(app / (name+".xcstrings"))["strings"]
    langs=set(next(iter(entries.values()))["localizations"])
    assert len(langs)==45
    for key,entry in entries.items():
        assert set(entry["localizations"]) == langs,key
        for lang,localization in entry["localizations"].items():
            value=localization["stringUnit"]["value"]
            assert value.strip() and not re.search(r"<unk>|�|▁|@@ |%[@ds]|\\\(", value),(lang,key,value)
    print(name,len(entries),len(langs))
    return entries,langs
entries,langs=audit("Interface")
assert audit("InfoPlist")[1]==langs
strings=set()
for file in app.rglob("*.swift"):
    strings.update(re.findall(r'\btr\("([^"]+)"\)',file.read_text(encoding="utf8")))
assert not strings-entries.keys(),strings-entries.keys()
print(len(strings),"literal lookups covered")
listings=read(root/"StoreDraft/listings.json")
assert len(listings)==50 and listings.keys()==read(root/"StoreDraft/inspections.json").keys()
for code,row in listings.items():
    assert code in langs or code.split("-")[0] in langs
    assert 0<len(row["keywords"].encode())<=100 and 0<len(row["name"])<=30
    assert 0<len(row["subtitle"])<=30 and 0<len(row["promotionalText"])<=170
    assert 0<len(row["description"])<=4000
    assert "PRIVACY_POLICY.md" in row["description"] and "stdeula/" in row["description"]
print("50 listing field and link checks passed")
