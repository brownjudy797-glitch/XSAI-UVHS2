"""Read-only check for the expected XiangShan console, before/after F0 handoff."""
import argparse
from listen_boot import *
parser=argparse.ArgumentParser()
parser.add_argument('--sync',action='store_true')
args=parser.parse_args()
if subprocess.run(["fuser",str(dev)],capture_output=True).returncode != 1:
    sys.exit('UART unavailable')
fd=os.open(dev,os.O_RDWR|os.O_NOCTTY|os.O_NONBLOCK)
old=termios.tcgetattr(fd)
def wait(pattern,seconds):
    buf=b""
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        if select.select([fd],[],[],0.3)[0]:
            buf+=os.read(fd,65536)
            if re.search(pattern,buf,re.M):return buf
    print(buf[-768:].decode(errors="replace"))
    sys.exit("No expected response")
try:
    fcntl.flock(fd,fcntl.LOCK_EX|fcntl.LOCK_NB)
    attr=termios.tcgetattr(fd)
    attr[:6]=[0,0,termios.CS8|termios.CLOCAL|termios.CREAD,0,termios.B115200,termios.B115200]
    attr[6][termios.VMIN]=0
    attr[6][termios.VTIME]=0
    termios.tcsetattr(fd,termios.TCSANOW,attr)
    os.write(fd,b"\r")
    wait(rb"^\s*~ # ?\r?$",8)
    cmd=b"uname -a; cat /sys/devices/system/cpu/online; grep -E '^(processor|hart|uarch)' /proc/cpuinfo; "
    if args.sync:cmd+=b"ps; sync; "
    else:cmd+=b"grep -iE 'xhci|ipi|uart' /proc/interrupts; "
    for b in cmd+b"echo CPU_STATUS_DONE\r":
        os.write(fd,bytes([b]))
        time.sleep(0.076)
    print(wait(rb'^CPU_STATUS_DONE\r?$',25).decode(errors='replace'))
finally:
    termios.tcsetattr(fd,termios.TCSANOW,old)
    os.close(fd)
