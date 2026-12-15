"""Stage the existing PPP scripts only, never take over the General Bus PTY."""
import base64
import hashlib
from pathlib import Path
import subprocess
import sys

soc = Path(__file__).resolve().parents[3]
console = soc/'software/gbus_terminal/open_gbus_console.sh'
target = soc/'software/gbus_network/target'

def guest(cmd):
    reply = subprocess.run(['bash', str(console), '--timeout', '40', '--command', cmd],
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if reply.returncode:
        sys.exit(reply.stdout[-350:].decode('utf-8','replace'))

guest('test -x /opt/serial-ssh/bin/pppd && test -x /opt/serial-ssh/bin/dropbear && '
      'test -x /opt/oai/bin/ip && test ! -L /tmp/gbus-network && mkdir -p /tmp/gbus-network && chmod 700 /tmp/gbus-network')
for name in ('start.sh','ip-up','ip-down'):
    data = (target/name).read_bytes()
    sha = hashlib.sha256(data).hexdigest()
    encoded = base64.b64encode(data).decode()
    dest = '/tmp/gbus-network/'+name
    for offset in range(0,len(encoded),380):
        mode='>' if offset==0 else '>>'
        guest(f"(umask 077; echo {encoded[offset:offset+380]} {mode}{dest}.b64)")
    guest(f"(umask 077; if test ! -e {dest}; then base64 -d {dest}.b64 >{dest}.new && "
          f"echo '{sha}  {dest}.new' | sha256sum -c - && chmod 700 {dest}.new && mv {dest}.new {dest}; fi && "
          f"test -x {dest} && echo '{sha}  {dest}' | sha256sum -c - && sh -n {dest} && rm {dest}.b64)")
    print(name, 'SHA256 and syntax OK')
