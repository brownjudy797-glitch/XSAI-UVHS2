"""Minimal read-only FDT decoder used by the offline cross-layer checks."""
import struct
def read_dtb(path):
 b=path.read_bytes();magic,total,off,strings=struct.unpack_from('>4I',b)
 if magic!=0xd00dfeed or total>len(b):raise ValueError('Bad DTB')
 nodes={};stack=[]
 while off<len(b):
  tag=struct.unpack_from('>I',b,off)[0];off+=4
  if tag==1:
   end=b.index(0,off);name=b[off:end].decode();off=(end+4)&~3;stack.append(name);nodes['/'+('/'.join(stack[1:]))]={}
  elif tag==2:stack.pop()
  elif tag==3:
   n,i=struct.unpack_from('>2I',b,off);off+=8;end=b.index(0,strings+i);name=b[strings+i:end].decode();nodes['/'+('/'.join(stack[1:]))][name]=b[off:off+n];off=(off+n+3)&~3
  elif tag==4:pass
  elif tag==9:break
  else:raise ValueError('Bad FDT token')
 return nodes
def cells(b):
 if len(b)%4:raise ValueError('Bad cells')
 return list(struct.unpack('>'+str(len(b)//4)+'I',b))
def strings(b):return b.rstrip(b'\0').decode().split('\0')
