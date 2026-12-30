"""Exercise the production Swift matching logic without importing iOS-only frameworks."""
from pathlib import Path
import subprocess
import tempfile
import re
import json

root = Path(__file__).resolve().parents[1]
source = (root / "FixLensAR/Models/FixLensModels.swift").read_text(encoding="utf8")
types = source[source.index("enum ApplianceType"):source.index("enum MaintenanceDifficulty")]
copy = source[source.index("struct InspectionCopy"):]
codes = "ar-SA bn-IN ca zh-Hans zh-Hant hr cs da nl-NL en-AU en-CA en-GB en-US fi fr-FR fr-CA de-DE el gu-IN he hi hu id it ja kn-IN ko ms ml-IN mr-IN nb or-IN pl pt-BR pt-PT pa-IN ro ru sk sl es-MX es-ES sv ta-IN te-IN th tr uk ur-PK vi".split()
workflow = (root / ".github/workflows/inspection-preview.yml").read_text()
assert len(set(codes)) == 50 and " ".join(codes) in workflow
draft = json.loads((root / "StoreDraft/inspections.json").read_text(encoding="utf8"))
assert set(draft) == set(codes)
assert all(item["headline"] in copy and item["description"] for item in draft.values())
for row in re.findall(r'": "(.+?)",', copy.split('static let headlines')[0]):
    assert len(row.split("|")) == 14 and all(row.split("|")), row
checks = '''
let english = InspectionCopy(Locale(identifier: "en"))
for id in "ar-SA bn-IN ca zh-Hans zh-Hant hr cs da nl-NL en-AU en-CA en-GB en-US fi fr-FR fr-CA de-DE el gu-IN he hi hu id it ja kn-IN ko ms ml-IN mr-IN nb or-IN pl pt-BR pt-PT pa-IN ro ru sk sl es-MX es-ES sv ta-IN te-IN th tr uk ur-PK vi".split(separator: " ") {
    let copy = InspectionCopy(Locale(identifier: String(id)))
    precondition(copy.words.count == 14)
    precondition(id.hasPrefix("en") || copy.add != english.add, String(id))
    precondition(copy.suggest(copy.washer) == .washingMachine, String(id))
    precondition(copy.suggest(copy.dishwasher) == .dishwasher, String(id))
}
precondition(english.suggest("dishwasher E24") == .dishwasher)
precondition(english.suggest("Fridge and boiler") == nil)
precondition(english.suggest("WM 4200") == nil)
precondition(InspectionCopy(Locale(identifier: "xx")).add == english.add)
print("50 locale selections and label checks passed")
'''
with tempfile.TemporaryDirectory() as folder:
    test = Path(folder) / "main.swift"
    test.write_text("import Foundation\nfunc tr(_ value: String) -> String { value }\n" + types + copy + checks, encoding="utf8")
    exe = Path(folder) / "check.exe"
    subprocess.run(["swiftc", str(test), "-o", str(exe)], check=True)
    subprocess.run([str(exe)], check=True)
