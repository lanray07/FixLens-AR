"""Validate the simulator artifact with Pillow. Does not modify screenshots."""
from pathlib import Path
from PIL import Image
import hashlib
import itertools
import json
import sys

root = Path(__file__).resolve().parents[1]
locales = json.loads((root / "StoreDraft/inspections.json").read_text(encoding="utf8"))
folder = Path(sys.argv[1])
errors = []
for device, sizes in {"iPhone": {(1320, 2868), (1290, 2796)}, "iPad": {(2064, 2752), (2048, 2732)}}.items():
    seen = {}
    for code, screen in itertools.product(locales, ["label","inventory","calendar"]):
        path = folder / device / f"{code}-{screen}.png"
        if not path.exists():
            errors.append(f"missing {path.name}")
            continue
        with Image.open(path) as image:
            if image.mode == "RGBA" and image.getextrema()[3][0] != 255:
                errors.append(f"{path.name} transparency")
            if image.size not in sizes:
                errors.append(f"{path.name} unexpected size {image.size}")
            w, h = image.size
            area = image.crop((0,h//10,w,h*3//4)).convert("RGB")
            if max(high-low for low,high in area.getextrema()) < 65:
                errors.append(f"{path.name} low contrast")
            fingerprint = hashlib.sha256(area.tobytes()).hexdigest()
            prior, prev_screen = seen.setdefault(fingerprint,(code, screen))
            if prev_screen != screen or locales[prior] != locales[code]:
                errors.append(f"{path.name} matches {prior}")
    print(device, len(seen), "distinct images")
print(*errors, sep="\n")
sys.exit(bool(errors))
