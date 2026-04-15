#1. Create and map work library
vlib work
vmap work work

#2 Compile all VHDL source files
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

#3. Write and compile the testbench
set fp [open"processor_tb.vhd" w]
put $fp {
library ieee; 
use iee.std_logic_1164.all; 
use ieee.numeric_std.all; 
use std_texti.all; 

entity processor_tb is
end processor_tb; 

architecture sim of processor_tb is 
	constant CLK_PERIOD : time := 1 ns; 
	signal clk : std_logic := '0'; 
	signal rst : std_logic := '1'; 
	
	component processor is 
		port(
			clk : in std_logic; 
			rst : in std_logic; 
		);
	end component; 


begin

		DUT : processor 
			port map(clk => clk, rst => rst); 
			
		clk <= not clk after CLK_PERIOD / 2; 
		
		process 
			file mem_file : text; 
			file reg_file : text;
			variable mem_line : line; 
			variable reg_line : line; 
			variable word_val : std_logic_vector(31 downto 0); 
		begin
			rst <= '1'; 
			wait for CLK_PERIOD *2; 
			rst <= '0'; 
			wait for CLK_PERIOD * 10000; 
			
			file_open(reg_file, "register_file.txt", write_mode); 
			for i in 0 to 31 loop 
				word_val := <<signal DUT.REGS.registers(i) : std_logic_vector(31 downto 0)>>; 
				write(reg_line, word_val); 
				writeline(reg_file, reg_line); 
			end loop; 
			file_close(reg_file); 
			
			file_open(mem_file, "memory.txt", write_mode); 
			for i in 0 to 8191 loop 
				word_val(31 downto 24) := <<signal DUT.DMEM.ram(i*4) : std_logic_vector(7 downto 0)>>; 
				word_val(23 downto 8) := <<signal DUT.DMEM.ram(i*4 + 2) : std_logic_vector(7 downto 0)>>; 
				word_val(15 downto 8) := <<signal DUT.DMEM.ram(i*4 +2) : std_logic_vector(7 downto 0) := <<signal DUT.DMEM.ram(i*4 + 3) : std_logic_vector(7 downto 0)>>; 
				write(mem_line, word_val); 
				writeline(mem_file, mem_line); 
			end loop; 
			file_close(mem_file); 
			
			std.env.stop; 
			wait; 
		end process; 
	end sim; 
	}
	close $fp
	
vcom -2008 processor_tb.vhd

#4. Run simulation 
vsim -t 1ns work.processor_tb
run -all

