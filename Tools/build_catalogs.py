"""Generate Xcode resources and reviewable store drafts from local translations."""
import json, re, html
from pathlib import Path

root = Path(__file__).resolve().parents[1]
store = root/'StoreDraft'
app = root/'FixLensAR'
raw = store/'translations'
def read(path):
    return json.loads(path.read_text(encoding='utf8'))
def dump(path, value):
    path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf8')

nav = [line.split('|') for line in (root/'Tools/navigation.tsv').read_text(encoding='utf8').splitlines()]
langs = dict(pb='pt-BR',pt='pt-PT',zh='zh-Hans',zt='zh-Hant')
draft = read(store/'inspections.json')
keys = list(read(raw/'en.json'))
plans=dict(line.split('|') for line in (root/'Tools/plans.txt').read_text(encoding='utf8').splitlines())
tables = {}
review = {}
rows = dict(re.findall(r'"([\w-]+)": "([^"]+\|[^"]+)"', (app/'Models/FixLensModels.swift').read_text(encoding='utf8')))
for lang,*labels in nav:
    assert len(labels)==9
    code=langs.get(lang,lang)
    source=raw/f'{lang}.json'
    if not source.exists(): continue
    values=read(source)
    assert list(values)==keys
    fixes=dict(zip(nav[0][1:],labels))
    words=rows['pt' if lang=='pt' else 'zh' if lang=='zh' else code].split('|')
    fixes.update(dict(zip(['Appliance','Save','Washing Machine','Dishwasher','Fridge','Boiler'],[words[3],words[7],*words[9:13]])))
    fixes.update(read(root/'Tools/translation_fixes.json').get(code,{}))
    fixes['OCR']='OCR'
    for phrase in keys:
        if phrase.startswith(('Keep three appliance records','The free plan includes')):
            fixes[phrase]=plans[code]
    values.update(fixes)
    flags=[]
    for key,text in values.items():
        text=html.unescape(text).replace('▁',' ').replace('@@ ','').strip()
        text=re.sub(r'\s+([.,!?।])',r'\1',text)
        text=re.sub(r'(\b[\w-]+)(?:\s+\1\b)+',r'\1',text,flags=re.I)
        if not text or '<unk>' in text or '�' in text or len(text)>max(45,3*len(key)) or re.search(r'(.{2,20})\1{3}',text) or not any(c.isalpha() for c in text):
            flags.append(key)
            text=key
        if lang!='en' and text.casefold()==key.casefold() and key not in fixes:
            flags.append(key)
        values[key]=text
    review[code]=sorted(set(flags))
    tables[code]=values
dump(store/'review-flags.json',review)
print(len(tables),'tables,',sum(map(len,review.values())),'flagged entries')
if len(tables)!=45: raise SystemExit('Waiting for '+str(set(langs.get(row[0],row[0]) for row in nav)-tables.keys()))
def catalog(name,pairs):
    strings={}
    for key,phrase in pairs.items():
        strings[key]={'extractionState':'manual','localizations':{lang:{'stringUnit':{'state':'translated','value':data[phrase]}} for lang,data in tables.items()}}
    dump(app/(name+'.xcstrings'),dict(sourceLanguage='en',strings=strings,version='1.0'))
camera='Read appliance labels and place markers on visible surfaces.'
catalog('InfoPlist',{'NSCameraUsageDescription':camera})
catalog('Interface',{k:k for k in keys})
listings={}
for code,data in draft.items():
    lang=code if code in tables else code.split('-')[0]
    table=tables[lang]
    words=rows[{'pt-PT':'pt','zh-Hans':'zh'}.get(lang,lang)].split('|')
    keywords=[]
    for word in [words[i] for i in (3,5,8,9,10,11,12,2)]+[table['Calendar'],'AR']:
        if word not in keywords and len(','.join(keywords+[word]).encode())<=100: keywords.append(word)
    listings[code]=dict(name="FixLens AR",subtitle=data["headline"],promotionalText=data["description"],keywords=','.join(keywords),description='\n\n'.join([data['description'],table['The free plan includes three appliance records. Pro adds unlimited records and PDF export. Property Pro also groups appliances by location.'],table['Privacy Policy']+' https://github.com/lanray07/FixLens-AR/blob/main/PRIVACY_POLICY.md',table['Terms of Use (EULA)']+' https://www.apple.com/legal/internet-services/itunes/dev/stdeula/']))
assert len(listings)==50
dump(store/'listings.json',listings)
