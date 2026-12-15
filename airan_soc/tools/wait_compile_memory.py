#!/usr/bin/env python3
import time,sys
required_gib=float(sys.argv[1]) if len(sys.argv)>1 else 100.0
while True:
    values={line.split(':',1)[0]:int(line.split()[1]) for line in open('/proc/meminfo') if ':' in line and len(line.split())>1 and line.split()[1].isdigit()}
    available=values['MemAvailable']/1024/1024
    if available>=required_gib:
        print(f'AIRAN_MEMORY_READY available={available:.1f}GiB required={required_gib:.1f}GiB',flush=True);break
    print(f'AIRAN_MEMORY_WAIT available={available:.1f}GiB required={required_gib:.1f}GiB; other jobs are not interrupted',flush=True)
    time.sleep(30)
