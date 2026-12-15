# Definitions only: sourcing does not access hardware.
source [file join [file dirname [info script]] memory_bringup.tcl]
set ::airan_vendor_linux_root [file normalize [file join [file dirname [info script]] ..]]
proc airan_vendor_linux_guard {{need_memory 1}} {
 set flags {airan_vendor_linux_loaded airan_download_verified airan_f0_exclusive_verified}
 if {$need_memory} {lappend flags airan_ddr_rw_verified}
 foreach flag $flags {
  if {![info exists ::$flag] || ![set ::$flag]} {error "Missing verified gate: $flag"}
 }
}
proc airan_require_cpu_held {control timeout} {
 set f [file join $::airan_bringup_dir cpu_hold_check.bin]
 set data [airan_dma_read_file $control 0x11000 32 $f $timeout]
 if {([airan_u32le $data 0]&1)!=1 || [airan_u32le $data 8]!=0x10000000} {error "CPU must remain held at vector0x10000000"}
}
proc airan_set_cpu_hold {control value timeout} {
 airan_vendor_linux_guard [expr {$value==0}]
 if {$value ni {0 1}} {error "Bad CPU hold value"}
 if {$value==0 && (![info exists ::airan_cpu_image_verified] || !$::airan_cpu_image_verified)} {error "No verified CPU image; release refused"}
 set name [expr {$value ? "hold_cpu.bin" : "release_cpu.bin"}]
 airan_dma_write_file $control 0x11000 32 [file join $::airan_bringup_dir $name] $timeout
 set data [airan_dma_read_file $control 0x11000 32 [file join $::airan_bringup_dir cpu_control_readback.bin] $timeout]
 if {([airan_u32le $data 0]&1)!=$value || [airan_u32le $data 8]!=0x10000000} {error "CPU control readback mismatch"}
 puts "AIRAN_CPU_HOLD_$value"
}
proc airan_load_cpu_probe {control timeout} {
 airan_vendor_linux_guard
 airan_require_cpu_held $control $timeout
 set ::airan_cpu_image_verified 0
 set file [file join $::airan_vendor_linux_root software linux_boot out cpu_uart_probe_64k.bin]
 set expected [airan_bin_read $file 65536]
 airan_dma_write_file $control 0 65536 $file $timeout
 set got [airan_dma_read_file $control 0 65536 [file join $::airan_bringup_dir cpu_probe_readback.bin] $timeout]
 if {$got ne $expected} {error "CPU probe readback mismatch"}
 set ::airan_cpu_image_verified 1
 set ::airan_verified_cpu_image_kind probe
 puts AIRAN_CPU_PROBE_IMAGE_VERIFIED
}
proc airan_read_cpu_probe_mailbox {control timeout} {
 airan_vendor_linux_guard
 set data [airan_dma_read_file $control 0xf000 32 [file join $::airan_bringup_dir cpu_probe_mailbox.bin] $timeout]
 set values {}
 foreach offset {0 4 8} {lappend values [format %08x [airan_u32le $data $offset]]}
 puts "AIRAN_CPU_PROBE_MAILBOX $values"
 return $values
}
proc airan_scrub_linux_ram {control loader timeout} {
 airan_vendor_linux_guard
 airan_require_cpu_held $control $timeout
 set ::airan_ecc_scrub_verified 0
 set zero [file join $::airan_bringup_dir zero_1m.bin]
 for {set i 0} {$i<1024} {incr i} {
  airan_dma_write_file $loader [expr {0x80000000+$i*0x100000}] 1048576 $zero $timeout
  if {($i+1)%64==0} {
   airan_require_cpu_held $control $timeout
   puts "AIRAN_ECC_SCRUB_MIB [expr {$i+1}]/1024"
  }
 }
 set expected [string repeat [binary format c 0] 1024]
 foreach addr {0x80000000 0x8ffffc00 0x9ffffc00 0xaffffc00 0xbffffc00} {
  set got [airan_dma_read_file $loader $addr 1024 [file join $::airan_bringup_dir scrub_[format %08x $addr].bin] $timeout]
  if {$got ne $expected} {error "ECC initialization readback mismatch"}
 }
 airan_require_cpu_held $control $timeout
 set ::airan_ecc_scrub_verified 1
 puts AIRAN_ECC_1G_SCRUB_AND_SAMPLES_PASS
}
proc airan_write_verify_image_chunked {instance address file name timeout} {
 set size [file size $file]
 if {$size%32 || $address%32} {error "DMA image/address must be 32-byte aligned"}
 set expected [airan_bin_read $file $size]
 set readback [file join $::airan_bringup_dir ${name}.readback]
 airan_bin_write $readback ""
 set all_read ""
 for {set off 0} {$off<$size} {incr off 1048576} {
  set n [expr {min(1048576,$size-$off)}]
  set part [string range $expected $off [expr {$off+$n-1}]]
  set tag [format %08x $off]
  set source [file join $::airan_bringup_dir chunk_${name}_${tag}.bin]
  airan_bin_write $source $part
  airan_dma_write_file $instance [expr {$address+$off}] $n $source $timeout
  set got [airan_dma_read_file $instance [expr {$address+$off}] $n [file join $::airan_bringup_dir chunk_${name}_${tag}.readback] $timeout]
  if {$got ne $part} {error "Linux image chunk mismatch: $name offset $tag"}
  append all_read $got
  puts "AIRAN_IMAGE_CHUNK_VERIFIED $name [expr {$off+$n}]/$size"
 }
 if {$all_read ne $expected} {error "Linux image assembled readback mismatch: $name"}
 airan_bin_write $readback $all_read
}
proc airan_load_linux_bundle {control loader timeout} {
 airan_vendor_linux_guard
 airan_require_cpu_held $control $timeout
 if {![info exists ::airan_ecc_scrub_verified] || !$::airan_ecc_scrub_verified} {error "Initialize exposed1GiB ECC RAM before loading Linux"}
 set ::airan_cpu_image_verified 0
 puts [exec python3 [file join $::airan_vendor_linux_root tools verify_boot_bundle_readonly.py]]
 set out [file join $::airan_vendor_linux_root software linux_boot out]
 foreach {instance address name} [list $loader 0x80000000 fw_jump.bin.dma.bin $loader 0x80200000 Image.dma.bin $loader 0x88000000 airan.dtb.dma.bin $control 0 bootram_64k.bin.dma.bin] {
  set file [file join $out $name];set size [file size $file]
  airan_write_verify_image_chunked $instance $address $file $name $timeout
  puts "AIRAN_LINUX_IMAGE_VERIFIED $name $size"
 }
 airan_require_cpu_held $control $timeout
 set ::airan_cpu_image_verified 1
 set ::airan_verified_cpu_image_kind linux
 puts AIRAN_LINUX_ALL_IMAGES_VERIFIED_CPU_STILL_HELD
}
