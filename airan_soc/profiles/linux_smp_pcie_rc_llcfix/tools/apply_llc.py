"""Only give the five ZhuJiang delayed-read RAMs a continuous parent clock."""
from hashlib import sha256
from pathlib import Path
import re,json,sys
root=Path(__file__).resolve().parents[1]
manifest=json.loads((root/'tests/llc/sources.json').read_text())
base=root/'filelists/soc.original.f'
assert sha256(base.read_bytes()).hexdigest()=='4ea736b8cc10006b709569be198550a1732c5777eae59bfc5477d08540928e7f'
lines=base.read_text().splitlines()
assert lines[0]=='+define+SYNTHESIS' and len(manifest)==5
def emit(path,src):
    if '--write' in sys.argv:
        path.write_text(src)
    assert path.read_text()==src,path
for name,row in manifest.items():
    src=Path(row['source'])
    assert src.name==name and lines.count(str(src))==1
    assert sha256(src.read_bytes()).hexdigest()==row['source_sha256']
    fixed,n=re.subn(r'(\.RW0_clk\s+\()_rcg_out_clock\)',r'\1clock)',src.read_text())
    assert n==1 and sha256(fixed.encode()).hexdigest()==row['candidate_sha256']
    dest=root/'rtl/llc'/name
    emit(dest,fixed)
    lines[lines.index(str(src))]=str(dest)
emit(root/'filelists/soc.f','\n'.join(lines)+'\n')
assert all(Path(s).is_file() for s in lines[1:] if s)
print('LLC_SELECTIVE_CLOCK_PATCH_PASS templates=5')
