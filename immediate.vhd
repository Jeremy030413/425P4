library ieee;
use ieee.std_logic_1164.all;

-- this block generates the immediate value from the instruction
-- different instruction types use different formats (I, S, B, U, J)
entity immediate is
    port(
        instr : in  std_logic_vector(31 downto 0);  -- full instruction
        imm   : out std_logic_vector(31 downto 0)   -- extracted immediate
    );
end immediate;

architecture structure of immediate is
    signal op   : std_logic_vector(6 downto 0);  -- opcode

    -- different immediate formats based on instruction type
    signal immI, immS, immB, immU, immJ : std_logic_vector(31 downto 0);
begin
    -- get opcode
    op <= instr(6 downto 0);

    -- I-type (loads, immediate ops, jalr)
    -- sign extend from bit 31
    immI <= (31 downto 12 => instr(31)) & instr(31 downto 20);
    
    -- S-type (stores)
    -- immediate split across two parts in instruction
    immS <= (31 downto 12 => instr(31)) & instr(31 downto 25) & instr(11 downto 7);
    
    -- B-type (branches)
    -- bits are scattered so we reorder them and add a 0 at the end (word aligned)
    immB <= (31 downto 13 => instr(31)) & instr(31) & instr(7) & instr(30 downto 25) & instr(11 downto 8) & '0';
            
    -- U-type (lui, auipc)
    -- upper 20 bits, lower 12 bits are zeros
    immU <= instr(31 downto 12) & x"000";
    
    -- J-type (jal)
    -- also scattered bits + 0 at the end
    immJ <= (31 downto 21 => instr(31)) & instr(31) & instr(19 downto 12) & instr(20) & instr(30 downto 21) & '0';

    -- choose which immediate to output based on opcode
    with op select
        imm <= immI   when "0010011" | "0000011" | "1100111",  -- I-type
               immS   when "0100011",                          -- S-type
               immB   when "1100011",                          -- B-type
               immU   when "0110111" | "0010111",              -- U-type
               immJ   when "1101111",                          -- J-type
               (others => '0') when others;                   -- default
end structure;