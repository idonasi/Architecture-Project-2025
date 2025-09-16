---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
-- control module (implements MIPS control unit)
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_SIGNED.ALL;
USE work.const_package.all;


ENTITY control IS
   PORT( 	
		opcode_i 			: IN 	STD_LOGIC_VECTOR(5 DOWNTO 0);
		func_i              : IN    STD_LOGIC_VECTOR(5 DOWNTO 0);
		interrupt_ctrl_LW_i : IN 	STD_LOGIC; --LW Emulation to handle interrupt
		Interrupt_ctrl_JAL_i: IN	STD_LOGIC; --JAL Emulation to handle interrupt
		RegDst_ctrl_o 		: OUT 	STD_LOGIC;
		jump_ctrl_o         : OUT   STD_LOGIC_VECTOR(2 DOWNTO 0);
		ALUSrc_ctrl_o 		: OUT 	STD_LOGIC;
		MemtoReg_ctrl_o 	: OUT 	STD_LOGIC;
		RegWrite_ctrl_o 	: OUT 	STD_LOGIC;
		MemRead_ctrl_o 		: OUT 	STD_LOGIC;
		MemWrite_ctrl_o	 	: OUT 	STD_LOGIC;
		Branch_ctrl_o 		: OUT 	STD_LOGIC;
		ALUOp_ctrl_o	 	: OUT 	STD_LOGIC_VECTOR(1 DOWNTO 0)
	);
END control;

ARCHITECTURE behavior OF control IS

	SIGNAL  rtype_w, lw_w, sw_w, beq_w, itype_imm_w : STD_LOGIC;

BEGIN           
				-- Code to generate control signals using opcode bits
	rtype_w 			<=  '1'	WHEN	opcode_i = R_TYPE_OPC  		ELSE '0';
	lw_w          		<=  '1'	WHEN  	opcode_i = LW_OPC  			ELSE '0';
 	sw_w          		<=  '1'	WHEN  	opcode_i = SW_OPC  			ELSE '0';
   	beq_w         		<=  '1'	WHEN  	opcode_i = BEQ_OPC or 
										opcode_i = BNE_OPC or 
										opcode_i = BLEZ_OPC or 
										opcode_i = BGTZ_OPC ELSE '0';
	itype_imm_w			<=	'1'	WHEN	((opcode_i = ADDI_OPC) or 
										( opcode_i = ORI_OPC)  or 
										( opcode_i = ANDI_OPC) or
										  (opcode_i = XORI_OPC) or
										  (opcode_i = ADDIU_OPC or 
										   opcode_i = STLI_OPC  or
										   opcode_i = LUI_OPC  
										  ))		ELSE '0';  
										   
	jump_ctrl_o         <=  "000" when Interrupt_ctrl_JAL_i = '1' ELSE "100" WHEN (opcode_i = "000011") ELSE
							"110" WHEN (opcode_i = "000000" and func_i = "001000") ELSE "010" WHEN (opcode_i = "000010") else "111";	--To Jump to ISR PC after LW from MEM
  	RegDst_ctrl_o    	<=  rtype_w;
	
 	ALUSrc_ctrl_o  		<=  lw_w OR sw_w or itype_imm_w;
	MemtoReg_ctrl_o 	<=  lw_w;
  	RegWrite_ctrl_o 	<=  '1' when opcode_i = "000011" else (rtype_w OR lw_w or itype_imm_w);
  	MemRead_ctrl_o 		<=  lw_w or interrupt_ctrl_LW_i; -- To load the ISR PC
   	MemWrite_ctrl_o 	<=  sw_w and not(interrupt_ctrl_LW_i) and not(Interrupt_ctrl_JAL_i); 
 	Branch_ctrl_o      	<=  beq_w;
	ALUOp_ctrl_o(0) 	<=  beq_w;
	ALUOp_ctrl_o(1) 	<=  rtype_w;

   END behavior;


