/* Non-real-time RFsim launcher for a single-core FPGA CPU.
 * Drop CAP_SYS_NICE only for this process tree; leave the kernel and other jobs alone.
 * OAI's threadCreate() then selects its supported default-priority path.
 */
#define _GNU_SOURCE
#include <linux/capability.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <stdio.h>
int main(int argc,char **argv) {
 if(argc<2) {fputs("usage: rfsim-exec PROGRAM [ARGS]\n",stderr);return 2;}
 struct __user_cap_header_struct h={.version=_LINUX_CAPABILITY_VERSION_3,.pid=0};
 struct __user_cap_data_struct d[2]={0};
 if(prctl(PR_CAPBSET_DROP,CAP_SYS_NICE,0,0,0)||syscall(SYS_capget,&h,d)){perror("capabilities");return 1;}
 unsigned mask=~(1U<<CAP_SYS_NICE);
 d[0].effective&=mask;d[0].permitted&=mask;d[0].inheritable&=mask;
 if(syscall(SYS_capset,&h,d)){perror("capset");return 1;}
 execvp(argv[1],argv+1);perror("execvp");return 127;
}
