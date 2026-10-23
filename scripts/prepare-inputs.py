#!/usr/bin/env python3
"""Create a private allowlisted context from verified external caches (no downloads)."""
import argparse, hashlib, json, os, pathlib, shutil
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--materials-root',type=pathlib.Path,required=True)
p.add_argument('--deb-cache',type=pathlib.Path,required=True)
p.add_argument('--output',type=pathlib.Path,required=True)
a=p.parse_args();os.umask(0o077)
repo=pathlib.Path(__file__).resolve().parent.parent
if a.output.exists():raise SystemExit('Output must not exist; create a fresh allowlisted directory.')
inputs=json.loads((repo/'installers.yaml').read_text())['vendor_installers']
debs=json.loads((repo/'locks/apt-packages.json').read_text())['packages']
for kind,rows in [('vendor',inputs),('debs',debs)]:
 for row in rows:
  src=(a.materials_root/row['sha256']/row['filename']) if kind=='vendor' else a.deb_cache/row['filename']
  h=hashlib.sha256()
  with src.open('rb') as f:
   for block in iter(lambda:f.read(1048576),b''):h.update(block)
  if h.hexdigest()!=row['sha256']:raise SystemExit('SHA256 mismatch: '+str(src))
  dest=a.output/kind/row['filename'];dest.parent.mkdir(parents=True,exist_ok=True)
  # Copy rather than hard-link: permissions must not modify the original cache.
  shutil.copyfile(src,dest);dest.chmod(0o600)
print(a.output)
