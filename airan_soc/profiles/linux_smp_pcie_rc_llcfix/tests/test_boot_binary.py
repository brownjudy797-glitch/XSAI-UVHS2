"""Execute the real boot binary in a tiny RV64 interpreter with two scheduled harts.
Models custom PMA registers and shared memory, not the complete XiangShan RTL.
"""
import random,unittest
from pathlib import Path
MASK=(1<<64)-1
BASE=0x10000000
PASS=0x504d4131
FAIL=0x504d4146
def sext(x,n):return x-(1<<n) if x>>(n-1) else x
class System:
 def __init__(self,fault=None):
  self.code=(Path(__file__).resolve().parents[1]/'build/boot-smp.bin').read_bytes();self.mem={};self.writes=[];self.entries=[];self.fault=fault
  self.h=[{'pc':BASE,'r':[0]*32,'csr':{0x7c0:0x1f00000000000000,0x7c8:0},'done':False} for i in range(2)]
  if fault=='occupied':self.h[0]['csr'][0x7c0]|=0x1b
 def read(self,a,n):
  v=sum(self.mem.get(a+i,0)<<(8*i) for i in range(n))
  if a==0x38021400:
   cfg=self.read(0x38021000,8)&0x18
   return v|0x1ff if cfg==0x18 else v&~0x3ff
  return v
 def write(self,h,a,n,v):
  if a in (0x38021000,0x38021400):self.writes.append((h,a,v))
  if a==0x10007f00 and v==PASS:
   assert self.read(0x10007e00,8)==PASS and self.read(0x10007e40,8)==PASS,'release before both verified'
  for i in range(n):self.mem[a+i]=(v>>(8*i))&255
 def csr(self,h,c):
  if c==0xf14:return h
  v=self.h[h]['csr'].get(c,0)
  if c==0x7c8:
   enabled=(self.h[h]['csr'][0x7c0]&0x18)==0x18
   v=v|0x1ff if enabled else v&~0x3ff
   if self.fault=='hart1-readback' and h==1 and enabled:v^=0x400
  return v
 def step(self,h):
  c=self.h[h]
  if c['done']:return
  pc=c['pc'];r=c['r']
  if pc==0x80000000:
   assert r[10]==h and r[11]==0x88000000
   assert self.read(0x10007f00,8)==PASS
   self.entries.append(h);c['done']=True;return
  off=pc-BASE;assert 0<=off<=len(self.code)-4,hex(pc)
  w=int.from_bytes(self.code[off:off+4],'little');op=w&127;rd=(w>>7)&31;f3=(w>>12)&7;rs1=(w>>15)&31;rs2=(w>>20)&31;nextpc=pc+4;v=None;imm=sext(w>>20,12)
  if op==0x37:v=sext(w&0xfffff000,32)
  elif op==0x17:v=pc+sext(w&0xfffff000,32)
  elif op==0x13:
   if f3==0:v=r[rs1]+imm
   elif f3==1:v=r[rs1]<<((w>>20)&63)
   elif f3==6:v=r[rs1]|(imm&MASK)
   elif f3==7:v=r[rs1]&(imm&MASK)
   else:raise AssertionError(hex(w))
  elif op==0x1b:
   assert f3==0;v=sext((r[rs1]+imm)&0xffffffff,32)
  elif op==0x33:
   assert f3==0;v=r[rs1]+r[rs2]
  elif op==3:
   assert f3 in (2,3);n=1<<f3;v=self.read((r[rs1]+imm)&MASK,n)
   if n==4:v=sext(v,32)
  elif op==0x23:
   assert f3 in (2,3);imm=sext(((w>>25)<<5)|((w>>7)&31),12);self.write(h,(r[rs1]+imm)&MASK,1<<f3,r[rs2])
  elif op==0x63:
   imm=sext(((w>>31)<<12)|(((w>>7)&1)<<11)|(((w>>25)&63)<<5)|(((w>>8)&15)<<1),13)
   cond={0:r[rs1]==r[rs2],1:r[rs1]!=r[rs2],7:r[rs1]>=r[rs2]};assert f3 in cond
   if cond[f3]:nextpc=pc+imm
  elif op==0x6f:
   imm=sext(((w>>31)<<20)|(((w>>12)&255)<<12)|(((w>>20)&1)<<11)|(((w>>21)&1023)<<1),21);v=pc+4;nextpc=pc+imm
  elif op==0x67:v=pc+4;nextpc=(r[rs1]+imm)&~1
  elif op==0x0f:pass
  elif op==0x73:
   if f3 in (1,2):
    a=w>>20;v=self.csr(h,a)
    if f3==1:c['csr'][a]=r[rs1]
    elif rs1:c['csr'][a]=v|r[rs1]
   elif w==0x10500073:c['done']=True
   elif w==0x12000073:pass
   else:raise AssertionError(hex(w))
  else:raise AssertionError(hex(w))
  if v is not None and rd:r[rd]=v&MASK
  r[0]=0;c['pc']=nextpc&MASK
 def run(self,seed):
  rng=random.Random(seed)
  # Exercise one hart executing well before the other as well as interleaving.
  for _ in range(seed%100):self.step(seed&1)
  for _ in range(20000):
   if all(x['done'] for x in self.h):return
   self.step(rng.randrange(2))
  raise AssertionError('boot did not terminate')
class BootTests(unittest.TestCase):
 def test_interleavings(self):
  for seed in range(100):
   s=System();s.run(seed);self.assertEqual(sorted(s.entries),[0,1]);self.assertEqual(len(s.writes),2);self.assertTrue(all(h==0 for h,_,_ in s.writes))
   for h in s.h:self.assertEqual(h['csr'][0x7c0]&255,0x1b);self.assertEqual(h['csr'][0x7c8],0x287fffff)
 def test_secondary_failure_blocks_both(self):
  for seed in range(10):
   s=System('hart1-readback');s.run(seed);self.assertEqual(s.entries,[]);self.assertEqual(s.read(0x10007f00,8),FAIL)
 def test_changed_pma_entry_fails_closed(self):
  s=System('occupied');s.run(5);self.assertEqual(s.entries,[]);self.assertEqual(s.writes,[])
if __name__=='__main__':unittest.main()
