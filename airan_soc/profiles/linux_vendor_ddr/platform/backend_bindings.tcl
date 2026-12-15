# Restore Tcl-side physical bindings; actual DCPs/netlists stay in the FE workspace.
set airan_soc_root /home/suat/nexst-uvhs2/airan_soc
source $airan_soc_root/platform/ddr_phy_port_bindings.tcl
set ::airan_ddr_ip_constraints_imported 1
