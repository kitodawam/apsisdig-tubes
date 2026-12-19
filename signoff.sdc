create_clock -name clk -period 20 [get_ports clk]
set_clock_uncertainty 0.2 [get_clocks clk]
set_max_transition 1.5 [current_design]
set_max_fanout 16 [current_design]

# RX UART dan reset asynchronous terhadap clock sistem.
set_false_path -from [get_ports {uart_rx_pin rst}]

# Asumsi awal budget output eksternal 2 ns.
set_output_delay -max 2.0 -clock clk [get_ports {uart_tx_pin busy frame_done rx_error}]
set_output_delay -min 0.0 -clock clk [get_ports {uart_tx_pin busy frame_done rx_error}]
