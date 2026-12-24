#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <stdlib.h>
int main(void){
 alarm(6);
 struct stat st;
 FILE *f=fopen("gnb.log","r"),*p=fopen("ctx.state","r");
 long off=0;unsigned long ino=0;int state=0;
 if(!f || fstat(fileno(f),&st))return 2;
 if(p){
   if(fscanf(p,"%lu %ld %d",&ino,&off,&state)!=3||ino!=st.st_ino||off<0||off>st.st_size||state<0||state>3)return 3;
   fclose(p);
 }
 if(fseek(f,off,SEEK_SET))return 4;
 char buf[8192];long end=off+1048576;
 while(off<end && fgets(buf,sizeof buf,f)){
   size_t n=strlen(buf);
   if(!n||buf[n-1]!='\n'){if(n==sizeof buf-1)return 5;break;}
   off+=n;
   if(!strstr(buf,"[NR_RRC]")&&!strstr(buf,"[NGAP]"))continue;
   if(strstr(buf,"Received RRCSetupComplete"))state=1;
   if(strstr(buf,"Initial Context Setup UE "))state=(state==1&&strstr(buf,": 0 PDU session"))?2:0;
   if(strstr(buf,"PDU Session Setup: ID=")||strstr(buf,"PDUSESSIONSetup initiating"))state=0;
   if(strstr(buf,"Remove UE context"))state=state==2?3:0;
 }
 if(ferror(f)||fstat(fileno(f),&st)||off>st.st_size)return 6;
 p=fopen("ctx.tmp","w");if(!p)return 7;
 if(fprintf(p,"%lu %ld %d\n",(unsigned long)st.st_ino,off,state)<0||fclose(p)||rename("ctx.tmp","ctx.state"))return 8;
 printf("CTX_SCAN %ld/%ld state=%d\n",off,(long)st.st_size,state);
 puts(state==3&&off==st.st_size?"CTX_RELEASED":"CTX_WAIT");
}
