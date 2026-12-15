# Runtime transport, limited to unused upper 32KiB of existing Boot RAM.
proc airan_gbus_terminal_serve {{d /home/suat/nexst-uvhs2/airan_soc/software/gbus_terminal/ipc}} {
 airan_vendor_linux_guard
 file mkdir $d
 file attributes $d -permissions 0700
 file delete -force $d/request $d/response $d/stop
 puts GBUS_TERMINAL_SERVER_READY
 flush stdout
 while {![file exists $d/stop]} {
  if {![file exists $d/request]} {after 10;continue}
  set f [open $d/request r];set cmd [string trim [read $f]];close $f
  file delete $d/request
  set status OK
  if {[catch {
   if {![regexp {^([RW]) ([0-9]+) ([0-9]+)$} $cmd -> op off n]} {error {Bad request}}
   if {$off%32 || $n%32 || $n<32 || $n>32768 || $off<0 || $off+$n>32768} {error {Out of bounds}}
   set addr [expr {0x8000+$off}]
   if {$op eq "R"} {airan_dma_read_file 1 $addr $n $d/read.bin 5000} else {airan_dma_write_file 1 $addr $n $d/write.bin 5000}
  } err]} {set status "ERROR $err"}
  set f [open $d/response.tmp w];puts $f $status;close $f;file rename -force $d/response.tmp $d/response
 }
 puts GBUS_TERMINAL_SERVER_STOPPED
}
