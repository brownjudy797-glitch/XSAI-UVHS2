#!/usr/bin/python3
import os,sys,time,select,struct
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent.parent/'gbus_terminal'))
from terminal import Bus
bus=Bus();pending=bytearray(b'exec sh /tmp/gbus-network/start.sh\n');starting=True;boot=bytearray();deadline=time.monotonic()+40
os.set_blocking(0,False)
try:
 while True:
  h=bus.read(0,256)
  if struct.unpack_from('<I',h)[0]!=0x31544247:raise RuntimeError('General Bus shell agent is not ready')
  oh,ot,ih,it=[struct.unpack_from('<I',h,i)[0] for i in [64,96,128,160]]
  available=(oh-ot)&0xffffffff;used=(ih-it)&0xffffffff
  if available>16384 or used>4096:raise RuntimeError('Invalid ring counters')
  if available:
   n=min(available,16384-(ot&16383),8192);data=bus.read(0x1400+(ot&16383),n);bus.counter(96,(ot+n)&0xffffffff)
   if starting:
    boot.extend(data);marker=b'GBUS_PPP_STARTING\n'
    if marker in boot:
     data=bytes(boot).split(marker,1)[1];starting=False;print('GENERAL_BUS_PPP_TRANSPORT_READY',file=sys.stderr,flush=True)
    else:data=b''
   if data:os.write(1,data)
  if not starting and select.select([0],[],[],0)[0]:
   data=os.read(0,8192)
   if not data:break
   pending.extend(data)
  if pending and used<4096:
   n=min(len(pending),4096-used,4096-(ih&4095),1024);bus.write(0x400+(ih&4095),pending[:n]);del pending[:n];bus.counter(128,(ih+n)&0xffffffff)
  if starting and time.monotonic()>deadline:raise TimeoutError('PPP startup acknowledgement timeout')
  time.sleep(.005)
except Exception as e:
 print('General Bus PPP transport failed: '+str(e),file=sys.stderr,flush=True);raise
