# Load SKY130 Liberty library
read_liberty $::env(HOME)/analog_projects/pdk/open_pdks/sky130/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# Load synthesized netlist
read_verilog synthesis/sky130/fifo_netlist.v

# Select top module
link_design fifo

# Load timing constraints
read_sdc constraints/fifo.sdc

# Check timing setup
check_setup -verbose

# Setup timing report
puts "\n========== SETUP TIMING =========="
report_checks -path_delay max -format full_clock_expanded

# Hold timing report
puts "\n========== HOLD TIMING =========="
report_checks -path_delay min -format full_clock_expanded

# Timing summary
puts "\n========== TIMING SUMMARY =========="
report_worst_slack
report_tns

exit