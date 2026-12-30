"""Stage only the editable FixLens 1.0 listing. No review submission."""
import json, os, time, jwt, requests
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

app='6779688348'
copy=json.loads(Path('StoreDraft/listings.json').read_text())
def api(route, method='GET', data=None):
    for attempt in range(5):
        now=int(time.time())
        token=jwt.encode(dict(iss=os.environ['ISSUER'],iat=now-10,exp=now+600,aud='appstoreconnect-v1'),os.environ['KEY'].replace('\\n','\n'),algorithm='ES256',headers={'kid':os.environ['KEY_ID']})
        res=requests.request(method,'https://api.appstoreconnect.apple.com/v1/'+route,headers={'Authorization':'Bearer '+token},json=None if data is None else {'data':data},timeout=60)
        if res.status_code==204: return
        if res.ok:
            body=res.json()
            assert not body.get('links',{}).get('next'),route
            return body['data']
        if res.status_code==429 or (res.status_code>=500 and method=='GET'):
            time.sleep(10*(attempt+1))
            continue
        if 'json' not in res.headers.get('content-type',''): raise ValueError(route,res.status_code)
        raise ValueError(route,res.status_code,[(e['code'],e.get('detail','')[:180]) for e in res.json()['errors']])
    raise RuntimeError(route)
def link(kind,id):
    return {'data':dict(type=kind,id=id)}
def sync(kind,parent,record,attrs):
    if record:
        diff={k:v for k,v in attrs.items() if record['attributes'].get(k)!=v}
        if not diff: return record
        return api(kind+'/'+record['id'],'PATCH',dict(type=kind,id=record['id'],attributes=diff))
    return api(kind,'POST',dict(type=kind,attributes=attrs,relationships=parent))
def locales(row,kind):
    return {r['attributes']['locale']:r for r in api(row['type']+'/'+row['id']+'/'+kind+'?limit=200')}
def state(row):
    return row['attributes'].get('appStoreState') or row['attributes'].get('state')
version,=[r for r in api(f'apps/{app}/appStoreVersions?filter[platform]=IOS&limit=50') if r['attributes']['versionString']=='1.0']
infos=api(f'apps/{app}/appInfos')
print('Version',state(version),'info states',list(map(state,infos)))
assert state(version) in ['REJECTED','METADATA_REJECTED','PREPARE_FOR_SUBMISSION','DEVELOPER_REJECTED','READY_FOR_REVIEW']
info,=infos
build,=api(f'builds?filter[app]={app}&filter[version]=15')
print('Build 15', {k:build['attributes'][k] for k in ['processingState','expired','usesNonExemptEncryption']})
assert build['id']=='132959fc-b02b-4068-b24e-3bd47a2b51e0'
assert build['attributes']['processingState']=='VALID' and not build['attributes']['expired']
assert build['attributes']['usesNonExemptEncryption'] in (None,False)
if build['attributes']['usesNonExemptEncryption'] is None:
    sync('builds',None,build,dict(usesNonExemptEncryption=False))
assert api('builds/'+build['id'])['attributes']['usesNonExemptEncryption'] is False
base='appStoreVersions/'+version['id']
current=api(base+'/build')
if current and current['id']!=build['id']:
    assert current['attributes']['version']=='14'
if not current or current['id']!=build['id']:
    api(base+'/relationships/build','PATCH',dict(type='builds',id=build['id']))
assert api(base+'/build')['id']==build['id']
print('Build 15 attached')
review=api(base+'/appStoreReviewDetail')
notes="""FixLens AR 1.0 (15) replaces the simulated scanner and sample inventory in build 14 with a household appliance inspection log. I own FixLens AR and publish other apps, but share no code or assets with them. No sign-in is required.

Create a home profile and add an appliance. On supported devices, read a printed model label or enter WM 4200 manually. Confirm Washing Machine, choose a date, save and open History. Record an observation, then check the calendar and mark the task complete. A second appliance has its own history. The AR view lets the user place a marker on a visible surface. It does not automatically detect parts or diagnose faults.

The app is for homeowners and people managing more than one property. It keeps model details, observations and next checks together instead of requiring separate calendar and inventory entries. Three records are free. FixLens Pro monthly or yearly adds unlimited records and PDF export. Property Pro monthly also groups records by location. Restore Purchases is available on the subscription screen. The inventory screenshots show Property Pro with example data."""
sync('appStoreReviewDetails',None,review,dict(notes=notes))
assert api(base+'/appStoreReviewDetail')['attributes']['notes']==notes
print('Notes verified')
ik,vk='appInfoLocalizations','appStoreVersionLocalizations'
il,vl=locales(info,ik),locales(version,vk)
print('Existing',sorted(il),sorted(vl))
primary=vl['en-GB']['attributes']
def store_code(code):
    return {'bn-IN':'bn-BD','nb':'no','sl':'sl-SI'}.get(code,code)
def metadata(code):
    row=copy[code]
    locale=store_code(code)
    a=dict(locale=locale,name=row['name'],subtitle=row['subtitle'],privacyPolicyUrl='https://github.com/lanray07/FixLens-AR/blob/main/PRIVACY_POLICY.md')
    b=dict(locale=locale,supportUrl=primary['supportUrl'],marketingUrl=primary['marketingUrl'],**{k:row[k] for k in ['description','keywords','promotionalText']})
    il[code]=sync(ik,{'appInfo':link('appInfos',info['id'])},il.get(locale),a)
    vl[code]=vl.get(locale) or locales(version,vk).get(locale)
    vl[code]=sync(vk,{'appStoreVersion':link(version['type'],version['id'])},vl.get(code),b)
    for target,expected in [(il[code],a),(vl[code],b)]:
        assert all(target['attributes'].get(k)==v for k,v in expected.items()),code
def sets(code):
    return {r['attributes']['screenshotDisplayType']:r for r in api(vk+'/'+vl[code]['id']+'/appScreenshotSets')}
def shots(row):
    return api('appScreenshotSets/'+row['id']+'/appScreenshots')

import hashlib
backed_up=set(["697772b5aeecb55b7a0caaf36bdb6122","8fc9411ddd83a70fa86e49986c0ab526","422f4633662e59ff5600c7112299eb25","5ea1ba87b0a35d7405eda9b9deb4eca3","40cd8bffd68b28922980ced2597fd3a2","4a1e07c8c9071f24eab4728e4a6739fe","22bd774ce3162eb1d6e6224e5ef0a1a6","6c4b09d7ecb8a7140da937e626351a8a","679c1ae47a3eac54cc49ed7a6f62d546","858131722a71cb8a7b812d8c5ba07098","231591e00691f6b685123a39b0ea5037","c383ead59a9c2f8452e530f35783adb3","ae55a6ade895b5361b3e542e71b9caf6","bb7af17f5522ae8b057accdf667b2019","07030273e598e132d1b14fb1150c9c07","07030273e598e132d1b14fb1150c9c07","e42351bd0db3fc8331f51f862caa90b7","74b3b95f5e43379b6e48a2f97c0c5788","fb00c413e2c780213652d1f55775bec8"])
def checksum(data):
    return hashlib.md5(data,usedforsecurity=False).hexdigest()
def upload(row,name,data):
    image=sync('appScreenshots',{'appScreenshotSet':link(row['type'],row['id'])},None,dict(fileName=name,fileSize=len(data)))
    for op in image['attributes']['uploadOperations']:
        start=op['offset']
        headers={h['name']:h['value'] for h in op['requestHeaders']}
        response=requests.put(op['url'],headers=headers,data=data[start:start+op['length']],timeout=90)
        assert response.ok,response.status_code
    sync('appScreenshots',None,image,dict(uploaded=True,sourceFileChecksum=checksum(data)))
def remove(image):
    api('appScreenshots/'+image['id'],'DELETE')
def stage(code):
    try:
        metadata(code)
        group=sets(code)
        for device,display in [('iPhone','APP_IPHONE_67'),('iPad','APP_IPAD_PRO_3GEN_129')]:
            row=group.get(display) or sync('appScreenshotSets',{'appStoreVersionLocalization':link(vk,vl[code]['id'])},None,dict(screenshotDisplayType=display))
            current=shots(row)
            files={f'{code}-{p}.png':Path(f'gallery/{device}/{code}-{p}.png').read_bytes() for p in ['calendar','label','inventory']}
            expected=[checksum(data) for data in files.values()]
            old=[i for i in current if i['attributes']['fileName'] not in files]
            for i in old:
                a=i['attributes']
                if (a['sourceFileChecksum'] or '').lower() not in backed_up:
                    raise ValueError('unmatched backup',a['fileName'],a['sourceFileChecksum'])
            present={}
            for i in current:
                if i in old: continue
                a=i['attributes']
                if a['assetDeliveryState']['state'] in ('FAILED','AWAITING_UPLOAD'):
                    remove(i)
                else:
                    present[a['fileName']]=i
            for name,data in files.items():
                if name not in present:
                    if len(old)+len(present)>=10: remove(old.pop())
                    upload(row,name,data)
                    present[name]=True
            for attempt in range(20):
                result=[i['attributes'] for i in shots(row) if i['attributes']['fileName'] in files]
                if len(result)==3 and all(a['assetDeliveryState']['state']=='COMPLETE' for a in result): break
                time.sleep(4)
            else: raise ValueError(display,[a['assetDeliveryState'] for a in result])
            assert [a['sourceFileChecksum'].lower() for a in result]==expected,display
            for i in old: remove(i)
        if 'APP_IPHONE_65' in group:
            for i in shots(group['APP_IPHONE_65']):
                assert i['attributes']['sourceFileChecksum'].lower() in backed_up
                remove(i)
        print('Verified',code)
        return True
    except Exception as e:
        import traceback
        print('line', traceback.extract_tb(e.__traceback__)[-1].lineno)
        print('Problem',code,str(e)[:350] if isinstance(e,(ValueError,AssertionError,KeyError,AttributeError)) else type(e).__name__)
        return False
with ThreadPoolExecutor(max_workers=6) as pool:
    results=list(pool.map(stage,copy))
print('Verified locales',sum(results))
assert all(results)
