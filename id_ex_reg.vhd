library ieee;
use ieee.std_logic_1164.all;

-- this is the ID/EX pipeline register
-- it stores values from decode stage and passes them to execute stage
-- basically everything the ALU will need next cycle
entity id_ex_reg is
    port(
        clk, rst, clr : in std_logic;

        -- inputs from ID stage
        pc_in, r1_in, r2_in, imm_in, inst_in : in std_logic_vector(31 downto 0);
        r1a_in, r2a_in, rda_in : in std_logic_vector(4 downto 0);

        -- outputs to EX stage
        pc_out, r1_out, r2_out, imm_out, inst_out : out std_logic_vector(31 downto 0);
        r1a_out, r2a_out, rda_out : out std_logic_vector(4 downto 0)
    );
end id_ex_reg;

architecture structure of id_ex_reg is
begin
    -- behaves like a register between ID and EX stages
    process(clk, rst)
    begin
        if rst = '1' then
            -- reset everything
            pc_out   <= (others => '0');
            r1_out   <= (others => '0');
            r2_out   <= (others => '0');
            imm_out  <= (others => '0');
            inst_out <= (others => '0');
            r1a_out  <= (others => '0');
            r2a_out  <= (others => '0');
            rda_out  <= (others => '0');

        elsif rising_edge(clk) then
            
            -- clr used to insert a bubble (stall)
            if clr = '1' then
                pc_out   <= (others => '0');
                r1_out   <= (others => '0');
                r2_out   <= (others => '0');
                imm_out  <= (others => '0');
                inst_out <= (others => '0');
                r1a_out  <= (others => '0');
                r2a_out  <= (others => '0');
                rda_out  <= (others => '0');

            else
                -- normal case: pass everything forward
                pc_out   <= pc_in;
                r1_out   <= r1_in;
                r2_out   <= r2_in;
                imm_out  <= imm_in;
                inst_out <= inst_in;
                r1a_out  <= r1a_in;
                r2a_out  <= r2a_in;
                rda_out  <= rda_in;
            end if;
            
        end if;
    end process;
end structure;