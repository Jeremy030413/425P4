library ieee;
use ieee.std_logic_1164.all;

-- this is the MEM/WB pipeline register
-- it stores results from memory stage and passes them to write-back stage
-- final step before writing back to register file
entity mem_wb_reg is
    port(
        clk, rst, flush : in std_logic;

        -- inputs from MEM stage
        m_in, a_in, i_in : in std_logic_vector(31 downto 0);  -- memory data, ALU result, instruction
        r_in : in std_logic_vector(4 downto 0);               -- destination register

        -- outputs to WB stage
        m_out, a_out, i_out : out std_logic_vector(31 downto 0);
        r_out : out std_logic_vector(4 downto 0)
    );
end mem_wb_reg;

architecture structure of mem_wb_reg is
begin
    -- register between MEM and WB stages
    process(clk, rst)
    begin
        if rst = '1' then
            -- reset everything
            m_out <= (others => '0');
            a_out <= (others => '0');
            i_out <= (others => '0');
            r_out <= (others => '0');

        elsif rising_edge(clk) then
            -- flush used to clear pipeline (like after branch or control hazard)
            if flush = '1' then
                m_out <= (others => '0');
                a_out <= (others => '0');
                i_out <= (others => '0');
                r_out <= (others => '0');
            else
                -- normal case: pass values forward
                m_out <= m_in;
                a_out <= a_in;
                i_out <= i_in;
                r_out <= r_in;
            end if;
            
        end if;
    end process;
end structure;