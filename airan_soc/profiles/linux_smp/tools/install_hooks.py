import time,shutil,sys
from pathlib import Path
p=Path(__file__).resolve().parents[1];workspace=sys.argv[1] if len(sys.argv)>1 else 'hw_pcie.dat';assert workspace == 'hw_smp.dat';b=p/workspace/'Compile/PnR/B0/F0';started=time.time_ns();deadline=time.monotonic()+600
native=b/'vivado/Rundir/Strategy_uv_default_balance_med/compile.tcl'
while time.monotonic()<deadline:
 try:fresh=native.stat().st_ctime_ns>=started
 except FileNotFoundError:fresh=False
 if fresh:
  shutil.copyfile(p/'uvhs/native_post_route.tcl',b/'after_route.tcl')
  print('AIRAN_DIAG_NATIVE_HOOKS_INSTALLED',flush=True);break
 time.sleep(0.2)
else:raise RuntimeError('No freshly generated F0 PnR scripts; hooks not installed')
