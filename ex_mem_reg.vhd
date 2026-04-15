library ieee;
use ieee.std_logic_1164.all;

-- this is the EX/MEM pipeline register
-- it stores values from execute stage and passes them to memory stage
-- basically holds everything for one clock cycle between stages
entity ex_mem_reg is
    port(
        clk, rst, clr : in  std_logic;

        -- inputs coming from EX stage
        alu_i, rs2_i  : in  std_logic_vector(31 downto 0);  -- ALU result + second register value (used for stores)
        ins_i         : in  std_logic_vector(31 downto 0);  -- instruction
        rd_i          : in  std_logic_vector(4 downto 0);   -- destination register
		  
		  -- branch-related signals
		  npc_i : in std_logic_vector(31 downto 0);  -- next PC (branch target)
		  cond_i : in std_logic;                     -- branch condition result
		  
		  -- outputs going to MEM stage
        alu_o, rs2_o  : out std_logic_vector(31 downto 0);
        ins_o         : out std_logic_vector(31 downto 0);
        rd_o          : out std_logic_vector(4 downto 0);
		  npc_o : out std_logic_vector(31 downto 0);
		  cond_o : out std_logic
    );
end ex_mem_reg;

architecture structure of ex_mem_reg is
begin
    
    -- this process acts like a register (updates on clock edge)
    process(clk, rst)
    begin
        if rst = '1' then
            -- reset everything to 0
            alu_o <= (others => '0');
            rs2_o <= (others => '0');
            ins_o <= (others => '0');
            rd_o  <= (others => '0');
				npc_o <= (others => '0'); 
				cond_o <= '0';

        elsif rising_edge(clk) then
            -- clr is used to insert a bubble (like for hazards or branches)
            if clr = '1' then
					alu_o <= (others => '0');
					rs2_o <= (others => '0');
					ins_o <= (others => '0');
					rd_o  <= (others => '0');
					npc_o <= (others => '0'); 
					cond_o <= '0';
            else
                -- normal case: just pass values forward to next stage
                alu_o <= alu_i;
                rs2_o <= rs2_i;
                ins_o <= ins_i;
                rd_o  <= rd_i;
					 npc_o <= npc_i; 
					 cond_o <= cond_i;
            end if;
        end if;
    end process;

end structure;