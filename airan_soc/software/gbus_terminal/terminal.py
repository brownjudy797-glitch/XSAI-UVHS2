#!/usr/bin/python3
import argparse,fcntl,os,select,struct,sys,termios,time,tty,uuid
from pathlib import Path
def runtime_ipc():
 base=Path(__file__).resolve().parent
 profile=base.parents[1]/'profiles/linux_smp_pcie_rc_llcfix'
 record=profile/'build/gbus-server.pid'
 if not record.exists(): return base/'ipc'
 pid=record.read_text().strip()
 if not pid.isdecimal(): raise RuntimeError('Invalid General Bus runtime PID')
 proc=Path('/proc')/pid
 directory=profile/'build'/('gbus-ipc-'+pid)
 try:
  active=(proc/'cwd').resolve()==profile and os.fsencode(profile/'uvhs/run_f0.tcl') in (proc/'cmdline').read_bytes().split(bytes(1))
 except OSError:
  active=False
 if active and directory.is_dir(): return directory
 raise RuntimeError('Dual RC General Bus runtime is offline. Check the F0 owner before connecting.')
class Bus:
 def __init__(self):
  self.directory=runtime_ipc()
  self.lock=open(self.directory/'client.lock','a')
  try:fcntl.flock(self.lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
  except BlockingIOError:raise RuntimeError('General Bus is in use by another console or PPP client')
 def transfer(self,op,off,n,data=None):
  D=self.directory
  try:(D/'response').unlink()
  except FileNotFoundError:pass
  if data is not None:(D/'write.bin').write_bytes(data)
  (D/'request.tmp').write_text('%s %d %d\n'%(op,off,n));os.replace(D/'request.tmp',D/'request')
  end=time.monotonic()+12
  while not (D/'response').exists():
   if time.monotonic()>end:raise TimeoutError('General Bus runtime server did not respond')
   time.sleep(.002)
  status=(D/'response').read_text().strip()
  if status!='OK':raise RuntimeError(status)
  return (D/'read.bin').read_bytes() if op=='R' else None
 def read(self,off,n):
  a=off&~31;size=((off+n+31)&~31)-a
  return self.transfer('R',a,size)[off-a:off-a+n]
 def write(self,off,data):
  a=off&~31;size=((off+len(data)+31)&~31)-a
  b=bytearray(self.transfer('R',a,size));b[off-a:off-a+len(data)]=data;self.transfer('W',a,size,b)
 def counter(self,off,value):self.transfer('W',off,32,struct.pack('<I',value)+bytes(28))
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--command');ap.add_argument('--timeout',type=int,default=60);args=ap.parse_args()
 bus=Bus();pending=bytearray();output=bytearray();deadline=time.monotonic()+args.timeout
 marker=('GBUS_DONE_'+uuid.uuid4().hex).encode()
 if args.command:pending.extend((args.command+"; printf '\\n"+marker.decode()+"_%d\\n' $?\n").encode())
 old=None
 try:
  if not args.command and sys.stdin.isatty():old=termios.tcgetattr(0);tty.setraw(0);os.write(1,b'General Bus shell. Press Enter for a prompt, Ctrl-] to disconnect.\r\n')
  while True:
   h=bus.read(0,256)
   if len(h)!=256 or struct.unpack_from('<I',h)[0]!=0x31544247:raise RuntimeError('Target shell agent is not ready')
   oh,ot,ih,it=[struct.unpack_from('<I',h,i)[0] for i in [64,96,128,160]]
   available=(oh-ot)&0xffffffff;used=(ih-it)&0xffffffff
   if available>16384 or used>4096:raise RuntimeError('Invalid ring counters')
   if available:
    n=min(available,16384-(ot&16383),8192);data=bus.read(0x1400+(ot&16383),n);os.write(1,data);bus.counter(96,(ot+n)&0xffffffff)
    if args.command:
     output.extend(data)
     import re
     match=re.search(rb'(?:\r?\n)'+marker+rb'_(\d+)\r?\n',output)
     if match:return int(match.group(1))
   if pending and used<4096:
    n=min(len(pending),4096-used,4096-(ih&4095),1024);bus.write(0x400+(ih&4095),pending[:n]);del pending[:n];bus.counter(128,(ih+n)&0xffffffff)
   if not args.command and select.select([0],[],[],0)[0]:
    data=os.read(0,4096)
    if not data or b'\x1d' in data:return 0
    pending.extend(data)
   if args.command and time.monotonic()>deadline:raise TimeoutError('Shell response timeout')
   time.sleep(.02)
 finally:
  if old is not None:termios.tcsetattr(0,termios.TCSADRAIN,old)
if __name__=='__main__':
 try:sys.exit(main())
 except (OSError,RuntimeError,TimeoutError) as e:print('\nGeneral Bus terminal:',e,file=sys.stderr);sys.exit(1)
