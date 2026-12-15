"""Listen only on F0's GPIO UART, quit at the guest prompt or after five minutes."""
import fcntl, os, re, select, subprocess, sys, termios, time
from pathlib import Path
dev=Path("/dev/serial/by-id/usb-Silicon_Labs_CP2102N_USB_to_UART_Bridge_Controller_681fc4fc0787ef119d4e744b5fd1dfbf-if00-port0")
def capture():
    if subprocess.run(["fuser", str(dev)],capture_output=True).returncode != 1:
        raise SystemExit("UART is in use or cannot be queried")
    fd=os.open(dev, os.O_RDONLY|os.O_NOCTTY|os.O_NONBLOCK)
    old=termios.tcgetattr(fd)
    try:
        fcntl.flock(fd,fcntl.LOCK_EX|fcntl.LOCK_NB)
        attr=termios.tcgetattr(fd)
        attr[:6]=[0,0,termios.CS8|termios.CLOCAL|termios.CREAD,0,termios.B115200,termios.B115200]
        attr[6][termios.VMIN]=0
        attr[6][termios.VTIME]=0
        termios.tcsetattr(fd,termios.TCSANOW,attr)
        end=time.monotonic()+300
        buf=b""
        print("UART_LISTENING",flush=True)
        while time.monotonic()<end:
            if not select.select([fd],[],[],0.2)[0]:
                continue
            data=os.read(fd,65536)
            if not data:
                raise SystemExit("UART closed")
            sys.stdout.buffer.write(data)
            sys.stdout.flush()
            buf=(buf+data)[-2048:]
            if re.search(rb"(?m)^\s*~ # ?\r?$",buf):
                print("\nUART_PROMPT",flush=True)
                return
        raise SystemExit("UART listen window ended")
    finally:
        termios.tcsetattr(fd,termios.TCSANOW,old)
        os.close(fd)
if __name__=="__main__":
    capture()
