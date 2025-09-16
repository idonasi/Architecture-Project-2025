--------------------------------------------------------------------------------
-- File: toggle_synchronizer_single_file.vhd
-- Description: An edge-detecting synchronizer implemented in a single file.
--              The 2-FF synchronizer logic is integrated directly.
--------------------------------------------------------------------------------
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;

ENTITY clk_synchronizer IS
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
END ENTITY clk_synchronizer;

ARCHITECTURE rtl OF clk_synchronizer IS

    SIGNAL tff_s                : STD_LOGIC := '0'; 
    SIGNAL tff_sync_stage1_s    : STD_LOGIC;     
    SIGNAL tff_sync_stage2_s    : STD_LOGIC;      
    SIGNAL tff_synced_delayed_s : STD_LOGIC;      
BEGIN

    -- Process 1: T-Flip-Flop logic in the source clock domain (firclk_s_i)
   
    tff_proc : PROCESS(firclk_s_i, rst_i)
    BEGIN
        IF rst_i = '1' THEN
            tff_s <= '0';
        ELSIF rising_edge(firclk_s_i) THEN
            IF data_unsync_i = '1' THEN
                tff_s <= NOT tff_s;
            END IF;
        END IF;
    END PROCESS tff_proc;

    -- Process 2: Integrated 2-Flip-Flop Synchronizer logic in the destination clock domain
    
    sync_proc : PROCESS(fifoclk_f_i, rst_i)
    BEGIN
        IF rst_i = '1' THEN
            tff_sync_stage1_s <= '0';
            tff_sync_stage2_s <= '0';
        ELSIF rising_edge(fifoclk_f_i) THEN
            tff_sync_stage1_s <= tff_s;
            tff_sync_stage2_s <= tff_sync_stage1_s;
        END IF;
    END PROCESS sync_proc;
    
    -- Process 3: Delay the synchronized signal by one cycle in the destination domain
    
    delay_proc : PROCESS(fifoclk_f_i, rst_i)
    BEGIN
        IF rst_i = '1' THEN
            tff_synced_delayed_s <= '0';
        ELSIF rising_edge(fifoclk_f_i) THEN
            tff_synced_delayed_s <= tff_sync_stage2_s;
        END IF;
    END PROCESS delay_proc;
    
    -- Combinational Logic: XOR to detect the edge and create a single-cycle pulse
    
    data_sync_o <= tff_sync_stage2_s XOR tff_synced_delayed_s;

END ARCHITECTURE rtl;