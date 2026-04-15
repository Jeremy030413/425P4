-- Hazard Unit
	-- 1. Data Hazards/Stalls
			-- When an instruction in ID needs a register value ahead of it in the pipeline
			-- Freeze the PC and IF/ID register so the same instruction stays in ID, insert a bubble into EX
	-- 2. Control Hazards/Flushes
			-- Flushes IF/ID, ID/EX and EX/MEM when branch_taken goes high

library ieee; 
use ieee.std_logic_1164.all; 

entity hazard is 
	port (
		-- Inputs from IF/ID register (instruction currently in ID)
		if_id_rs1 : in std_logic_vector(4 downto 0); -- Source register 1 of instruction in ID
		if_id_rs2 : in std_logic_vector(4 downto 0); -- Source register 2 of instruction in ID
		if_id_opcode : in std_logic_vector(6 downto 0);  -- Opdcode of instruction in ID (to determine register)
		
		-- Inputs from ID/EX register (instruction currently in EX)
		id_ex_rd : in std_logic_vector(4 downto 0); -- Destination register of instruction in EX
		id_ex_opcode : in std_logic_vector(6 downto 0);  -- Opcode of instruction in ex (check if it writes to a register)
		
		-- Input from EX/MEM register (instrucition currently in MEM)
		ex_mem_rd : in std_logic_vector(4 downto 0);  -- Destination register of instruction in MEM
		ex_mem_opcode : in std_logic_vector(6 downto 0);  --Opcode of instruction in MEM (check if it writes a register)
		
		-- Input from MEM/WB register (instruction currently in WB)
		mem_wb_rd : in std_logic_vector(4 downto 0); -- Destination register of instruction in WB
		mem_wb_opcode : in std_logic_vector(6 downto 0); -- Opcode of instruction in WB (check if it writes a register)
		
		-- Branch control
		branch_taken : in std_logic; -- High when branch/jump is taken from EX/MEM stage
		
		-- Stall outputs: freeze the PC and IF/ID so teh same instruction stays in ID
		pc_write : out std_logic;  -- Low to freeze the PC
		if_id_write : out std_logic; -- Low to freeze the IF/ID register
		
		-- Flush outputs: Clear pipeline registers to insert bubbles
		id_ex_flush : out std_logic; -- Clears ID/EX on stall or branch
		if_id_flush : out std_logic; -- Clears IF/ID on branch taken
		ex_mem_flush : out std_logic -- Clears EX/MEM on branch taken
	); 
end hazard; 

architecture structure of hazard is
	
	-- Opcodes for identifying instruction types (see ref card)
	constant OP_LOAD : std_logic_vector(6 downto 0) := "0000011";
	constant OP_STORE : std_logic_vector(6 downto 0) := "0100011";
	constant OP_BRANCH : std_logic_vector(6 downto 0) := "1100011";
	constant OP_JAL : std_logic_vector(6 downto 0) := "1101111"; 
	constant OP_JALR : std_logic_vector(6 downto 0) := "1100111"; 
	constant OP_LUI : std_logic_vector(6 downto 0) := "0110111"; 
	constant OP_AUIPC : std_logic_vector(6 downto 0) := "0010111"; 
	constant OP_RTYPE : std_logic_vector(6 downto 0) := "0110011"; 
	constant OP_ITYPE : std_logic_vector(6 downto 0) := "0010011"; 
	
	-- Intermediate signals used to build up the stall/flush logic
	signal ex_writes_reg : std_logic; -- High if instruction in EX writes to a register
	signal mem_writes_reg : std_logic; -- High if instruction in MEM writes to a register
	signal wb_writes_reg : std_logic; -- High if instruction in WB writes to a register
	signal ex_is_load : std_logic;  -- High if instruction in EX is a load
	signal id_uses_rs1 : std_logic; -- High if instruction in ID reads rs1
	signal id_uses_rs2 : std_logic; -- High if instruction in ID reads rs2
	signal stall_ex : std_logic;  -- High when EX-stage RAW hazard requires a stall
	signal stall_mem : std_logic; -- High when MEM-stage RAW hazard requires a stall
	signal stall_wb : std_logic; -- High when WB-stage RAW hazard requires a stall
	signal stall_any : std_logic; -- Combined stall signal
	
begin
	-- High if instruction in EX produces a register result that could cause a hazard. 
	-- Stores, branches and NOPs (opcode=0000000) don't write registers so no hazard possible.
	ex_writes_reg <= '0' when (id_ex_opcode = OP_STORE or id_ex_opcode = OP_BRANCH or id_ex_opcode = "0000000") else '1'; 
	
	-- High if instruction in MEM produces a register result that could still cause a hazard.
	-- With no forwarding, the value may still not be available to ID yet.
	mem_writes_reg <= '0' when (ex_mem_opcode = OP_STORE or ex_mem_opcode = OP_BRANCH or ex_mem_opcode = "0000000") else '1';
	
	-- High if instruction in WB produces a register result that could still cause a hazard.
	-- Since the register file is written in WB and read in ID, ID may still need to wait one more cycle.
	wb_writes_reg <= '0' when (mem_wb_opcode = OP_STORE or mem_wb_opcode = OP_BRANCH or mem_wb_opcode = "0000000") else '1';
	
	-- High if instruction currently in EX is a load
	ex_is_load <= '1' when id_ex_opcode = OP_LOAD else '0'; 
	
	
	--Determine which source registers the instruction in ID actually reads. 
	-- LUI, AUIPC, JAL don't read any registers so rs1 is irrelevant for them. 
	id_uses_rs1 <= '0' when (if_id_opcode = OP_LUI or if_id_opcode = OP_AUIPC or if_id_opcode = OP_JAL) else '1'; 
	
	-- Only R-type, stores, and branches read rs2. Everything else only uses rs1/neither. 
	id_uses_rs2 <= '1' when (if_id_opcode = OP_RTYPE or if_id_opcode = OP_STORE or if_id_opcode = OP_BRANCH) else '0'; 
	
	-- RAW hazard stall against instruction in EX. Instruction in EX writes a register that instruction in ID needs. 
	stall_ex <= '1' when (
		ex_writes_reg = '1' and
		id_ex_rd /= "00000" and
		(
			(id_uses_rs1 = '1' and id_ex_rd = if_id_rs1) or
			(id_uses_rs2 = '1' and id_ex_rd = if_id_rs2)
		)
	) else '0'; 
	
	-- RAW hazard stall against instruction in MEM. With no forwarding, the result may still not be visible to ID yet.
	stall_mem <= '1' when (
		mem_writes_reg = '1' and
		ex_mem_rd /= "00000" and
		(
			(id_uses_rs1 = '1' and ex_mem_rd = if_id_rs1) or
			(id_uses_rs2 = '1' and ex_mem_rd = if_id_rs2)
		)
	) else '0';

	-- RAW hazard stall against instruction in WB. This catches the last cycle before the register file value is safely usable in ID.
	stall_wb <= '1' when (
		wb_writes_reg = '1' and
		mem_wb_rd /= "00000" and
		(
			(id_uses_rs1 = '1' and mem_wb_rd = if_id_rs1) or
			(id_uses_rs2 = '1' and mem_wb_rd = if_id_rs2)
		)
	) else '0';

	-- Any data stall
	stall_any <= '1' when (stall_ex = '1' or stall_mem = '1' or stall_wb = '1') else '0';
	
	-- Freeze the PC if a stall is active 
	pc_write <= '0' when stall_any = '1' else '1'; 
	
	-- Freeze IF/ID for the same reason
	if_id_write <= '0' when stall_any = '1' else '1'; 
	
	-- Insert a NOP into EX on any stall or branch taken
	id_ex_flush <= '1' when (stall_any = '1' or branch_taken = '1') else '0'; 
	
	-- Flush IF/ID and EX/MEM on branch taken to discard the two wrongly-fetched instructions
	if_id_flush <= branch_taken; 
	ex_mem_flush <= branch_taken; 
	
end structure;