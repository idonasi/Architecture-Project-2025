LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_SIGNED.ALL;
USE work.aux_package.all;



	ENTITY  InterruptController IS
		PORT(	clk_i	 			: IN 	STD_LOGIC;
				rst_i		 		: IN 	STD_LOGIC; -- reset from tb
				address_Bus		 	: IN 	STD_LOGIC_VECTOR( 11 DOWNTO 0 ); -- address_Bus
				Wdata_i				: IN    STD_LOGIC_VECTOR( 31 DOWNTO 0 );
				IRQ	 				: IN 	STD_LOGIC_VECTOR(7 DOWNTO 0);-- inturrput vector when every index is seperate 
				GIE	 				: IN 	STD_LOGIC; -- ENA for the all the inturrputs
				INTA	 			: IN 	STD_LOGIC; --Interrupt Ack
				UART_ST_error 		: IN    STD_LOGIC;
				FIFO_Empty_i		: IN    STD_LOGIC;
				FIROUT_i			: IN    STD_LOGIC;
				re_i				: IN 	STD_LOGIC;
				we_i				: IN 	STD_LOGIC;
				Rdata_o				: OUT   STD_LOGIC_VECTOR( 31 DOWNTO 0 );
				INTR		 		: OUT 	STD_LOGIC --sayes to the CPU thats there is a request to interrupt
			); 
				
	END InterruptController;
	
	
	
	ARCHITECTURE Inside OF InterruptController IS
	
	-- Constants for easy implementation--------------------------------------------------------------------
	 CONSTANT IE_address   : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"840";
	 CONSTANT IFG_address  : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"841";
     CONSTANT TYPE_address : STD_LOGIC_VECTOR(11 DOWNTO 0) := x"842";
	 
	 CONSTANT TYPE_RESET   : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"00";
	 CONSTANT TYPE_error   : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"04";
	 CONSTANT TYPE_UART_RX : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"08";
     CONSTANT TYPE_UART_TX : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"0C";
     CONSTANT TYPE_BTIMER  : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"10";
     CONSTANT TYPE_KEY1    : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"14";
     CONSTANT TYPE_KEY2    : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"18";
     CONSTANT TYPE_KEY3    : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"1C";
     CONSTANT TYPE_FIFO    : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"20";
 	 CONSTANT TYPE_FIR_OUT : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"24";
	 
	 --------------------------------------------------------------------------------------------------------
	 signal IE_reg 			: STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00";
 	 signal IF_reg 			: STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00"; 
	 signal IRQ_sync		: STD_LOGIC_VECTOR(7 DOWNTO 0) ;
	 signal clr_irq    		: STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00"; 
	 signal irq_i  		    : STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00";
	 signal Interrupt_Type	: STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00";
	 signal INTA_d			: STD_LOGIC;
	 signal prev_irq		: STD_LOGIC_VECTOR(7 DOWNTO 0) := X"00";
 	 
 	 
 	
	
	
	
	BEGIN
	
	IRQ_sync <= IRQ;
	
	
	-- Interrupt Request To Cpu 
	INTR 	<= (GIE and (
				IF_reg(6) or IF_reg(5) or 
				IF_reg(4) or IF_reg(3) or 
				IF_reg(2) or IF_reg(1) or 
				IF_reg(0) or IF_reg(0)));   
	
	
	Rdata_o <= (X"000000" & Interrupt_Type) WHEN INTA = '0'  			   						ELSE
			   (X"000000" & IE_reg) 		WHEN (address_Bus = IE_address and re_i = '1')   	ELSE
			   (X"000000" & IF_reg)			WHEN (address_Bus = IFG_address and re_i = '1')		ELSE
			   
			   
	
	(OTHERS => 'Z') ;

	
	 IE_update : PROCESS(clk_i,address_Bus,IE_reg,irq_i,rst_i,we_i)  --Update the Interrupt Enable register when the address match the relevant 
    BEGIN
		IF rst_i = '1' THEN
			IE_reg  <= (OTHERS => '0');
			
		ELSIF falling_edge(clk_i) and we_i = '1' THEN
			IF address_Bus = IE_address THEN
					IE_reg <= Wdata_i(7 DOWNTO 0);
			--ELSIF address_Bus = IFG_address THEN 	
					--IF_reg <= Wdata_i(7 DOWNTO 0);
			END IF;
		--ELSE 	
				--IF_reg(5) <= irq_i(5) and IE_reg(5) ;
				--IF_reg(4) <= irq_i(4) and IE_reg(4) ;
				--IF_reg(3) <= irq_i(3) and IE_reg(3) ;
				--IF_reg(2) <= irq_i(2) and IE_reg(2) ;
				--IF_reg(1) <= irq_i(1) and IE_reg(1) ;
				--IF_reg(0) <= irq_i(0) and IE_reg(0) ;
		End IF;
	END PROCESS IE_update;	
	---IFG update unsync----
	IF_reg <= Wdata_i(7 DOWNTO 0) when (address_Bus = IFG_address and we_i = '1') else 
		      irq_i and IE_reg;

	
	/* IFG_update : PROCESS(clk_i,clr_irq,INTA,Interrupt_Type) --Update IFG after the CPU handle the Interrupt
	--VARIABLE ifg_next_v : STD_LOGIC_VECTOR(7 DOWNTO 0);
		BEGIN					
			IF rising_edge(clk_i) THEN
			
				IF INTA = '0' THEN
					CASE Interrupt_Type IS
						WHEN TYPE_error   => clr_irq(0) <= '1';
						WHEN TYPE_UART_RX => clr_irq(0) <= '1';
						WHEN TYPE_UART_TX => clr_irq(1) <= '1';
						WHEN TYPE_BTIMER  => clr_irq(2) <= '1';
						WHEN TYPE_KEY1    => clr_irq(3) <= '1';
						WHEN TYPE_KEY2    => clr_irq(4) <= '1';
						WHEN TYPE_KEY3    => clr_irq(5) <= '1';
						WHEN TYPE_FIFO    => clr_irq(6) <= '1';
						WHEN TYPE_FIR_OUT => clr_irq(6) <= '1';
						WHEN OTHERS       => NULL; -- דגלי המקשים (KEYs) לא מתאפסים אוטומטית
					END CASE;
				END IF;	
			END IF;
				
	END PROCESS IFG_update; */
	
	clr_irq(0) <= '0' when (Interrupt_Type = TYPE_UART_RX and INTA = '0') else '1';
	clr_irq(1) <= '0' when (Interrupt_Type = TYPE_UART_TX and INTA = '0' ) else '1';
	clr_irq(2) <= '0' when (Interrupt_Type = TYPE_BTIMER and INTA = '0' ) else '1';
	clr_irq(3) <= '0' when (Interrupt_Type = TYPE_KEY1 and INTA = '0' ) else '1';
	clr_irq(4) <= '0' when (Interrupt_Type = TYPE_KEY2 and INTA = '0') else '1';
	clr_irq(5) <= '0' when (Interrupt_Type = TYPE_KEY3 and INTA = '0' ) else '1';
	clr_irq(6) <= '0' when ((Interrupt_Type = TYPE_FIFO or Interrupt_Type = TYPE_FIR_OUT) and INTA = '0') else '1';

			
				
	--Flip flop to sync irq_i for each interrupt			
				
	PROCESS(rst_i,clk_i,IRQ_sync(0),clr_irq(0),prev_irq(0))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(0) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(0) ='0' THEN
		irq_i(0) <= '0';
		 
		ELSIF IRQ_sync(0) = '1'  and prev_irq(0) = '0' THEN
		irq_i(0) <= '1';
		prev_irq(0) <= '1';
		
		ELSIF IRQ_sync(0) = '0' THEN 
		prev_irq(0) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(1),clr_irq(1),prev_irq(1))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(1) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(1) ='0' THEN
		irq_i(1) <= '0';
		 
		ELSIF IRQ_sync(1) = '1' and prev_irq(1) = '0' THEN
		irq_i(1) <= '1';
		prev_irq(1) <= '1';
		
		ELSIF IRQ_sync(1) = '0' THEN 
		prev_irq(1) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(2),clr_irq(2),prev_irq(2))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(2) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(2) ='0' THEN
		irq_i(2) <= '0';
		 
		ELSIF IRQ_sync(2) = '1' and prev_irq(2) = '0' THEN
		irq_i(2) <= '1';
		prev_irq(2) <= '1';
		
		ELSIF IRQ_sync(2) = '0' THEN 
		prev_irq(2) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(3),clr_irq(3),prev_irq(3))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(3) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(3) ='0' THEN
		irq_i(3) <= '0';
		 
		ELSIF IRQ_sync(3) = '1' and prev_irq(3) = '0' THEN
		irq_i(3) <= '1';
		prev_irq(3) <= '1';
		
		ELSIF IRQ_sync(3) = '0' THEN 
		prev_irq(3) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(4),clr_irq(4),prev_irq(4))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(4) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(4) ='0' THEN
		irq_i(4) <= '0';
		 
		ELSIF IRQ_sync(4) = '1' and prev_irq(4) = '0' THEN
		irq_i(4) <= '1';
		prev_irq(4) <= '1';
		
		ELSIF IRQ_sync(4) = '0' THEN 
		prev_irq(4) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(5),clr_irq(5),prev_irq(5))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(5) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(5) ='0' THEN
		irq_i(5) <= '0';
		 
		ELSIF IRQ_sync(5) = '1' and prev_irq(5) = '0' THEN
		irq_i(5) <= '1';
		prev_irq(5) <= '1';
		
		ELSIF IRQ_sync(5) = '0' THEN 
		prev_irq(5) <= '0';
		END IF;
	  END IF;
	END PROCESS;
	
	PROCESS(rst_i,clk_i,IRQ_sync(6),clr_irq(6),prev_irq(6))
	BEGIN
	  IF rst_i = '1' THEN
		irq_i(6) <= '0';
	  ELSIF rising_edge(clk_i) THEN	
		IF clr_irq(6) ='0' THEN
		irq_i(6) <= '0';
		 
		ELSIF IRQ_sync(6) = '1' and prev_irq(6) = '0' THEN
		irq_i(6) <= '1';
		prev_irq(6) <= '1';
		
		ELSIF IRQ_sync(6) = '0' THEN 
		prev_irq(6) <= '0';
		END IF;
	  END IF;
	END PROCESS;

	
	
-- Update Type of interrupt according to priority table 	
	
	PROCESS(clk_i,rst_i,IF_reg)
	BEGIN
  IF rising_edge(clk_i) THEN
    IF rst_i = '1' THEN
      Interrupt_Type <= TYPE_RESET;
	--ELSIF (address_Bus = X"842" and we_i = '1') THEN
		--Interrupt_Type <= Wdata_i(7 DOWNTO 0);
    ELSE
      IF IF_reg(0) = '1' THEN
        IF UART_ST_error = '1' THEN
		Interrupt_Type <= TYPE_error;
		ELSE
        Interrupt_Type <= TYPE_UART_RX; 
		END IF;
      ELSIF IF_reg(1)   = '1' THEN
		Interrupt_Type <= TYPE_UART_TX;
	  ELSIF IF_reg(2)   = '1' THEN
        Interrupt_Type <= TYPE_BTIMER;      -- BTimer
      ELSIF IF_reg(3)   = '1' THEN
        Interrupt_Type <= TYPE_KEY1;      -- Key1
      ELSIF IF_reg(4)   = '1' THEN
        Interrupt_Type <= TYPE_KEY2;      -- Key2
      ELSIF IF_reg(5)   = '1' THEN
        Interrupt_Type <= TYPE_KEY3;      -- Key3
	  ELSIF IF_reg(6)   = '1' THEN
		IF FIFO_Empty_i = '1' THEN
        Interrupt_Type <= TYPE_FIFO;      	-- FIR EMPTY
		ELSIF FIROUT_i  = '1'  THEN
		Interrupt_Type <= TYPE_FIR_OUT;
		END IF;
	
      ELSE 
		Interrupt_Type <= X"00";      
      END IF;
    END IF;
  END IF;
END PROCESS;
/*
PROCESS(clk_i,rst_i)
	BEGIN
    IF rst_i = '1' THEN
		INTA_d <= '1';
	ELSIF falling_edge(clk_i) THEN
		INTA_d <= INTA;
	END IF;
END PROCESS;
		
*/	
	end Inside;