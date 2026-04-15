-- Data Memory: 
    -- Role: 
        -- 1. Store data (writes)
            -- Write wr_data into ram at the given address 
            -- Handle different widths via funct3 (byte, halfword and word)
        -- 2. Load data (reads)
            -- Load bytes out of ram and assemble them into a 32-bit value. 
            -- funct3 controls the width/sign-extended/zero-extended. 

library ieee; 
use ieee.std_logic_1164.all; 
use ieee.numeric_std.all; 
use work.debug_types.all;

entity data_memory is
    port(
        clk : in std_logic; 
        addr : in std_logic_vector(31 downto 0); -- Address from ALU result
        wr_en : in std_logic; -- write enable (high for store instructions ie. sb, sh, sw)
        rd_en : in std_logic; -- read enable (high for load instructions ie. lb, lh, lw, lbu, lhu)
        funct3 : in std_logic_vector(2 downto 0); -- Encodes access width and sign: 000=byte, 001=half, 010=word, 100=byte unsigned, 101=half unsiged (From page 1 of RISC-V Card)
            -- byte unsigned and half unsiged are only for load. Other three are the same convention for store
        wr_data : in std_logic_vector(31 downto 0); -- Data to write (from rs2)
        rd_data : out std_logic_vector(31 downto 0); -- Data to read out (to WB stage)
        dump_ram : out mem_array_t
    ); 
end data_memory; 

architecture rtl of data_memory is 
    constant RAM_SIZE : integer := 32768; -- 32768 bytes = 8192 words
    signal ram : mem_array_t := (others => (others => '0')); -- Initialzied to all zeros (in assignmnet description)
    signal addr_reg : integer range 0 to RAM_SIZE -1 := 0; --Registered address (1-cycle read latency)
    signal funct3_reg : std_logic_vector(2 downto 0) := "010"; -- Registered funct3. Default lw
    
begin 
    -- Address registrations and writes
    process(clk)
        variable base : integer; 
    begin
        if rising_edge(clk) then 
            if rd_en = '1' or wr_en = '1' then 
                base := to_integer(unsigned(addr(14 downto 0))); 
                addr_reg <= base; 
            end if; 
            
            -- Latch funct3 only on readsso the read process below knows the access width/extension to use next cycle
            if rd_en = '1' then
                funct3_reg <= funct3; 
            end if; 
            
            -- Handle writes in the same cycle as wr_en
            if wr_en = '1' then 
                base := to_integer(unsigned(addr(14 downto 0)));
                case funct3 is
                    when "000" => ram(base) <= wr_data(7 downto 0); -- sb: store lowest byte of rs2 at base
                    when "001" => ram(base) <= wr_data(7 downto 0); -- sh: store lowest 16 bits of rs2 as 2 bytes (little endian)
                                        ram(base + 1) <= wr_data(15 downto 8);
                    when "010" => ram(base) <= wr_data(7 downto 0); -- sw: store full 32-bit word as 4 bytes (little endian)
                                        ram(base + 1) <= wr_data(15 downto 8); 
                                        ram(base + 2) <= wr_data(23 downto 16); 
                                        ram(base + 3) <= wr_data(31 downto 24); 
                    when others => null; 
                end case; 
            end if; 
        end if; 
    end process; 
    
    -- Read process
    process(addr_reg, funct3_reg, ram)
        variable b0, b1, b2, b3 : std_logic_vector(7 downto 0); 
    begin 
        b0 := ram(addr_reg); -- base (least sig)
        b1 := ram(addr_reg + 1);  -- base + 1
        b2 := ram(addr_reg + 2);  -- base + 2
        b3 := ram(addr_reg + 3);  -- base + 3 (most sig)
        
        case funct3_reg is
            when "000" => rd_data <= (31 downto 8 => b0(7)) & b0; -- lb: sign-extend b- across upper 24 bits using the sign bit
            when "001" => rd_data <= (31 downto 16 => b1(7)) & b1 & b0; -- lh: sign_extend 16-bit halfward across upper 16 bits
            when "010" => rd_data <= b3 & b2 & b1 & b0; --lw: Assemble full 32-bit word from 4 bytes
            when "100" => rd_data <= (31 downto 8 => '0') & b0; -- lbu: zero-extend byte (unsigned)
            when "101" => rd_data <= (31 downto 16 => '0') & b1 & b0; -- lhu: zero-extend halfword (unsigned)
            when others => rd_data <= (others => '0'); 
        end case; 
    end process; 

    dump_ram <= ram;

end rtl;