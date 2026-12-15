import sys,time,struct,socket,json
from pathlib import Path
P=Path(__file__).resolve().parent;sys.path.insert(0,str(P.parent/'gbus_terminal'));from terminal import Bus
bus=Bus();pending=bytearray(b'exec sh /tmp/gbus-network/start.sh\n'.replace(b'\n',b'\n'));wire=bytearray();boot=bytearray();started=False;own_lcp=False;own_ip=False;peer_ip=False;ip_sent=False;sent={};passed={};closing=False;errors=0
MAGIC=0x12345678

def fcs(b):
 c=65535
 for x in b:
  c^=x
  for _ in range(8):c=(c>>1)^(0x8408 if c&1 else 0)
 return c

def send(proto,b):
 data=b'\xff\x03'+struct.pack('!H',proto)+b;data+=struct.pack('<H',fcs(data)^65535);out=bytearray(b'~')
 for x in data:
  if x<32 or x in (125,126):out.extend([125,x^32])
  else:out.append(x)
 out.append(126);pending.extend(out)

def checksum(b):
 if len(b)%2:b+=b'\0'
 s=sum(struct.unpack('!%dH'%(len(b)//2),b));s=(s&65535)+(s>>16);s=(s&65535)+(s>>16);return (~s)&65535

def echo(seq,n):
 payload=bytes((i*37+seq)%256 for i in range(n));icmp=struct.pack('!BBHHH',8,0,0,0x4742,seq)+payload;icmp=icmp[:2]+struct.pack('!H',checksum(icmp))+icmp[4:]
 ip=struct.pack('!BBHHHBBH4s4s',0x45,0,20+len(icmp),seq,0,64,1,0,socket.inet_aton('10.202.0.1'),socket.inet_aton('10.202.0.2'));ip=ip[:10]+struct.pack('!H',checksum(ip))+ip[12:];send(0x21,ip+icmp);sent[seq]=(payload,time.monotonic())

def receive(proto,b):
 global own_lcp,own_ip,peer_ip,ip_sent,closing
 if proto in (0xc021,0x8021):
  if len(b)<4:return
  code,ident,n=struct.unpack('!BBH',b[:4]);b=b[:n]
  if code==1:
   send(proto,bytes([2])+b[1:])
   if proto==0x8021:peer_ip=True
  elif code==2:
   if proto==0xc021 and ident==0x55:own_lcp=True
   if proto==0x8021 and ident==0x66:own_ip=True
  elif proto==0xc021 and code==9:send(proto,bytes([10,ident])+struct.pack('!H',len(b))+struct.pack('!I',MAGIC)+b[8:])
  elif proto==0xc021 and code==5:send(proto,bytes([6])+b[1:])
  if own_lcp and not ip_sent:send(0x8021,b'\x01\x66\x00\x0a\x03\x06'+socket.inet_aton('10.202.0.1'));ip_sent=True
 elif proto==0x21 and len(b)>=28:
  h=(b[0]&15)*4
  if b[9]==1 and b[h]==0:
   ident,seq=struct.unpack('!HH',b[h+4:h+8])
   if ident==0x4742 and seq in sent:
    assert b[h+8:]==sent[seq][0],'ICMP payload mismatch'
    passed[seq]={'payload_bytes':len(b[h+8:]),'rtt_seconds':round(time.monotonic()-sent[seq][1],4)};print('GENERAL_BUS_IP_ECHO_PASS',seq,passed[seq],flush=True)

end=time.monotonic()+100;startup_lcp=False;ending=bytearray()
while time.monotonic()<end:
 h=bus.read(0,256);oh,ot,ih,it=[struct.unpack_from('<I',h,i)[0] for i in [64,96,128,160]];available=(oh-ot)&0xffffffff;used=(ih-it)&0xffffffff
 assert available<=16384 and used<=4096
 if available:
  n=min(available,16384-(ot&16383),8192);data=bus.read(0x1400+(ot&16383),n);bus.counter(96,(ot+n)&0xffffffff)
  if closing:
   ending.extend(data)
   if b'General Bus PPP stopped' in ending:
    result={'passed':True,'echo_results':passed,'frame_errors':errors};(P/'logs/rootless-ip-probe.json').write_text(json.dumps(result,indent=2)+'\n');print('PPP_TERMINATED_SHELL_RESTORED',flush=True);break
  if not started:
   boot.extend(data);marker=b'GBUS_PPP_STARTING\n'.replace(b'\n',b'\n')
   if marker in boot:data=bytes(boot).split(marker,1)[1];started=True
   else:data=b''
  if started:
   wire.extend(data)
   while 126 in wire:
    idx=wire.index(126);part=wire[:idx];del wire[:idx+1];decoded=bytearray();esc=False
    for x in part:
     if esc:decoded.append(x^32);esc=False
     elif x==125:esc=True
     else:decoded.append(x)
    if not decoded:continue
    if fcs(decoded)!=0xf0b8:errors+=1;continue
    b=bytes(decoded[:-2]);b=b[2:] if b.startswith(b'\xff\x03') else b
    if b[0]&1:proto=b[0];b=b[1:]
    else:proto=struct.unpack('!H',b[:2])[0];b=b[2:]
    receive(proto,b)
 if started and not startup_lcp:
  opts=b'\x01\x04'+struct.pack('!H',1400)+b'\x02\x06'+struct.pack('!I',0)+b'\x05\x06'+struct.pack('!I',MAGIC);send(0xc021,b'\x01\x55'+struct.pack('!H',4+len(opts))+opts);startup_lcp=True
 if own_ip and peer_ip:
  for seq,n in enumerate([128,512,1024],1):
   if seq not in sent or (seq not in passed and time.monotonic()-sent[seq][1]>3):echo(seq,n)
 if len(passed)==3 and not closing:send(0xc021,b'\x05\x7f\x00\x04');closing=True
 if pending and used<4096:
  n=min(len(pending),4096-used,4096-(ih&4095),1024);bus.write(0x400+(ih&4095),pending[:n]);del pending[:n];bus.counter(128,(ih+n)&0xffffffff)
 if closing and b'General Bus PPP stopped' in wire:
  result={'passed':True,'echo_results':passed,'frame_errors':errors};(P/'logs/rootless-ip-probe.json').write_text(json.dumps(result,indent=2)+'\n');print('PPP_TERMINATED_SHELL_RESTORED',flush=True);break
 time.sleep(.005)
else:
 (P/'logs/rootless-ip-probe-debug.json').write_text(json.dumps({'started':started,'own_lcp':own_lcp,'own_ip':own_ip,'peer_ip':peer_ip,'sent':list(sent),'passed':passed,'frame_errors':errors,'tail':bytes(wire[-500:]).hex()},indent=2));raise TimeoutError('General Bus PPP IP probe timed out')
