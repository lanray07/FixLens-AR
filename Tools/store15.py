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
ik,vk='appInfoLocalizations','appStoreVersionLocalizations'
il,vl=locales(info,ik),locales(version,vk)
print('Existing',sorted(il),sorted(vl))
primary=vl['en-GB']['attributes']
def metadata(code):
    row=copy[code]
    a=dict(locale=code,name=row['name'],subtitle=row['subtitle'],privacyPolicyUrl='https://github.com/lanray07/FixLens-AR/blob/main/PRIVACY_POLICY.md')
    b=dict(locale=code,supportUrl=primary['supportUrl'],marketingUrl=primary['marketingUrl'],**{k:row[k] for k in ['description','keywords','promotionalText']})
    il[code]=sync(ik,{'appInfo':link('appInfos',info['id'])},il.get(code),a)
    vl[code]=sync(vk,{'appStoreVersion':link(version['type'],version['id'])},vl.get(code),b)
    for target,expected in [(il[code],a),(vl[code],b)]:
        assert all(target['attributes'].get(k)==v for k,v in expected.items()),code
def sets(code):
    return {r['attributes']['screenshotDisplayType']:r for r in api(vk+'/'+vl[code]['id']+'/appScreenshotSets')}
def shots(row):
    return api('appScreenshotSets/'+row['id']+'/appScreenshots')
for code in sorted(vl):
    for display,row in sets(code).items():
        images=shots(row)
        print(code,display,len(images),[x['attributes']['fileName'] for x in images][:2])
metadata('en-GB')
metadata('ar-SA')
print('Verified UK and Arabic drafts')
