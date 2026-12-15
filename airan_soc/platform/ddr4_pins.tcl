# Official DDR daughter-card connector map, planned F0 APCP21..23.
# Actual physical RTL ports must be exported by the real controller wrapper.
if {![info exists ::airan_ddr_phy_ports]} {
    error "DDR physical wrapper is not bound: provide airan_ddr_phy_ports. Do not pin-assign AXI ports."
}
set airan_ddr_pin_map {
    {{DDR4_DIMM_ACT_N} b0.F0_APCP23 55}
    {{DDR4_DIMM_ALERT_N} b0.F0_APCP21 144}
    {{DDR4_DIMM_A[0]} b0.F0_APCP23 49}
    {{DDR4_DIMM_A[1]} b0.F0_APCP23 66}
    {{DDR4_DIMM_A[2]} b0.F0_APCP23 70}
    {{DDR4_DIMM_A[3]} b0.F0_APCP23 85}
    {{DDR4_DIMM_A[4]} b0.F0_APCP23 91}
    {{DDR4_DIMM_A[5]} b0.F0_APCP23 51}
    {{DDR4_DIMM_A[6]} b0.F0_APCP23 45}
    {{DDR4_DIMM_A[7]} b0.F0_APCP23 72}
    {{DDR4_DIMM_A[8]} b0.F0_APCP23 64}
    {{DDR4_DIMM_A[9]} b0.F0_APCP23 123}
    {{DDR4_DIMM_A[10]} b0.F0_APCP23 47}
    {{DDR4_DIMM_A[11]} b0.F0_APCP23 53}
    {{DDR4_DIMM_A[12]} b0.F0_APCP23 102}
    {{DDR4_DIMM_A[13]} b0.F0_APCP23 121}
    {{DDR4_DIMM_A[14]} b0.F0_APCP23 108}
    {{DDR4_DIMM_A[15]} b0.F0_APCP23 104}
    {{DDR4_DIMM_A[16]} b0.F0_APCP23 83}
    {{DDR4_DIMM_BA[0]} b0.F0_APCP23 93}
    {{DDR4_DIMM_BA[1]} b0.F0_APCP23 87}
    {{DDR4_DIMM_BG[0]} b0.F0_APCP23 81}
    {{DDR4_DIMM_BG[1]} b0.F0_APCP23 62}
    {{DDR4_DIMM_CKE[0]} b0.F0_APCP23 68}
    {{DDR4_DIMM_CKE[1]} b0.F0_APCP23 95}
    {{DDR4_DIMM_CK_N[0]} b0.F0_APCP23 32}
    {{DDR4_DIMM_CK_N[1]} b0.F0_APCP23 43}
    {{DDR4_DIMM_CK_P[0]} b0.F0_APCP23 30}
    {{DDR4_DIMM_CK_P[1]} b0.F0_APCP23 41}
    {{DDR4_DIMM_CS_N[0]} b0.F0_APCP23 127}
    {{DDR4_DIMM_CS_N[1]} b0.F0_APCP23 129}
    {{DDR4_DIMM_CS_N[2]} b0.F0_APCP23 106}
    {{DDR4_DIMM_CS_N[3]} b0.F0_APCP23 112}
    {{DDR4_DIMM_DM[0]} b0.F0_APCP21 13}
    {{DDR4_DIMM_DM[1]} b0.F0_APCP21 49}
    {{DDR4_DIMM_DM[2]} b0.F0_APCP21 85}
    {{DDR4_DIMM_DM[3]} b0.F0_APCP21 121}
    {{DDR4_DIMM_DM[4]} b0.F0_APCP22 13}
    {{DDR4_DIMM_DM[5]} b0.F0_APCP22 49}
    {{DDR4_DIMM_DM[6]} b0.F0_APCP22 85}
    {{DDR4_DIMM_DM[7]} b0.F0_APCP22 121}
    {{DDR4_DIMM_DM[8]} b0.F0_APCP23 13}
    {{DDR4_DIMM_DQS_N[0]} b0.F0_APCP21 3}
    {{DDR4_DIMM_DQS_N[1]} b0.F0_APCP21 32}
    {{DDR4_DIMM_DQS_N[2]} b0.F0_APCP21 68}
    {{DDR4_DIMM_DQS_N[3]} b0.F0_APCP21 104}
    {{DDR4_DIMM_DQS_N[4]} b0.F0_APCP22 3}
    {{DDR4_DIMM_DQS_N[5]} b0.F0_APCP22 32}
    {{DDR4_DIMM_DQS_N[6]} b0.F0_APCP22 68}
    {{DDR4_DIMM_DQS_N[7]} b0.F0_APCP22 104}
    {{DDR4_DIMM_DQS_N[8]} b0.F0_APCP23 3}
    {{DDR4_DIMM_DQS_P[0]} b0.F0_APCP21 1}
    {{DDR4_DIMM_DQS_P[1]} b0.F0_APCP21 30}
    {{DDR4_DIMM_DQS_P[2]} b0.F0_APCP21 66}
    {{DDR4_DIMM_DQS_P[3]} b0.F0_APCP21 102}
    {{DDR4_DIMM_DQS_P[4]} b0.F0_APCP22 1}
    {{DDR4_DIMM_DQS_P[5]} b0.F0_APCP22 30}
    {{DDR4_DIMM_DQS_P[6]} b0.F0_APCP22 66}
    {{DDR4_DIMM_DQS_P[7]} b0.F0_APCP22 102}
    {{DDR4_DIMM_DQS_P[8]} b0.F0_APCP23 1}
    {{DDR4_DIMM_DQ[0]} b0.F0_APCP21 28}
    {{DDR4_DIMM_DQ[1]} b0.F0_APCP21 24}
    {{DDR4_DIMM_DQ[2]} b0.F0_APCP21 11}
    {{DDR4_DIMM_DQ[3]} b0.F0_APCP21 5}
    {{DDR4_DIMM_DQ[4]} b0.F0_APCP21 7}
    {{DDR4_DIMM_DQ[5]} b0.F0_APCP21 22}
    {{DDR4_DIMM_DQ[6]} b0.F0_APCP21 9}
    {{DDR4_DIMM_DQ[7]} b0.F0_APCP21 26}
    {{DDR4_DIMM_DQ[8]} b0.F0_APCP21 64}
    {{DDR4_DIMM_DQ[9]} b0.F0_APCP21 43}
    {{DDR4_DIMM_DQ[10]} b0.F0_APCP21 45}
    {{DDR4_DIMM_DQ[11]} b0.F0_APCP21 55}
    {{DDR4_DIMM_DQ[12]} b0.F0_APCP21 41}
    {{DDR4_DIMM_DQ[13]} b0.F0_APCP21 62}
    {{DDR4_DIMM_DQ[14]} b0.F0_APCP21 53}
    {{DDR4_DIMM_DQ[15]} b0.F0_APCP21 47}
    {{DDR4_DIMM_DQ[16]} b0.F0_APCP21 89}
    {{DDR4_DIMM_DQ[17]} b0.F0_APCP21 93}
    {{DDR4_DIMM_DQ[18]} b0.F0_APCP21 72}
    {{DDR4_DIMM_DQ[19]} b0.F0_APCP21 81}
    {{DDR4_DIMM_DQ[20]} b0.F0_APCP21 95}
    {{DDR4_DIMM_DQ[21]} b0.F0_APCP21 91}
    {{DDR4_DIMM_DQ[22]} b0.F0_APCP21 70}
    {{DDR4_DIMM_DQ[23]} b0.F0_APCP21 83}
    {{DDR4_DIMM_DQ[24]} b0.F0_APCP21 131}
    {{DDR4_DIMM_DQ[25]} b0.F0_APCP21 129}
    {{DDR4_DIMM_DQ[26]} b0.F0_APCP21 108}
    {{DDR4_DIMM_DQ[27]} b0.F0_APCP21 112}
    {{DDR4_DIMM_DQ[28]} b0.F0_APCP21 125}
    {{DDR4_DIMM_DQ[29]} b0.F0_APCP21 127}
    {{DDR4_DIMM_DQ[30]} b0.F0_APCP21 106}
    {{DDR4_DIMM_DQ[31]} b0.F0_APCP21 110}
    {{DDR4_DIMM_DQ[32]} b0.F0_APCP22 9}
    {{DDR4_DIMM_DQ[33]} b0.F0_APCP22 24}
    {{DDR4_DIMM_DQ[34]} b0.F0_APCP22 22}
    {{DDR4_DIMM_DQ[35]} b0.F0_APCP22 7}
    {{DDR4_DIMM_DQ[36]} b0.F0_APCP22 11}
    {{DDR4_DIMM_DQ[37]} b0.F0_APCP22 26}
    {{DDR4_DIMM_DQ[38]} b0.F0_APCP22 5}
    {{DDR4_DIMM_DQ[39]} b0.F0_APCP22 28}
    {{DDR4_DIMM_DQ[40]} b0.F0_APCP22 41}
    {{DDR4_DIMM_DQ[41]} b0.F0_APCP22 53}
    {{DDR4_DIMM_DQ[42]} b0.F0_APCP22 64}
    {{DDR4_DIMM_DQ[43]} b0.F0_APCP22 45}
    {{DDR4_DIMM_DQ[44]} b0.F0_APCP22 43}
    {{DDR4_DIMM_DQ[45]} b0.F0_APCP22 55}
    {{DDR4_DIMM_DQ[46]} b0.F0_APCP22 62}
    {{DDR4_DIMM_DQ[47]} b0.F0_APCP22 47}
    {{DDR4_DIMM_DQ[48]} b0.F0_APCP22 70}
    {{DDR4_DIMM_DQ[49]} b0.F0_APCP22 93}
    {{DDR4_DIMM_DQ[50]} b0.F0_APCP22 83}
    {{DDR4_DIMM_DQ[51]} b0.F0_APCP22 72}
    {{DDR4_DIMM_DQ[52]} b0.F0_APCP22 95}
    {{DDR4_DIMM_DQ[53]} b0.F0_APCP22 89}
    {{DDR4_DIMM_DQ[54]} b0.F0_APCP22 81}
    {{DDR4_DIMM_DQ[55]} b0.F0_APCP22 91}
    {{DDR4_DIMM_DQ[56]} b0.F0_APCP22 112}
    {{DDR4_DIMM_DQ[57]} b0.F0_APCP22 108}
    {{DDR4_DIMM_DQ[58]} b0.F0_APCP22 131}
    {{DDR4_DIMM_DQ[59]} b0.F0_APCP22 127}
    {{DDR4_DIMM_DQ[60]} b0.F0_APCP22 106}
    {{DDR4_DIMM_DQ[61]} b0.F0_APCP22 125}
    {{DDR4_DIMM_DQ[62]} b0.F0_APCP22 129}
    {{DDR4_DIMM_DQ[63]} b0.F0_APCP22 110}
    {{DDR4_DIMM_DQ[64]} b0.F0_APCP23 7}
    {{DDR4_DIMM_DQ[65]} b0.F0_APCP23 9}
    {{DDR4_DIMM_DQ[66]} b0.F0_APCP23 22}
    {{DDR4_DIMM_DQ[67]} b0.F0_APCP23 24}
    {{DDR4_DIMM_DQ[68]} b0.F0_APCP23 11}
    {{DDR4_DIMM_DQ[69]} b0.F0_APCP23 28}
    {{DDR4_DIMM_DQ[70]} b0.F0_APCP23 26}
    {{DDR4_DIMM_DQ[71]} b0.F0_APCP23 5}
    {{DDR4_DIMM_EVENT_N} b0.F0_APCP21 146}
    {{DDR4_DIMM_ODT[0]} b0.F0_APCP23 89}
    {{DDR4_DIMM_ODT[1]} b0.F0_APCP23 110}
    {{DDR4_DIMM_PARITY} b0.F0_APCP23 131}
    {{DDR4_DIMM_RST_B} b0.F0_APCP21 142}
    {{DDR4_I2C_SCL} b0.F0_APCP23 148}
    {{DDR4_I2C_SDA} b0.F0_APCP23 146}
    {{LED[0]} b0.F0_APCP22 142}
    {{LED[1]} b0.F0_APCP22 144}
    {{LED[2]} b0.F0_APCP22 146}
    {{LED[3]} b0.F0_APCP22 148}
    {{OSC_I2C_SCL} b0.F0_APCP23 144}
    {{OSC_I2C_SDA} b0.F0_APCP23 142}
    {{PUSHSW[0]} b0.F0_APCP23 133}
    {{PUSHSW[1]} b0.F0_APCP23 135}
    {{FP_CLK_200M_N} b0.F0_APCP22 135}
    {{FP_CLK_200M_P} b0.F0_APCP22 133}
}
# Every controller memory/reference-clock signal is mandatory. Board utility
# signals (LED, oscillator I2C, SPD, buttons) can be bound explicitly when used.
set airan_ddr_required {
    {DDR4_DIMM_ACT_N}
    {DDR4_DIMM_ALERT_N}
    {DDR4_DIMM_A[0]}
    {DDR4_DIMM_A[1]}
    {DDR4_DIMM_A[2]}
    {DDR4_DIMM_A[3]}
    {DDR4_DIMM_A[4]}
    {DDR4_DIMM_A[5]}
    {DDR4_DIMM_A[6]}
    {DDR4_DIMM_A[7]}
    {DDR4_DIMM_A[8]}
    {DDR4_DIMM_A[9]}
    {DDR4_DIMM_A[10]}
    {DDR4_DIMM_A[11]}
    {DDR4_DIMM_A[12]}
    {DDR4_DIMM_A[13]}
    {DDR4_DIMM_A[14]}
    {DDR4_DIMM_A[15]}
    {DDR4_DIMM_A[16]}
    {DDR4_DIMM_BA[0]}
    {DDR4_DIMM_BA[1]}
    {DDR4_DIMM_BG[0]}
    {DDR4_DIMM_BG[1]}
    {DDR4_DIMM_CKE[0]}
    {DDR4_DIMM_CKE[1]}
    {DDR4_DIMM_CK_N[0]}
    {DDR4_DIMM_CK_N[1]}
    {DDR4_DIMM_CK_P[0]}
    {DDR4_DIMM_CK_P[1]}
    {DDR4_DIMM_CS_N[0]}
    {DDR4_DIMM_CS_N[1]}
    {DDR4_DIMM_CS_N[2]}
    {DDR4_DIMM_CS_N[3]}
    {DDR4_DIMM_DM[0]}
    {DDR4_DIMM_DM[1]}
    {DDR4_DIMM_DM[2]}
    {DDR4_DIMM_DM[3]}
    {DDR4_DIMM_DM[4]}
    {DDR4_DIMM_DM[5]}
    {DDR4_DIMM_DM[6]}
    {DDR4_DIMM_DM[7]}
    {DDR4_DIMM_DM[8]}
    {DDR4_DIMM_DQS_N[0]}
    {DDR4_DIMM_DQS_N[1]}
    {DDR4_DIMM_DQS_N[2]}
    {DDR4_DIMM_DQS_N[3]}
    {DDR4_DIMM_DQS_N[4]}
    {DDR4_DIMM_DQS_N[5]}
    {DDR4_DIMM_DQS_N[6]}
    {DDR4_DIMM_DQS_N[7]}
    {DDR4_DIMM_DQS_N[8]}
    {DDR4_DIMM_DQS_P[0]}
    {DDR4_DIMM_DQS_P[1]}
    {DDR4_DIMM_DQS_P[2]}
    {DDR4_DIMM_DQS_P[3]}
    {DDR4_DIMM_DQS_P[4]}
    {DDR4_DIMM_DQS_P[5]}
    {DDR4_DIMM_DQS_P[6]}
    {DDR4_DIMM_DQS_P[7]}
    {DDR4_DIMM_DQS_P[8]}
    {DDR4_DIMM_DQ[0]}
    {DDR4_DIMM_DQ[1]}
    {DDR4_DIMM_DQ[2]}
    {DDR4_DIMM_DQ[3]}
    {DDR4_DIMM_DQ[4]}
    {DDR4_DIMM_DQ[5]}
    {DDR4_DIMM_DQ[6]}
    {DDR4_DIMM_DQ[7]}
    {DDR4_DIMM_DQ[8]}
    {DDR4_DIMM_DQ[9]}
    {DDR4_DIMM_DQ[10]}
    {DDR4_DIMM_DQ[11]}
    {DDR4_DIMM_DQ[12]}
    {DDR4_DIMM_DQ[13]}
    {DDR4_DIMM_DQ[14]}
    {DDR4_DIMM_DQ[15]}
    {DDR4_DIMM_DQ[16]}
    {DDR4_DIMM_DQ[17]}
    {DDR4_DIMM_DQ[18]}
    {DDR4_DIMM_DQ[19]}
    {DDR4_DIMM_DQ[20]}
    {DDR4_DIMM_DQ[21]}
    {DDR4_DIMM_DQ[22]}
    {DDR4_DIMM_DQ[23]}
    {DDR4_DIMM_DQ[24]}
    {DDR4_DIMM_DQ[25]}
    {DDR4_DIMM_DQ[26]}
    {DDR4_DIMM_DQ[27]}
    {DDR4_DIMM_DQ[28]}
    {DDR4_DIMM_DQ[29]}
    {DDR4_DIMM_DQ[30]}
    {DDR4_DIMM_DQ[31]}
    {DDR4_DIMM_DQ[32]}
    {DDR4_DIMM_DQ[33]}
    {DDR4_DIMM_DQ[34]}
    {DDR4_DIMM_DQ[35]}
    {DDR4_DIMM_DQ[36]}
    {DDR4_DIMM_DQ[37]}
    {DDR4_DIMM_DQ[38]}
    {DDR4_DIMM_DQ[39]}
    {DDR4_DIMM_DQ[40]}
    {DDR4_DIMM_DQ[41]}
    {DDR4_DIMM_DQ[42]}
    {DDR4_DIMM_DQ[43]}
    {DDR4_DIMM_DQ[44]}
    {DDR4_DIMM_DQ[45]}
    {DDR4_DIMM_DQ[46]}
    {DDR4_DIMM_DQ[47]}
    {DDR4_DIMM_DQ[48]}
    {DDR4_DIMM_DQ[49]}
    {DDR4_DIMM_DQ[50]}
    {DDR4_DIMM_DQ[51]}
    {DDR4_DIMM_DQ[52]}
    {DDR4_DIMM_DQ[53]}
    {DDR4_DIMM_DQ[54]}
    {DDR4_DIMM_DQ[55]}
    {DDR4_DIMM_DQ[56]}
    {DDR4_DIMM_DQ[57]}
    {DDR4_DIMM_DQ[58]}
    {DDR4_DIMM_DQ[59]}
    {DDR4_DIMM_DQ[60]}
    {DDR4_DIMM_DQ[61]}
    {DDR4_DIMM_DQ[62]}
    {DDR4_DIMM_DQ[63]}
    {DDR4_DIMM_DQ[64]}
    {DDR4_DIMM_DQ[65]}
    {DDR4_DIMM_DQ[66]}
    {DDR4_DIMM_DQ[67]}
    {DDR4_DIMM_DQ[68]}
    {DDR4_DIMM_DQ[69]}
    {DDR4_DIMM_DQ[70]}
    {DDR4_DIMM_DQ[71]}
    {DDR4_DIMM_EVENT_N}
    {DDR4_DIMM_ODT[0]}
    {DDR4_DIMM_ODT[1]}
    {DDR4_DIMM_PARITY}
    {DDR4_DIMM_RST_B}
    {FP_CLK_200M_N}
    {FP_CLK_200M_P}
}
foreach signal $airan_ddr_required {
    if {![dict exists $::airan_ddr_phy_ports $signal] || [dict get $::airan_ddr_phy_ports $signal] eq ""} {
        error "Missing real DDR physical port: $signal"
    }
}
foreach spec $airan_ddr_pin_map {
    lassign $spec signal connector index
    if {[dict exists $::airan_ddr_phy_ports $signal]} {
        assign_pin [dict get $::airan_ddr_phy_ports $signal] -connector $connector -index $index
    }
}
