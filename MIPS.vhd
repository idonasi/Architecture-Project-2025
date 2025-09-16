---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
-- Top Level Structural Model for MIPS Processor Core
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
use ieee.std_logic_unsigned.all;
USE work.cond_comilation_package.all;
USE work.aux_package.all;


ENTITY MIPS IS
	generic( 
			WORD_GRANULARITY : boolean 	:= G_WORD_GRANULARITY;
	        MODELSIM : integer 			:= G_MODELSIM;
			DATA_BUS_WIDTH : integer 	:= 32;
			ITCM_ADDR_WIDTH : integer 	:= G_ADDRWIDTH;
			DTCM_ADDR_WIDTH : integer 	:= G_ADDRWIDTH;
			PC_WIDTH : integer 			:= 10;
			FUNCT_WIDTH : integer 		:= 6;
			DATA_WORDS_NUM : integer 	:= G_DATA_WORDS_NUM;
			CLK_CNT_WIDTH : integer 	:= 16;
			INST_CNT_WIDTH : integer 	:= 16
	);
	PORT(	rst_i		 		:IN	STD_LOGIC;
			clk_i				:IN	STD_LOGIC; 
			INTR_i				:IN STD_LOGIC;
			-- Output important signals to pins for easy display in SignalTap
			pc_o				:OUT	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
			alu_result_o 		:OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data1_o 		:OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data2_o 		:OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			write_data_o		:OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			instruction_top_o	:OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			Branch_ctrl_o		:OUT 	STD_LOGIC;
			Zero_o				:OUT 	STD_LOGIC; 
			MemWrite_ctrl_o		:OUT 	STD_LOGIC;
			RegWrite_ctrl_o		:OUT 	STD_LOGIC;
			mclk_cnt_o			:OUT	STD_LOGIC_VECTOR(CLK_CNT_WIDTH-1 DOWNTO 0);
			inst_cnt_o 			:OUT	STD_LOGIC_VECTOR(INST_CNT_WIDTH-1 DOWNTO 0);
			BUS_ADDR_o           : out std_logic_vector(11 downto 0);  -- כתובת IO (byte-addressed; נשתמש בביטים הגבוהים לדקוד)
			WRITE_DATA_2CPU         : out std_logic_vector(31 downto 0);  -- נתוני כתיבה מ-CPU
			READ_DATA_i          :  in std_logic_vector(31 downto 0);  -- נתוני קריאה מן ה-IO
			Write_EN_o           : out std_logic;                      -- כתיבה ל-IO
			Read_EN_o            : out std_logic;                      -- קריאה מ-IO
			peri                 : out STD_LOGIC;
			GIE_out				 : out STD_LOGIC;
			INTA_o				 :OUT STD_LOGIC
			);
END MIPS;
-------------------------------------------------------------------------------------
ARCHITECTURE structure OF MIPS IS
	-- declare signals used to connect VHDL components
	SIGNAL pc_plus4_w 		: STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
	SIGNAL read_data1_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL read_data2_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL sign_extend_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL addr_res_w 		: STD_LOGIC_VECTOR(7 DOWNTO 0 );
	SIGNAL alu_result_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL dtcm_data_rd_w 	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL alu_src_w 		: STD_LOGIC;
	SIGNAL branch_w 		: STD_LOGIC;
	SIGNAL reg_dst_w 		: STD_LOGIC;
	SIGNAL jump_ctrl_i      : STD_LOGIC_VECTOR(2 DOWNTO 0);
	SIGNAL reg_write_w 		: STD_LOGIC;
	SIGNAL zero_w 			: STD_LOGIC;
	SIGNAL mem_write_w 		: STD_LOGIC;
	SIGNAL MemtoReg_w 		: STD_LOGIC;
	SIGNAL mem_read_w 		: STD_LOGIC;
	SIGNAL alu_op_w 		: STD_LOGIC_VECTOR(1 DOWNTO 0);
	SIGNAL instruction_w	: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL MCLK_w 			: STD_LOGIC;
	SIGNAL mclk_cnt_q		: STD_LOGIC_VECTOR(CLK_CNT_WIDTH-1 DOWNTO 0);
	SIGNAL inst_cnt_w		: STD_LOGIC_VECTOR(INST_CNT_WIDTH-1 DOWNTO 0);
	SIGNAL peri_w           : STD_LOGIC;
	SIGNAL data_from_peri_w : STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL data_2_peri_w      :STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	signal Interrupt_ctrl_JAL_w :STD_LOGIC;
	SIGNAL Interrupt_ctrl_LW_w	:STD_LOGIC;
	signal GIE_w				:STD_LOGIC;
	SIGNAL Type_PCAddr_after_LW : std_logic_vector(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL inta             : STD_LOGIC := '1';
	SIGNAL intr             : STD_LOGIC := '0';
	SIGNAL PC_Savein_k1		: STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
BEGIN
					-- copy important signals to output pins for easy 
					-- display in Simulator
   instruction_top_o 	<= 	instruction_w;
   alu_result_o 		<= 	alu_result_w;
   read_data1_o 		<= 	read_data1_w;
   read_data2_o 		<= 	read_data2_w;
   write_data_o  		<= 	dtcm_data_rd_w WHEN MemtoReg_w = '1' ELSE 
							alu_result_w;
							
   Branch_ctrl_o 		<= 	branch_w;
   Zero_o 				<= 	zero_w;
   RegWrite_ctrl_o 		<= 	reg_write_w;
   MemWrite_ctrl_o 		<= 	mem_write_w;

	BUS_ADDR_o           <= alu_result_w(11 DOWNTO 0) when mem_write_w = '1' or mem_read_w = '1'else (others => 'Z');
	WRITE_DATA_2CPU      <= read_data2_w;
	Write_EN_o           <= mem_write_w;                     -- כתיבה ל-IO
	Read_EN_o            <= mem_read_w;
	peri                 <= peri_w;
	GIE_out              <= GIE_w;
	intr				 <= INTR_i;
	INTA_o				 <= inta;
	data_from_peri_w <= READ_DATA_i; 

	MCLK_w <=clk_i;

	-- connect the 5 MIPS components   
	IFE : Ifetch
	generic map(
		WORD_GRANULARITY	=> 	WORD_GRANULARITY,
		DATA_BUS_WIDTH		=> 	DATA_BUS_WIDTH, 
		PC_WIDTH			=>	PC_WIDTH,
		ITCM_ADDR_WIDTH		=>	ITCM_ADDR_WIDTH,
		WORDS_NUM			=>	DATA_WORDS_NUM,
		INST_CNT_WIDTH		=>	INST_CNT_WIDTH
	)
	PORT MAP (	
		clk_i 				=> MCLK_w,  
		rst_i 				=> rst_i, 
		add_result_i 		=> addr_res_w,
		Branch_ctrl_i 		=> branch_w,
		zero_i 				=> zero_w,
		jump_ctrl_in     	=> jump_ctrl_i,
		reg_data_i      	=> read_data1_w,
		Interrupt_ctrl_LW_o	=> Interrupt_ctrl_LW_w,
		Interrupt_ctrl_JAL_o=> Interrupt_ctrl_JAL_w,
		Interrupt_JAL_addr	=> Type_PCAddr_after_LW(9 DOWNTO 0),
		INTR_i				=> intr,
		INTA_o				=> inta,
		PC_return_after_INTR=> PC_Savein_k1,
		pc_o 				=> pc_o,
    	pc_plus4_o	 		=> pc_plus4_w,
		instruction_o 		=> instruction_w,
		inst_cnt_o			=> inst_cnt_w

		
	);

	ID : Idecode
   	generic map(
		DATA_BUS_WIDTH		=>  DATA_BUS_WIDTH
	)
	PORT MAP (	
			clk_i 				=> MCLK_w,  
			rst_i 				=> rst_i,
        	instruction_i 		=> instruction_w,
        	dtcm_data_rd_i 		=> dtcm_data_rd_w,
			alu_result_i 		=> alu_result_w,
			RegWrite_ctrl_i 	=> reg_write_w,
			MemtoReg_ctrl_i 	=> MemtoReg_w,
			RegDst_ctrl_i 		=> reg_dst_w,
			jumper_ctrl_i       => jump_ctrl_i,
			pc_4_jump_i         => X"00000" & B"00" & pc_plus4_w,
			Interrupt_ctrl_JAL_i=> Interrupt_ctrl_JAL_w,
			Interrupt_ctrl_LW_i => Interrupt_ctrl_LW_w,
			INTA_i			    => inta,
			PC_Savein_k1_i		=> PC_Savein_k1,
			GIE_o				=> GIE_w,
			read_data1_o 		=> read_data1_w,
        	read_data2_o 		=> read_data2_w,
			sign_extend_o 		=> sign_extend_w,
			Type_PCAddr_after_LW=> Type_PCAddr_after_LW
			
		);

	CTL:   control
	PORT MAP ( 	
			opcode_i 			=> instruction_w(DATA_BUS_WIDTH-1 DOWNTO 26),
			func_i              => instruction_w(5 DOWNTO 0),
			interrupt_ctrl_LW_i => Interrupt_ctrl_LW_w,
			Interrupt_ctrl_JAL_i=> Interrupt_ctrl_JAL_w,
			RegDst_ctrl_o 		=> reg_dst_w,
			jump_ctrl_o         => jump_ctrl_i,
			ALUSrc_ctrl_o 		=> alu_src_w,
			MemtoReg_ctrl_o 	=> MemtoReg_w,
			RegWrite_ctrl_o 	=> reg_write_w,
			MemRead_ctrl_o 		=> mem_read_w,
			MemWrite_ctrl_o 	=> mem_write_w,
			Branch_ctrl_o 		=> branch_w,
			ALUOp_ctrl_o 		=> alu_op_w
		);

	EXE:  Execute
   	generic map(
		DATA_BUS_WIDTH 		=> 	DATA_BUS_WIDTH,
		FUNCT_WIDTH 		=>	FUNCT_WIDTH,
		PC_WIDTH 			=>	PC_WIDTH
	)
	PORT MAP (	
		read_data1_i 		=> read_data1_w,
        read_data2_i 		=> read_data2_w,
		sign_extend_i 		=> sign_extend_w,
		funct_i				=> instruction_w(5 DOWNTO 0),
		OPCODE_i        	=> instruction_w(DATA_BUS_WIDTH-1 DOWNTO 26),
		ALUOp_ctrl_i 		=> alu_op_w,
		ALUSrc_ctrl_i 		=> alu_src_w,
		pc_plus4_i			=> pc_plus4_w,
		Type_name  			=>	READ_DATA_i(7 DOWNTO 0),
		Interrupt_ctrl_LW_i => Interrupt_ctrl_LW_w,
		zero_o 				=> zero_w,
        alu_res_o			=> alu_result_w,
		addr_res_o 			=> addr_res_w,
		peri            	=> peri_w
	);

	G1: 
	if (WORD_GRANULARITY = True) generate -- i.e. each WORD has a unike address
		MEM:  dmemory
			generic map(
				DATA_BUS_WIDTH		=> 	DATA_BUS_WIDTH, 
				DTCM_ADDR_WIDTH		=> 	DTCM_ADDR_WIDTH,
				WORDS_NUM			=>	DATA_WORDS_NUM
			)
			PORT MAP (	
				clk_i 				=> MCLK_w,  
				rst_i 				=> rst_i,
				dtcm_addr_i 		=> alu_result_w((DTCM_ADDR_WIDTH+2)-1 DOWNTO 2), -- increment memory address by 4
				dtcm_data_wr_i 		=> read_data2_w,
				MemRead_ctrl_i 		=> mem_read_w, 
				MemWrite_ctrl_i 	=> mem_write_w,
				peri                => peri_w,
				data_from_peri      => data_from_peri_w,
				data_2_peri         => data_2_peri_w,
				dtcm_data_rd_o 		=> dtcm_data_rd_w 
			);	
	elsif (WORD_GRANULARITY = False) generate -- i.e. each BYTE has a unike address	
		MEM:  dmemory
			generic map(
				DATA_BUS_WIDTH		=> 	DATA_BUS_WIDTH, 
				DTCM_ADDR_WIDTH		=> 	DTCM_ADDR_WIDTH,
				WORDS_NUM			=>	DATA_WORDS_NUM
			)
			PORT MAP (	
				clk_i 				=> MCLK_w,  
				rst_i 				=> rst_i,
				dtcm_addr_i 		=> alu_result_w(DTCM_ADDR_WIDTH-1 DOWNTO 2)&"00",
				dtcm_data_wr_i 		=> read_data2_w,
				MemRead_ctrl_i 		=> mem_read_w, 
				MemWrite_ctrl_i 	=> mem_write_w,
				peri                => peri_w,
				data_from_peri      => data_from_peri_w,
				data_2_peri         => data_2_peri_w,
				dtcm_data_rd_o 		=> dtcm_data_rd_w
			);
	end generate;
---------------------------------------------------------------------------------------
--									IPC - MCLK counter register
---------------------------------------------------------------------------------------
process (MCLK_w , rst_i)
begin
	if rst_i = '1' then
		mclk_cnt_q	<=	(others	=> '0');
	elsif rising_edge(MCLK_w) then
		mclk_cnt_q	<=	mclk_cnt_q + '1';
	end if;
end process;

mclk_cnt_o	<=	mclk_cnt_q;
inst_cnt_o	<=	inst_cnt_w;
---------------------------------------------------------------------------------------
END structure;

