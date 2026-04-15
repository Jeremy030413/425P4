-- Instruction Memory: 
	-- Role: 
		-- 1. Load the program at simulation start
			-- Read program.txt line by line
			-- Each line is a 32-bit binary string
			-- Convert into bytes and store in the ram array in big-endian
		-- 2. Serve instructions to the IF stage
			-- Recieve PC address on the addr input
			-- Respond with the 32-bit instruction at that address

library ieee; 
use ieee.std_logic_1164.all; 
use ieee.numeric_std.all; 
use std.textio.all; 

entity inst_memory is 
	port (
		clk : in std_logic; 
		addr : in std_logic_vector(31 downto 0); 
		rd_en : in std_logic; 
		inst : out std_logic_vector(31 downto 0)
		);
end inst_memory; 

architecture rtl of inst_memory is
	constant RAM_SIZE : integer := 4096; -- Byte-addressable memory, 4096 bytes = 1024 instructions (of 4 bytes each)
	type mem_array is array (0 to RAM_SIZE - 1) of std_logic_vector(7 downto 0); 
	
	
-- 1. Load Program: Runs once at simulation start to populate ram from program.txt
	impure function load_program return mem_array is
		file prog_file : text; -- File handle
		variable fstatus : file_open_status; -- File opening success/failure
		variable mem : mem_array := (others => (others => '0')); -- Local memory initalized with 0s
		variable line_buf : line; -- Buffer w one line read from file
		variable word_slv : std_logic_vector(31 downto 0); -- Holds one 32-bit instruction being assembled
		variable c : character; -- Holdes one character from the line
		variable i : integer := 0; -- Instruction counter (0 to 1023)
	begin 
		file_open(fstatus, prog_file, "program.txt", read_mode); 
		if fstatus = open_ok then 
			-- Read lines until eof and store in memory in big-endian
			while not endfile(prog_file) and i < 1024 loop 
				readline(prog_file, line_buf); 
				if line_buf'length >- 32 then 
					for b in 31 downto 0 loop 
						read(line_buf, c); 
						if c = '1' then 
							word_slv(31 - (31 - b)) := '1'; 
						else 
							word_slv(31 - (31 - b)) := '0'; 
						end if; 
					end loop; 
					mem(i*4) := word_slv(31 downto 24); 
					mem(i*4 + 1) := word_slv(23 downto 16); 
					mem(i*4 + 2) := word_slv(15 downto 8); 
					mem(i*4 + 3) := word_slv(7 downto 0); 
					i := i + 1; 
				end if; 
			end loop; 
			file_close(prog_file); 
		end if; 
		return mem; 
	end function; 
	
-- 2. Serve instructions to the IF stage
	
	signal ram : mem_array := load_program; 
	
begin 
	-- Stitch together into one 32-bit word
	-- Only takes the lower 12 bits b/x all we need to index 4096 bytes–––
	inst <= ram(to_integer(unsigned(addr(11 downto 0)))) & ram(to_integer(unsigned(addr(11 downto 0))) + 1) & ram(to_integer(unsigned(addr(11 downto 0))) + 2) & ram(to_integer(unsigned(addr(11 downto 0))) + 3);
end rtl; 