#define _GNU_SOURCE
#include <sys/mman.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <unistd.h>
#include <stdlib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <signal.h>
#include <errno.h>
#define BASE 0x10008000UL
#define SIZE 32768
#define IN 0x400
#define OUT 0x1400
#define NI 4096U
#define NO 16384U
static volatile unsigned char *m;
static void barrier(void){__asm__ volatile("fence iorw,iorw":::"memory");}
static uint32_t get(unsigned o){uint32_t v=*(volatile uint32_t *)(m+o);barrier();return v;}
static void put(unsigned o,uint32_t v){barrier();*(volatile uint32_t *)(m+o)=v;barrier();}
static volatile sig_atomic_t stop;
static void quit(int s){(void)s;stop=1;}
int main(void){
 int fd=open("/dev/mem",O_RDWR|O_SYNC);if(fd<0){perror("devmem");return 1;}
 m=mmap(0,SIZE,PROT_READ|PROT_WRITE,MAP_SHARED,fd,BASE);if(m==MAP_FAILED){perror("mmap");return 1;}
 int master=posix_openpt(O_RDWR|O_NOCTTY|O_NONBLOCK);if(master<0||grantpt(master)||unlockpt(master)){perror("pty");return 1;}
 char *slave=ptsname(master);if(!slave)return 1;
 put(0,0);for(unsigned i=32;i<256;i+=32)put(i,0);
 pid_t child=fork();if(child<0)return 1;
 if(child==0){for(int sig=1;sig<NSIG;sig++)if(sig!=SIGKILL&&sig!=SIGSTOP)signal(sig,SIG_DFL);setsid();int s=open(slave,O_RDWR);if(s<0)_exit(2);ioctl(s,TIOCSCTTY,0);struct winsize w={24,100,0,0};ioctl(s,TIOCSWINSZ,&w);dup2(s,0);dup2(s,1);dup2(s,2);if(s>2)close(s);close(master);close(fd);setenv("TERM","xterm",1);setenv("PS1","xiangshan-gbus:~# ",1);execl("/bin/sh","sh","-i",(char*)0);_exit(3);}
 signal(SIGTERM,quit);signal(SIGINT,quit);put(32,(uint32_t)getpid());put(0,0x31544247);fprintf(stderr,"GBUS_SHELL_READY pid=%d base=0x%lx\n",getpid(),BASE);
 uint32_t it=0,oh=0;unsigned char buf[1024];
 while(!stop){
  uint32_t ih=get(128),ot=get(96);if(ih-it>NI||oh-ot>NO){fprintf(stderr,"Invalid ring counters\n");break;}
  unsigned n=ih-it;if(n>sizeof(buf))n=sizeof(buf);
  if(n){for(unsigned j=0;j<n;j++)buf[j]=m[IN+((it+j)&(NI-1))];ssize_t z=write(master,buf,n);if(z>0){it+=(uint32_t)z;put(160,it);}else if(errno!=EAGAIN&&errno!=EINTR)break;}
  unsigned room=NO-(oh-ot);if(room>sizeof(buf))room=sizeof(buf);
  if(room){ssize_t z=read(master,buf,room);if(z>0){for(ssize_t j=0;j<z;j++)m[OUT+((oh+j)&(NO-1))]=buf[j];oh+=(uint32_t)z;put(64,oh);}else if(z==0||(z<0&&errno!=EAGAIN&&errno!=EINTR)){break;}}
  if(waitpid(child,0,WNOHANG)==child)break;
  usleep(5000);
 }
 put(0,0);kill(-child,SIGHUP);kill(child,SIGTERM);waitpid(child,0,0);munmap((void*)m,SIZE);return 0;
}
