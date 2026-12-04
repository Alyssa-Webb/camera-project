# Boolean Board XC7S50-CSGA324-1
# For hdmi_stripes_min.sv and hdmi_top.sv
# HDMI pin assignments from third-party Boolean Board HDMI project.
# Verify against official Boolean Board master XDC/schematic before programming.

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

# Onboard 100 MHz oscillator
set_property -dict { PACKAGE_PIN F14 IOSTANDARD LVCMOS33 } [get_ports {clk}]
create_clock -period 10.000 -name sys_clk [get_ports {clk}]

# Input clock jitter
set_input_jitter [get_clocks sys_clk] 0.100

# HDMI TMDS clock
set_property -dict { PACKAGE_PIN R14 IOSTANDARD TMDS_33 } [get_ports {hdmi_clk_p}]
set_property -dict { PACKAGE_PIN T14 IOSTANDARD TMDS_33 } [get_ports {hdmi_clk_n}]

# HDMI TMDS data channel 0
set_property -dict { PACKAGE_PIN R15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[0]}]
set_property -dict { PACKAGE_PIN T15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[0]}]

# HDMI TMDS data channel 1
set_property -dict { PACKAGE_PIN R16 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[1]}]
set_property -dict { PACKAGE_PIN R17 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[1]}]

# HDMI TMDS data channel 2
set_property -dict { PACKAGE_PIN N15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[2]}]
set_property -dict { PACKAGE_PIN P16 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[2]}]


#Camera input

# XADC auxiliary analog channel 0
set_property -dict {PACKAGE_PIN B13 IOSTANDARD LVCMOS33} [get_ports {vauxp0}]
set_property -dict {PACKAGE_PIN A13 IOSTANDARD LVCMOS33} [get_ports {vauxn0}]

# Camera synchronization signals
set_property -dict {PACKAGE_PIN B14 IOSTANDARD LVCMOS33} [get_ports {csync}]
set_property -dict {PACKAGE_PIN A14 IOSTANDARD LVCMOS33} [get_ports {vsync}]

# Reset button (BTN0)
set_property -dict {PACKAGE_PIN J2 IOSTANDARD LVCMOS33} [get_ports {reset}]



# Asynchronous Input Timing Exceptions


# Camera composite sync
set_false_path -from [get_ports {csync}] -to [get_pins {video_capture/csync_meta_reg/D}]

# Camera vertical sync
set_false_path -from [get_ports {vsync}] -to [get_pins {video_capture/vsync_meta_reg/D}]

# External reset button
set_false_path -from [get_ports {reset}] -to [get_pins {reset_meta_reg/D}]