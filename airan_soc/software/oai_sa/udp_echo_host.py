import socket
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
s.bind(("192.168.70.129",49001)); s.settimeout(900)
print("CORE_DN_UDP_ECHO_READY 192.168.70.129:49001",flush=True)
while True:
 try: data,peer=s.recvfrom(2048)
 except socket.timeout: break
 s.sendto(data,peer)
 print("ECHO",len(data),"peer",peer,flush=True)
