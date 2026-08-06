# =========================================================
# 100 MHz System Clock
# =========================================================
set_property PACKAGE_PIN F14 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

# =========================================================
# Input Switches (SW0 to SW3)
# =========================================================
set_property PACKAGE_PIN V2 [get_ports {sw[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[0]}]
set_property PACKAGE_PIN U2 [get_ports {sw[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[1]}]
set_property PACKAGE_PIN U1 [get_ports {sw[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[2]}]
set_property PACKAGE_PIN T2 [get_ports {sw[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[3]}]

# =========================================================
# Push Buttons (Next and Reset)
# =========================================================
# PB_SW0 = NEXT / SAVE
set_property PACKAGE_PIN J2 [get_ports next_btn]
set_property IOSTANDARD LVCMOS33 [get_ports next_btn]

# PB_SW1 = RESET
set_property PACKAGE_PIN J5 [get_ports rst_btn]
set_property IOSTANDARD LVCMOS33 [get_ports rst_btn]

# =========================================================
# LEFT DISPLAY (DISP1) - Shows "SEt", "A00", "CAL"
# Mapped to GPIO_7SEG_0 physical pins
# =========================================================
set_property PACKAGE_PIN A8 [get_ports {seg_left_an[3]}]
set_property PACKAGE_PIN C7 [get_ports {seg_left_an[2]}]
set_property PACKAGE_PIN C4 [get_ports {seg_left_an[1]}]
set_property PACKAGE_PIN D5 [get_ports {seg_left_an[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_nets seg_left_an*]]

set_property PACKAGE_PIN D7 [get_ports {seg_left_seg[0]}]
set_property PACKAGE_PIN C5 [get_ports {seg_left_seg[1]}]
set_property PACKAGE_PIN A5 [get_ports {seg_left_seg[2]}]
set_property PACKAGE_PIN B7 [get_ports {seg_left_seg[3]}]
set_property PACKAGE_PIN A7 [get_ports {seg_left_seg[4]}]
set_property PACKAGE_PIN D6 [get_ports {seg_left_seg[5]}]
set_property PACKAGE_PIN B5 [get_ports {seg_left_seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_nets seg_left_seg*]]

# =========================================================
# RIGHT DISPLAY (DISP2) - Shows Decimal Numbers
# Mapped to GPIO_7SEG_1 physical pins
# =========================================================
set_property PACKAGE_PIN E4 [get_ports {seg_right_an[3]}]
set_property PACKAGE_PIN F3 [get_ports {seg_right_an[2]}]
set_property PACKAGE_PIN J4 [get_ports {seg_right_an[1]}]
set_property PACKAGE_PIN H3 [get_ports {seg_right_an[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_nets seg_right_an*]]

set_property PACKAGE_PIN F4 [get_ports {seg_right_seg[0]}]
set_property PACKAGE_PIN J3 [get_ports {seg_right_seg[1]}]
set_property PACKAGE_PIN D2 [get_ports {seg_right_seg[2]}]
set_property PACKAGE_PIN C2 [get_ports {seg_right_seg[3]}]
set_property PACKAGE_PIN B1 [get_ports {seg_right_seg[4]}]
set_property PACKAGE_PIN H4 [get_ports {seg_right_seg[5]}]
set_property PACKAGE_PIN D1 [get_ports {seg_right_seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_nets seg_right_seg*]]

create_clock -period 10.000 -name clk -waveform {0.000 5.000}
create_clock -period 10.000 -name clk1 -waveform {0.000 5.000} -add [get_ports clk]
