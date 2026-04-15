#1. Create and map work library

vlib work
vmap work work

# 2. Compile all VHDL source files  

vcom -2008 debug_types.vhd
vcom -2008 registers.vhd
vcom -2008 immediate.vhd
vcom -2008 alu.vhd
vcom -2008 alu_control.vhd
vcom -2008 if_id_reg.vhd
vcom -2008 id_ex_reg.vhd
vcom -2008 ex_mem_reg.vhd
vcom -2008 mem_wb_reg.vhd
vcom -2008 hazard.vhd
vcom -2008 inst_memory.vhd
vcom -2008 data_memory.vhd
vcom -2008 processor.vhd

# 3. Write the VHDL testbench to a file and compile it

set fp [open "processor_tb.vhd" w]
puts $fp {
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.debug_types.all;
 
entity processor_tb is
end processor_tb;

architecture sim of processor_tb is
 
    -- Clock period: 1ns = 1GHz per spec
    constant CLK_PERIOD : time := 1 ns;
 
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal reg_dump : reg_array_t;
    signal mem_dump : mem_array_t;
 
    component processor is
        port(
            clk : in std_logic;
            rst : in std_logic;
            reg_dump : out reg_array_t;
            mem_dump : out mem_array_t
        );
    end component;
 
begin

    -- Instantiate the processor
    DUT : processor
        port map(
            clk => clk,
            rst => rst,
            reg_dump => reg_dump,
            mem_dump => mem_dump
        );
 
    -- Clock generation: toggle every half period
    clock_process : process
    begin
        loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
    end process;
 
    -- Main stimulus and output process
    process
        -- File handles for output
        file reg_file : text;
        file mem_file : text;
 
        -- Line buffers for writing
        variable reg_line : line;
        variable mem_line : line;
 
        -- Temporary word for reading internal signals
        variable word_val : std_logic_vector(31 downto 0);
        variable byte0, byte1, byte2, byte3 : std_logic_vector(7 downto 0);
 
    begin
        -- Assert reset for 10 cycles
        rst <= '1';
        wait for CLK_PERIOD * 10;
        rst <= '0';
 
        -- Run for 10000 clock cycles per spec
        wait for CLK_PERIOD * 10000;
		  
		  wait for CLK_PERIOD * 10;

        file_open(reg_file, "register_file.txt", write_mode);
        for i in 0 to 31 loop
            word_val := reg_dump(i);
            write(reg_line, word_val);
            writeline(reg_file, reg_line);
        end loop;
        file_close(reg_file);

        file_open(mem_file, "memory.txt", write_mode);
        for i in 0 to 8191 loop
            byte0 := mem_dump(i*4);
            byte1 := mem_dump(i*4 + 1);
            byte2 := mem_dump(i*4 + 2);
            byte3 := mem_dump(i*4 + 3);
            -- Assemble little-endian: byte3 is MSB, byte0 is LSB
            word_val := byte3 & byte2 & byte1 & byte0;
            write(mem_line, word_val);
            writeline(mem_file, mem_line);
        end loop;
        file_close(mem_file);

        -- Stop simulation
        std.env.stop;
        wait;
    end process;

end sim;
}
close $fp

# 4. Compile the testbench
vcom -2008 processor_tb.vhd

# 5. Run the simulation
vsim -t 1ps work.processor_tb
run -all