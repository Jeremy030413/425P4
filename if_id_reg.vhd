library ieee;
use ieee.std_logic_1164.all;

-- this is the IF/ID pipeline register
-- it stores the fetched instruction and PC
-- passes them from instruction fetch to decode stage
entity if_id_reg is
    port(
        clk, rst, en, clr : in  std_logic;

        -- inputs from IF stage
        pc_in, inst_in    : in  std_logic_vector(31 downto 0);

        -- outputs to ID stage
        pc_out, inst_out  : out std_logic_vector(31 downto 0)
    );
end if_id_reg;

architecture structure of if_id_reg is
begin
    -- register between IF and ID stages
    process(clk, rst)
    begin
	 
        if rst = '1' then
            -- reset everything
            pc_out   <= (others => '0');
            inst_out <= (others => '0');
				
        elsif rising_edge(clk) then
		  
            -- clr used to flush pipeline (like after branch)
            if clr = '1' then
                pc_out   <= (others => '0');
                inst_out <= (others => '0');
					 
            elsif en = '1' then
                -- only update if enabled (used for stalling)
                pc_out   <= pc_in;
                inst_out <= inst_in;
					 
            end if;
            
        end if;
    end process;
end structure;