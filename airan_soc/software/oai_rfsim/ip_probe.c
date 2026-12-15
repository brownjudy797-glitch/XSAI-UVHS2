#define _GNU_SOURCE
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
static struct sockaddr_in addr(const char*s){struct sockaddr_in a={.sin_family=AF_INET,.sin_port=htons(49001)};if(inet_pton(AF_INET,s,&a.sin_addr)!=1)exit(2);return a;}
int main(int n,char**v){
 setvbuf(stdout,0,_IOLBF,0);if(n<3)return 2;
 int fd=socket(AF_INET,SOCK_DGRAM,0);if(fd<0){perror("socket");return 1;}
 struct sockaddr_in a=addr(v[2]);int server=!strcmp(v[1],"server");if(!server)a.sin_port=0;
 if(bind(fd,(void*)&a,sizeof(a))){perror("bind");return 1;}
 unsigned char data[2048],got[2048];
 if(server){printf("UDP_SERVER_READY %s:49001\n",v[2]);for(;;){struct sockaddr_in peer;socklen_t l=sizeof(peer);ssize_t k=recvfrom(fd,data,sizeof(data),0,(void*)&peer,&l);if(k<0){perror("recvfrom");return 1;}if(sendto(fd,data,k,0,(void*)&peer,l)!=k){perror("sendto");return 1;}printf("UDP_ECHO bytes=%ld peer=%s\n",(long)k,inet_ntoa(peer.sin_addr));}}
 if(n!=4) return 2;
 struct sockaddr_in dst=addr(v[3]);struct timeval t={.tv_sec=120};setsockopt(fd,SOL_SOCKET,SO_RCVTIMEO,&t,sizeof(t));
 int sizes[]={128,512,1024};for(int q=0;q<3;q++){int size=sizes[q];for(int j=0;j<size;j++)data[j]=(unsigned char)(j*37+q*19+3);data[0]=q;
 if(sendto(fd,data,size,0,(void*)&dst,sizeof(dst))!=size){perror("sendto");return 1;}
 struct sockaddr_in peer;socklen_t l=sizeof(peer);ssize_t k=recvfrom(fd,got,sizeof(got),0,(void*)&peer,&l);
 if(k!=size||peer.sin_addr.s_addr!=dst.sin_addr.s_addr||peer.sin_port!=dst.sin_port||memcmp(data,got,size)){fprintf(stderr,"UDP_VERIFY_FAIL seq=%d received=%ld errno=%d\n",q,(long)k,errno);return 1;}
 printf("UDP_PAYLOAD_PASS seq=%d bytes=%d source=%s destination=%s\n",q,size,v[2],v[3]);}
 puts("UDP_END_TO_END_PASS packets=3 payload_bytes=1664 exact_payload_match=YES");close(fd);return 0;}
