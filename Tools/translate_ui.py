import json, re, sys, os
from pathlib import Path
import ctranslate2 as ct
import sentencepiece as sp

root = Path(__file__).resolve().parents[1]
app = root / "FixLensAR"
out = root / "StoreDraft" / "translations"
out.mkdir(exist_ok=True)
extra = Path(os.environ.get("FIXLENS_MODELS", "D:/CoinBriefModels"))
models = [Path.home()/".local/share/argos-translate/packages", extra]
keys = set("""Inspection history
Maintenance checks
Add a record
Scan a model label or enter it manually.
Read appliance labels and place markers on visible surfaces.
Subscription
Minutes
Generated reports
Read next check
Select a component and tap the surface to mark it.
Voice playback
Appliance records
Check your model manual.
Property report
Follow the manual. Contact a qualified professional for repairs.
Record the external label and any displayed warnings.
Visible components
No open tasks
Reminder
View history
Scan labels, plan checks and record observations for each appliance.
Use the camera on supported devices or enter model details manually. Set an inspection date and keep a history of observations. Place your own AR markers on detected surfaces.
The free plan includes three appliance records. Pro adds unlimited records and PDF export. Property Pro also groups appliances by location.
Automatic renewal
Monthly
Yearly
Camera
Language
System
Unavailable
Home
Device
Due
Observation
Open tasks
Save
Cancel
Close
Remove
Done
Choose a model
Show all
Check the appliance manual for this code.
Safety
No inspection history
Settings
Manage subscriptions""".splitlines())
for path in app.rglob("*.swift"):
    if path.stem in ["RemoteAIService","SpeechRecognitionService","WaveformAnimationManager","VoiceRecordingService","OCRScannerService","AppTheme","LegalLinks","FixLensARApp"]: continue
    for line in path.read_text(encoding='utf8').split('struct InspectionCopy')[0].splitlines():
        if 'AppStorage(' in line or 'UserDefaults.' in line: continue
        for term in re.findall(r'"([^"\\]+)"', line):
            if term != term.strip() or not re.match('[A-Z]',term) or term.startswith(('FixLens Pro','Property Pro','FIXLENS','WM ','ARGuide','Model Placeholder')) or term in ['FixLens AR','PDF','OK','AR','E24','Routine','Professional','Maintenance','Property Report'] or '(' in term and ')' not in term: continue
            keys.add(term)
keys.update(['Routine','Professional','Maintenance','Property Report'])
keys=sorted(keys)
def save(lang, data):
    (out/f'{lang}.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf8')
save('en',dict(zip(keys,keys)))
print(len(keys),flush=True)
indic=dict(gu='guj_Gujr',kn='kan_Knda',ml='mal_Mlym',mr='mar_Deva',pa='pan_Guru',ta='tam_Taml',te='tel_Telu')
indic["or"]="ory_Orya"
for lang in sys.argv[1:]:
    bpe=None
    if lang in indic:
        folder=extra/'indic'
        src,tgt=[sp.SentencePieceProcessor(model_file=str(folder/'vocab'/f'model.{suffix}')) for suffix in ('SRC','TGT')]
        prefix=['eng_Latn',indic[lang]]
    else:
        folder=next(p for base in models for p in base.glob('*en_'+lang+'*') if (p/'model/model.bin').exists())
        if (folder/'bpe.model').exists():
            from subword_nmt.apply_bpe import BPE
            from sacremoses import MosesTokenizer, MosesDetokenizer
            bpe=BPE((folder/'bpe.model').open(encoding='utf8'))
            tok=MosesTokenizer(lang="en")
            detok=MosesDetokenizer(lang=lang)
        else:
            src=tgt=sp.SentencePieceProcessor(model_file=str(folder/'sentencepiece.model'))
        prefix=[]
        folder=folder/'model'
    m=ct.Translator(str(folder),compute_type='int8',intra_threads=4)
    inputs=[bpe.process_line(tok.tokenize(x,return_str=True)).split() if bpe else prefix+src.encode(x,out_type=str) for x in keys]
    results=m.translate_batch(inputs,max_batch_size=24,beam_size=1,max_decoding_length=74,repetition_penalty=1.1)
    translations=[detok.detokenize(" ".join(r.hypotheses[0]).replace("@@ ","").split()) if bpe else "".join(r.hypotheses[0]).replace("▁"," ").strip() for r in results]
    if lang in indic:
        sys.path.insert(0,str(extra/'lib'))
        from indicnlp.transliterate.unicode_transliterate import UnicodeIndicTransliterator
        translations=[UnicodeIndicTransliterator.transliterate(x,'hi',lang) for x in translations]
    save(lang,dict(zip(keys,translations)))
    print(lang,ascii(translations[:2]),flush=True)
    del m
