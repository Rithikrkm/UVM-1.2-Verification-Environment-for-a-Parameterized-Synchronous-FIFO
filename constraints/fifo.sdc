# Clock definition
create_clock -name fifo_clk -period 10.0 [get_ports clk]

# Input timing constraints
set_input_delay -clock fifo_clk -max 1.0 \
    [get_ports {wr_en rd_en din*}]

set_input_delay -clock fifo_clk -min 0.2 \
    [get_ports {wr_en rd_en din*}]

# Output timing constraints
set_output_delay -clock fifo_clk -max 1.0 \
    [get_ports {dout* full empty}]

set_output_delay -clock fifo_clk -min -0.2 \
    [get_ports {dout* full empty}]

# Clock uncertainty
set_clock_uncertainty -setup 0.2 [get_clocks fifo_clk]
set_clock_uncertainty -hold 0.1 [get_clocks fifo_clk]

# Electrical constraints
set_input_transition 0.1 [get_ports {wr_en rd_en din*}]
set_load 0.05 [get_ports {dout* full empty}]

# Normal operating mode: reset inactive
set_case_analysis 0 [get_ports rst]