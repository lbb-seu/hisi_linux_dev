#!/usr/bin/env python3
"""Verify original packages, install only generic compiler and SDK materials."""
import hashlib, io, json, os, pathlib, shutil, tarfile
ROOT=pathlib.Path('/opt/hisi/sdk/1.0.2.1')
MATERIALS=pathlib.Path('/materials')
LOCK=json.loads(pathlib.Path('/opt/hisi/environment/installers.yaml').read_text())
for entry in LOCK['vendor_installers']:
 p=MATERIALS/entry['filename'];h=hashlib.sha256()
 with p.open('rb') as f:
  for block in iter(lambda:f.read(1048576),b''):h.update(block)
 assert h.hexdigest()==entry['sha256'], p

def safe_extract(t,dest):
 dest=pathlib.Path(dest);dest.mkdir(parents=True,exist_ok=True)
 for m in t.getmembers():
  assert not m.name.startswith('/') and '..' not in pathlib.PurePosixPath(m.name).parts,m.name
  if m.issym() or m.islnk():
   assert not m.linkname.startswith('/'), m.linkname
   target=(dest/m.name).parent/m.linkname if m.issym() else dest/m.linkname
   assert target.resolve().is_relative_to(dest.resolve()), m.linkname
  assert m.isfile() or m.isdir() or m.issym() or m.islnk(),m.name
 t.extractall(dest)

compiler=LOCK['vendor_installers'][0]['filename']
with tarfile.open(MATERIALS/compiler) as t:safe_extract(t,'/tmp/compiler')
p=pathlib.Path('/tmp/compiler')/compiler.removesuffix('.tgz')
dest=pathlib.Path('/opt/linux/x86-arm');dest.mkdir(parents=True)
shutil.move(str(p/'arm-v01c02-linux-musleabi-gcc'),str(dest))
tool=dest/'arm-v01c02-linux-musleabi-gcc'
with tarfile.open(p/'runtime_lib.tar.gz') as t:safe_extract(t,tool)
(tool/'tools').mkdir(exist_ok=True)
for name in ('readme.txt','release.txt'):shutil.copy2(p/name,tool/'tools'/name)
shutil.rmtree('/tmp/compiler')
ROOT.mkdir(parents=True)
records=[]
def install_sdk(t,source):
 for m in t:
  n=m.name.lstrip('./');rel=None
  prefix='smp/a7_linux/source/out/'
  if prefix in n:
   suffix=n.split(prefix,1)[1]
   if suffix.startswith(('include/','lib/')):rel=suffix
  elif n.endswith(('Makefile.param','Makefile.build.param','autoconf.h')):
   rel='metadata/'+source+'/'+n
  elif any(x in pathlib.Path(n).name.lower() for x in ('license','copying','copyright','notice')) and m.isfile() and m.size<1048576:
   rel='licenses/'+source+'/'+n
  if not rel or not m.isfile():continue
  dest=ROOT/rel;dest.parent.mkdir(parents=True,exist_ok=True);data=t.extractfile(m).read()
  if dest.exists():assert dest.read_bytes()==data, f'Conflicting vendor material: {rel}'
  dest.write_bytes(data);dest.chmod(0o644)
  records.append({'path':rel,'source':source,'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest()})
with tarfile.open(MATERIALS/LOCK['vendor_installers'][1]['filename'],mode='r|gz') as outer:
 for m in outer:
  if m.name.endswith(('/smp.tgz','/platform.tgz')):
   with tarfile.open(fileobj=outer.extractfile(m),mode='r|gz') as inner:install_sdk(inner,pathlib.Path(m.name).name)
with tarfile.open(MATERIALS/LOCK['vendor_installers'][2]['filename'],mode='r|gz') as t:install_sdk(t,'AIComponent')
(ROOT/'manifest.json').write_text(json.dumps(records,indent=2)+'\n')
assert len([r for r in records if r['path'].startswith('include/')])==172
assert len([r for r in records if r['path'].startswith('lib/')])==126
print('Installed complete compiler and',len(records),'SDK/AI files')
