"""Package validated native PNGs and store copy without modifying the images."""
from pathlib import Path
import json
import subprocess
import sys
import zipfile

root = Path(__file__).resolve().parents[1]
folder = Path(sys.argv[1])
for script,args in [('check_catalogs',[]),('check_previews',[str(folder)])]:
    subprocess.run([sys.executable,str(root/'Tools'/f'{script}.py'),*args],check=True)
listings=json.loads((root/'StoreDraft/listings.json').read_text(encoding='utf8'))
target = folder.with_suffix('.zip')
with zipfile.ZipFile(target, 'x') as archive:
    for locale, metadata in listings.items():
        archive.writestr(f'{locale}/listing.json',json.dumps(metadata,ensure_ascii=False,indent=2))
        for device in ['iPhone','iPad']:
            for i,page in enumerate(['inventory','label','calendar'],1):
                archive.write(folder/device/f'{locale}-{page}.png',f'{locale}/{device}/{i}-{page}.png')
with zipfile.ZipFile(target) as archive:
    assert len(archive.namelist())==350 and archive.testzip() is None
print(target)
