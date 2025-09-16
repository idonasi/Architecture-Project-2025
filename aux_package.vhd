---------------------------------------------------------------------------------------------
-- Copyright 2025 Hananya Ribo 
-- Advanced CPU architecture and Hardware Accelerators Lab 361-1-4693 BGU
---------------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
USE work.cond_comilation_package.all;


package aux_package is

	component MIPS is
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
	end component;
---------------------------------------------------------  
COMPONENT control IS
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
	end component;
---------------------------------------------------------	
	component dmemory is
		generic(
		DATA_BUS_WIDTH : integer := 32;
		DTCM_ADDR_WIDTH : integer := 8;
		WORDS_NUM : integer := 256
	);
	PORT(	clk_i,rst_i			: IN 	STD_LOGIC;
			dtcm_addr_i 		: IN 	STD_LOGIC_VECTOR(DTCM_ADDR_WIDTH-1 DOWNTO 0);
			dtcm_data_wr_i 		: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			MemRead_ctrl_i  	: IN 	STD_LOGIC;
			MemWrite_ctrl_i 	: IN 	STD_LOGIC;
			peri                : IN 	STD_LOGIC;
			data_from_peri      : IN    STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			data_2_peri         : OUT   STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			dtcm_data_rd_o 		: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0)
	);
	end component;
---------------------------------------------------------		
	component Execute is
		generic(
		DATA_BUS_WIDTH : integer := 32;
		FUNCT_WIDTH : integer := 6;
		PC_WIDTH : integer := 10
	);
	PORT(	read_data1_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data2_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			sign_extend_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			funct_i 				: IN 	STD_LOGIC_VECTOR(FUNCT_WIDTH-1 DOWNTO 0);
			OPCODE_i        		: IN    STD_LOGIC_VECTOR(FUNCT_WIDTH-1 DOWNTO 0);
			ALUOp_ctrl_i 			: IN 	STD_LOGIC_VECTOR(1 DOWNTO 0);
			ALUSrc_ctrl_i 			: IN 	STD_LOGIC;
			pc_plus4_i 				: IN 	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
			Type_name				: IN	STD_LOGIC_VECTOR(7 DOWNTO 0);
			Interrupt_ctrl_LW_i		: IN 	STD_LOGIC;
			zero_o 					: OUT	STD_LOGIC;
			alu_res_o 				: OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			addr_res_o 				: OUT	STD_LOGIC_VECTOR( 7 DOWNTO 0 );
			peri            		: OUT   STD_LOGIC
	);
	end component;
---------------------------------------------------------		
	component Idecode is
		generic(
		DATA_BUS_WIDTH : integer := 32
	);
	PORT(	clk_i,rst_i				: IN 	STD_LOGIC;
			instruction_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			dtcm_data_rd_i 			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			alu_result_i			: IN 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			RegWrite_ctrl_i 		: IN 	STD_LOGIC;
			MemtoReg_ctrl_i 		: IN 	STD_LOGIC;
			RegDst_ctrl_i 			: IN 	STD_LOGIC;
			jumper_ctrl_i   		: IN    STD_LOGIC_VECTOR(2 DOWNTO 0);
			pc_4_jump_i    			: IN    STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			Interrupt_ctrl_JAL_i	: IN 	STD_LOGIC;
			Interrupt_ctrl_LW_i		: IN 	STD_LOGIC;
			INTA_i					: IN 	STD_LOGIC;
			PC_Savein_k1_i			: IN	STD_LOGIC_VECTOR(9 DOWNTO 0);
			GIE_o					: OUT   STD_LOGIC;
			read_data1_o			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			read_data2_o			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			sign_extend_o 			: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
			Type_PCAddr_after_LW	: OUT 	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0)	
	);
	end component;
---------------------------------------------------------		
	component Ifetch is
		generic(
		WORD_GRANULARITY : boolean 	:= False;
		DATA_BUS_WIDTH : integer 	:= 32;
		PC_WIDTH : integer 			:= 10;
		NEXT_PC_WIDTH : integer 	:= 8; -- NEXT_PC_WIDTH = PC_WIDTH-2
		ITCM_ADDR_WIDTH : integer 	:= 8;
		WORDS_NUM : integer 		:= 256;
		INST_CNT_WIDTH : integer 	:= 16
	);
	PORT(	
		clk_i, rst_i 			: IN 	STD_LOGIC;
		add_result_i 			: IN 	STD_LOGIC_VECTOR(7 DOWNTO 0);
        Branch_ctrl_i 			: IN 	STD_LOGIC;
        zero_i 					: IN 	STD_LOGIC;
		jump_ctrl_in     		: IN    STD_LOGIC_VECTOR(2 downto 0);	
		reg_data_i      		: IN    STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
		Interrupt_ctrl_LW_o 	: OUT 	STD_LOGIC;
		Interrupt_ctrl_JAL_o	: OUT 	STD_LOGIC;
		Interrupt_JAL_addr		: IN 	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
		INTR_i					: IN 	STD_LOGIC;
		INTA_o					: OUT	STD_LOGIC := '1';
		PC_return_after_INTR	: OUT 	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0):= "0000000000";
		pc_o 					: OUT	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
		pc_plus4_o 				: OUT	STD_LOGIC_VECTOR(PC_WIDTH-1 DOWNTO 0);
		instruction_o 			: OUT	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
		inst_cnt_o 				: OUT	STD_LOGIC_VECTOR(INST_CNT_WIDTH-1 DOWNTO 0)	
	);
	end component;
---------------------------------------------------------
-- OLD PLL COMPONENT
	COMPONENT PLL is port(
	    areset		: IN STD_LOGIC  := '0';
		inclk0		: IN STD_LOGIC  := '0';
		c0     		: OUT STD_LOGIC ;
		locked		: OUT STD_LOGIC );
    END COMPONENT;
 
-- NEW PLL COMPONENT
/*	COMPONENT PLL IS
	  PORT(
		areset  : IN  STD_LOGIC := '0';
		inclk0  : IN  STD_LOGIC := '0';
		c0      : OUT STD_LOGIC;   -- שעון מהיר
		c1      : OUT STD_LOGIC;   -- שעון איטי (למשל ל-FIR)
		locked  : OUT STD_LOGIC
	  );
	END COMPONENT;
*/
---------------------------------------------------------	
	COMPONENT Shifter IS
    GENERIC (n : INTEGER := 32 ; -- vector length
             k : INTEGER := 5); -- k=log2(n)
    -- create port map - set type and size of each input port
    PORT ( func: IN std_logic_vector (5 downto 0); -- shift left (0) or right (1)
        x: IN STD_LOGIC_VECTOR (k-1 DOWNTO 0);
        y: IN std_logic_vector (n-1 DOWNTO 0);
        res: OUT STD_LOGIC_VECTOR (n-1 DOWNTO 0)
      --  cout: OUT STD_LOGIC
		);
	END COMPONENT;
--------------------------------------------------------
COMPONENT GPIO is 
	PORT(	 
				rst_i   : IN  STD_LOGIC;
				clk_i	: IN  STD_LOGIC;
				addr_i  : IN  STD_LOGIC_VECTOR(11 DOWNTO 0);
				wdata_i : IN  STD_LOGIC_VECTOR(31 DOWNTO 0);
				we_i    : IN  STD_LOGIC; -- Write Enable
				re_i    : IN  STD_LOGIC; -- Read Enable
				rdata_o : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
			
				Switches            	: IN   		STD_LOGIC_VECTOR(7 DOWNTO 0);
				LED_R 		        	: OUT   	STD_LOGIC_VECTOR(7 DOWNTO 0);
				HEX0,HEX1,HEX2,HEX3,HEX4,HEX5 	: OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0)
		);
	END COMPONENT;
	--------------------------------------------------------------------
COMPONENT MCU IS 
	GENERIC(WORD_GRANULARITY 	: boolean 	:= G_WORD_GRANULARITY;
			MODELSIM 			: integer 	:= G_MODELSIM;
			DATA_BUS_WIDTH 		: integer 	:= 32;
			ITCM_ADDR_WIDTH 	: integer 	:= G_ADDRWIDTH;
			DTCM_ADDR_WIDTH 	: integer 	:= G_ADDRWIDTH;
			PC_WIDTH 			: integer 	:= 14;
			FUNCT_WIDTH 		: integer 	:= 6;
			DATA_WORDS_NUM 		: integer 	:= G_DATA_WORDS_NUM;
			CLK_CNT_WIDTH 		: integer 	:= 16;
			INST_CNT_WIDTH 		: integer 	:= 16
	);
	PORT( 	rst_i					: IN		STD_LOGIC;
			clk_i					: IN		STD_LOGIC;
		--	fir_clk_i				: IN		STD_LOGIC;
			Switches            	: IN   		STD_LOGIC_VECTOR(7 DOWNTO 0) := X"AA";
			LED_R		 			: OUT   	STD_LOGIC_VECTOR(7 DOWNTO 0);
			HEX0,HEX1,HEX2,HEX3 	: OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0);
			HEX4,HEX5               : OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0);
			PWM_o					: OUT		STD_LOGIC;
			KEY3, KEY2				: IN 		STD_LOGIC;
			KEY1 					: IN 		STD_LOGIC
	);
	
	END COMPONENT;
	--------------------------------------------------------------------------------------------
	COMPONENT clk_synchronizer IS
  PORT (
    -- Source Clock Domain
    firclk_s_i        : IN  STD_LOGIC; 
    data_unsync_i    : IN  STD_LOGIC; 
    
    -- Destination Clock Domain
    fifoclk_f_i           : IN  STD_LOGIC; 
    data_sync_o      : OUT STD_LOGIC; 

    -- General
    rst_i        : IN  STD_LOGIC
  );
END COMPONENT ;
----------------------------------------------------------------------
COMPONENT FIR_Accelerator IS
    GENERIC (
        DATA_WIDTH : INTEGER := 32;
        ADDR_WIDTH : INTEGER := 12
    );
    PORT (
        mclk_i  : IN STD_LOGIC; -- Main system clock for bus interface
        rst_i   : IN STD_LOGIC;
        addr_i  : IN  STD_LOGIC_VECTOR(ADDR_WIDTH-1 DOWNTO 0);
        wdata_i : IN  STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        we_i    : IN  STD_LOGIC; -- Write Enable
        re_i    : IN  STD_LOGIC; -- Read Enable
        rdata_o : OUT STD_LOGIC_VECTOR(DATA_WIDTH-1 DOWNTO 0);
        fir_clk_i : IN STD_LOGIC;
		--enable_i : IN STD_LOGIC;
        irq_o    : OUT STD_LOGIC;
		firout_o : OUT STD_LOGIC;
		fifoempty_o : OUT STD_LOGIC
    );
END COMPONENT;
--------------------------------------------------------------------------------------------
COMPONENT Timer is 
	port ( 
			rst_i				: IN std_logic;
			wdata_i		  		: IN std_logic_vector (31 downto 0);
			MCLK_i 	 		  	: IN std_logic;
			we_i		  		: IN std_logic;
		--	re_i				: IN std_logic;
			addr_i		  		: IN std_logic_vector(11 downto 0);
			BT_irq             	: OUT std_logic;
			PWM_out 	  		: OUT std_logic := '0';
			rdata_o				: OUT std_logic_vector(31 DOWNTO 0)
		);
end COMPONENT;
--------------------------------------------------------------------------------------------
COMPONENT  InterruptController IS
	PORT(	clk_i	 			: IN 	STD_LOGIC;
				rst_i		 		: IN 	STD_LOGIC; -- reset from tb
				address_Bus		 	: IN 	STD_LOGIC_VECTOR( 11 DOWNTO 0 ); -- AddressBus
				Wdata_i				: IN    STD_LOGIC_VECTOR( 31 DOWNTO 0 );
				IRQ	 				: IN 	STD_LOGIC_VECTOR(7 DOWNTO 0);-- inturrput vector when every index is seperate 
				GIE	 				: IN 	STD_LOGIC; -- ENA for the all the inturrputs
				INTA	 			: IN 	STD_LOGIC; --Interrupt Ack
				UART_ST_error 		: IN STD_LOGIC;
				FIFO_Empty_i		: IN STD_LOGIC;
				FIROUT_i			: IN STD_LOGIC;
				re_i				: IN 	STD_LOGIC;
				we_i				: IN 	STD_LOGIC;
				Rdata_o				: OUT   STD_LOGIC_VECTOR( 31 DOWNTO 0 );
				INTR		 		: OUT 	STD_LOGIC --sayes to the CPU thats there is a request to interrupt
		); 
				
	END COMPONENT;
--------------------------------------------------------------------------------------------	
	
end aux_package;