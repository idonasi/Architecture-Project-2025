LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;
USE work.cond_comilation_package.all;
USE work.aux_package.all;

ENTITY MCU IS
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
			--fir_clk_i				: IN		STD_LOGIC;
			Switches            	: IN   		STD_LOGIC_VECTOR(7 DOWNTO 0) := X"AA";
			LED_R		 			: OUT   	STD_LOGIC_VECTOR(7 DOWNTO 0);
			HEX0,HEX1,HEX2,HEX3 	: OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0);
			HEX4,HEX5               : OUT   	STD_LOGIC_VECTOR(6 DOWNTO 0);
			PWM_o					: OUT		STD_LOGIC;
			KEY3, KEY2				: IN 		STD_LOGIC;
			KEY1 					: IN 		STD_LOGIC
	);
END 	MCU;

ARCHITECTURE structure OF MCU IS


	signal  PLLOut 					: STD_LOGIC;

	-- Mips CPU
	SIGNAL  MemRead 	    						: STD_LOGIC; 
    SIGNAL  MemWrite 								: STD_LOGIC;
	SIGNAL  dataBus      							: STD_LOGIC_VECTOR(31 DOWNTO 0);
	SIGNAL	MemReadBus 								: STD_LOGIC; 
    SIGNAL 	MemWriteBus 							: STD_LOGIC;
    SIGNAL  AddressBus 								: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
	SIGNAL  LED_R_temp								: STD_LOGIC_VECTOR(7 DOWNTO 0);
	SIGNAL 	HEX0_temp,HEX1_temp,HEX2_temp,HEX3_temp : STD_LOGIC_VECTOR(6 DOWNTO 0);
	SIGNAL  HEX4_temp,HEX5_temp 					: STD_LOGIC_VECTOR(6 DOWNTO 0);

	SIGNAL 	sys_clk :STD_LOGIC;
	
   SIGNAL 	rst           			: STD_LOGIC;
   SIGNAL 	clk           	  		: STD_LOGIC;
   SIGNAL   mclk_cnt		  		: STD_LOGIC_VECTOR(CLK_CNT_WIDTH-1 DOWNTO 0);
   SIGNAL 	inst_cnt		  		: STD_LOGIC_VECTOR(INST_CNT_WIDTH-1 DOWNTO 0);
   SIGNAL   PC                		: STD_LOGIC_VECTOR(9 DOWNTO 0);

   SIGNAL   alu_result 		 		: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL   read_data1 		  		:	STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	read_data2        		: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	write_data		  		: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	instruction	      		: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	Branch_ctrl	      		:	STD_LOGIC;
   SIGNAL	Zero			  		: STD_LOGIC; 
   SIGNAL	MemWrite_ctrl	  		: STD_LOGIC;
   SIGNAL	RegWrite_ctrl	  		: STD_LOGIC;
   SIGNAL   BUS_ADDR_w          	: std_logic_vector(11 downto 0);  -- כתובת IO (byte-addressed; נשתמש בביטים הגבוהים לדקוד)
   SIGNAL   WRITE_DATA_w         	: std_logic_vector(31 downto 0);  -- נתוני כתיבה מ-CPU
   SIGNAL	READ_DATA_w          	: std_logic_vector(31 downto 0);  -- נתוני קריאה מן ה-IO
   SIGNAL	Write_EN_w           	: std_logic;                      -- כתיבה ל-IO
   SIGNAL	Read_EN_w            	: std_logic;   
   SIGNAL   peri                 	: STD_LOGIC;
   SIGNAL   peri_w              	: STD_LOGIC;
   signal 	MCLK_w				 	: STD_LOGIC;
   signal 	IRQ_vec				 	: STD_LOGIC_VECTOR(7 downto 0) := "00000000";
   SIGNAL   fir_irq				 	: STD_LOGIC;
   SIGNAL   BT_irq				 	: STD_LOGIC;	
   SIGNAL	fir_empty_w				: STD_LOGIC;
   signal 	INTR_w					: STD_LOGIC;
   signal 	INTA_w					: STD_LOGIC;
   SIGNAL	GIE_w					: STD_LOGIC;
   SIGNAL   fir_out_v               : STD_LOGIC;
   SIGNAL   data_from_gpio			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL   data_from_ic			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	data_from_fir			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL	data_from_timer			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   SIGNAL   data_from_peri_2_mips   : STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   signal   clk_div   				: STD_LOGIC_VECTOR(9 downto 0) := (others => '0'); -- מונה 10 ביט (0 עד 999)
   signal   fir_clk   				: std_logic := '0';
   signal 	w_data_FIR				: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   signal 	w_data_BTIMER			: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   signal 	w_data_IC				: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   signal 	w_data_GPIO				: STD_LOGIC_VECTOR(DATA_BUS_WIDTH-1 DOWNTO 0);
   signal 	rst_not					: STD_LOGIC;
   signal 	KEY1_not				: STD_LOGIC;
   SIGNAL 	KEY2_not				: STD_LOGIC;
   SIGNAL 	KEY3_not				: STD_LOGIC;
   signal   fir_clk_input			: STD_LOGIC;
BEGIN

	MemReadBus	<=	Read_EN_w and peri_w;
	MemWriteBus	<=	Write_EN_w and peri_w;
	LED_R <= LED_R_temp;
	HEX0 <= HEX0_temp;
	HEX1 <= HEX1_temp;
	HEX2 <= HEX2_temp;
	HEX3 <= HEX3_temp;
	HEX4 <= HEX4_temp;
	HEX5 <= HEX5_temp;
	
------INVERT KEYS----------------
rst_not <= not(rst_i) WHEN MODELSIM = 0 else rst_i;
KEY1_not<= not(KEY1)  WHEN MODELSIM = 0 else KEY1;
KEY2_not<= not(KEY2)  WHEN MODELSIM = 0 else KEY2;
KEY3_not<= not(KEY3)  WHEN MODELSIM = 0 else KEY3;

-------------------------
	
	IRQ_vec(0) <= '0' ;-- UART 
	IRQ_vec(1) <= '0' ;-- UART
	IRQ_vec(2) <= BT_irq;
	IRQ_vec(3) <= KEY1_not;
	IRQ_vec(4) <= KEY2_not;
	IRQ_vec(5) <= KEY3_not;
	IRQ_vec(6) <= fir_irq;		
	
	----- Clock Divider ----------------

process(MCLK_w, rst_not)
begin
  if rst_not = '1' then
    clk_div <= (others => '0');
  elsif rising_edge(MCLK_w) then
      clk_div <= clk_div + '1';
   end if;
  
end process;

fir_clk <= clk_div(9);
fir_clk_input <= fir_clk when MODELSIM = 0 ELSE clk_i;

-----Mux_data_Peri--------------
w_data_BTIMER 	<= WRITE_DATA_w WHEN (BUS_ADDR_w = X"81C" or BUS_ADDR_w = X"820" or BUS_ADDR_w = X"824" or BUS_ADDR_w = X"828") ELSE (others => 'Z'); 
w_data_FIR 		<= WRITE_DATA_w WHEN (BUS_ADDR_w = X"82C" or BUS_ADDR_w = X"830" or BUS_ADDR_w = X"834" or BUS_ADDR_w = X"838" or BUS_ADDR_w = X"83C") ELSE (others => 'Z'); 
w_data_IC 		<= WRITE_DATA_w WHEN (BUS_ADDR_w = X"840" or BUS_ADDR_w = X"841" or BUS_ADDR_w = X"842") ELSE (others => 'Z'); 
w_data_GPIO 	<= WRITE_DATA_w WHEN (BUS_ADDR_w = X"800" or BUS_ADDR_w = X"804" or BUS_ADDR_w = X"805" or BUS_ADDR_w = X"808" or 
				 BUS_ADDR_w = X"809" or BUS_ADDR_w = X"80C" or BUS_ADDR_w = X"80D" or BUS_ADDR_w = X"810" or BUS_ADDR_w = X"814") ELSE (others => 'Z'); 
 --OLD PLL CALL
		-- connect the PLL component
	G0:
	if (MODELSIM = 0) generate
	  MCLK: PLL
		PORT MAP (
			inclk0 	=> clk_i,
			c0 		=> MCLK_w
		);
	else generate
		MCLK_w <= clk_i;
	end generate;

--NEW PLL CALL 
/*	-- connect the PLL component
	G0:
	if (MODELSIM = 0) generate
	  MCLK: PLL
		PORT MAP (
		  areset  => '0',         -- אם אין לך Reset, פשוט תקבע ל־'0'
		  inclk0  => clk_i,       -- השעון הנכנס (למשל 50MHz)
		  c0      => MCLK_w,      -- יציאת שעון מהיר
		--  c1      => fir_clk,   -- יציאת שעון איטי (ל-FIR)
		  locked  => open         -- אפשר לחבר לסיגנל אם תרצה לוודא שהוא נעול
		);
	else generate
	  MCLK_w   <= clk_i;
	 -- fir_clk <= clk_i;         -- סימולציה: מחקה את שני השעונים
	end generate;
*/

	-- PORT MAPING
   CPU: MIPS
   generic map( 
			WORD_GRANULARITY  	=> G_WORD_GRANULARITY,
	        MODELSIM 		    => G_MODELSIM,
			DATA_BUS_WIDTH 	    => 32,
			ITCM_ADDR_WIDTH 	=> G_ADDRWIDTH,
			DTCM_ADDR_WIDTH  	=> G_ADDRWIDTH,
			PC_WIDTH 	        => 10,
			FUNCT_WIDTH 		=> 6,
			DATA_WORDS_NUM  	=> G_DATA_WORDS_NUM,
			CLK_CNT_WIDTH 	    => 16,
			INST_CNT_WIDTH  	=> 16
	)
	PORT MAP(
	        rst_i		 		=> rst_not,
			clk_i				=> MCLK_w,
			INTR_i				=> INTR_w,
			-- Output important signals to pins for easy display in SignalTap
			pc_o				=> PC,
			alu_result_o 		=> alu_result,	
			read_data1_o 		=> read_data1,
			read_data2_o 		=> read_data2,
			write_data_o        => write_data,		
			instruction_top_o	=> instruction,
			Branch_ctrl_o		=> Branch_ctrl,
			Zero_o				=> Zero, 
			MemWrite_ctrl_o		=> MemWrite_ctrl,
			RegWrite_ctrl_o     => RegWrite_ctrl,
			mclk_cnt_o			=> mclk_cnt,
			inst_cnt_o 			=> inst_cnt,
            BUS_ADDR_o          => BUS_ADDR_w,
			WRITE_DATA_2CPU     => WRITE_DATA_w,
			READ_DATA_i         => data_from_peri_2_mips,
			Write_EN_o          => Write_EN_w,
			Read_EN_o           => Read_EN_w,
			peri                => peri_w,
			GIE_out				=> GIE_w,
			INTA_o				=> INTA_w
	);		
	
			
	
   IO: GPIO
	PORT MAP(	
				rst_i 			=> rst_not,
				clk_i 			=> MCLK_w,
				addr_i      	=> BUS_ADDR_w,  
			    wdata_i     	=> w_data_GPIO,  
			    we_i        	=> MemWriteBus,
			    re_i        	=> MemReadBus,
			    rdata_o     	=> data_from_gpio, 
				Switches		=> Switches,
				LED_R 			=> LED_R_temp,
				HEX0			=> HEX0_temp,
				HEX1			=> HEX1_temp,
				HEX2			=> HEX2_temp,
				HEX3			=> HEX3_temp,
				HEX4			=> HEX4_temp,
				HEX5			=> HEX5_temp
	);
				
	FIR: FIR_Accelerator 
	 GENERIC MAP (
        DATA_WIDTH => 32,
        ADDR_WIDTH => 12
    )
	PORT MAP(
				mclk_i  		=> MCLK_w,
				rst_i   		=> rst_not,
				addr_i  		=> BUS_ADDR_w,
				wdata_i 		=> w_data_FIR,
				we_i    		=> MemWriteBus,
				re_i   			=> MemReadBus,
				rdata_o 		=> data_from_fir,
				fir_clk_i 		=> fir_clk,
				irq_o   		=> fir_irq,
				firout_o		=> fir_out_v,
				fifoempty_o 	=> fir_empty_w	
			);
	BTIMER: Timer
	PORT MAP(
				rst_i			=> rst_not,
				wdata_i			=> w_data_BTIMER, 		
				MCLK_i 	 		=> MCLK_w,	  	
				we_i			=> MemWriteBus, 	
				addr_i			=> BUS_ADDR_w, 		
				BT_irq      	=> BT_irq,     	
				PWM_out 		=> PWM_o, 		
				rdata_o			=> 	data_from_timer	
			);	
	IC:	InterruptController	
	PORT MAP(
				clk_i	 		=>	MCLK_w,
				rst_i		 	=>	rst_not,
				address_Bus		=>	BUS_ADDR_w,
				Wdata_i			=>	w_data_IC,
				IRQ	 			=>	IRQ_vec, 
				GIE	 			=>	GIE_w,
				INTA	 		=>	INTA_w,
				UART_ST_error 	=>	'0',
				FIFO_Empty_i	=>	fir_empty_w,
				FIROUT_i		=>	fir_out_v,
				re_i			=>	MemReadBus,
				we_i			=>	MemWriteBus,
				Rdata_o			=>	data_from_ic,
				INTR		 	=>	INTR_w
			);	
				
			
		data_from_peri_2_mips <= data_from_gpio when MemReadBus = '1' and BUS_ADDR_w = X"810" 					else 
								 data_from_ic when (INTA_w= '0') or (BUS_ADDR_w = X"840" and MemReadBus = '1') or 
								 (BUS_ADDR_w = X"841" and MemReadBus = '1')										else
								 data_from_fir when MemReadBus = '1' 											else 
								 data_from_timer when MemWriteBus = '1' 										else 
								 (others => 'Z');
end structure;	