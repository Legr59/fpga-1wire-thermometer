library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_Reset_gen is

end tb_Reset_gen;

architecture Behavioral of tb_Reset_gen is

    component Reset_gen
        Port ( 
            clk100             : in STD_LOGIC;
            reset              : in STD_LOGIC;
            Reset_sync_clk100 : out STD_LOGIC
        );
    end component;

    signal clk100             : STD_LOGIC := '0';
    signal reset              : STD_LOGIC := '0';
    signal Reset_sync_clk100 : STD_LOGIC;

    constant clk_period : time := 10 ns;

begin

    uut: Reset_gen Port map (
        clk100             => clk100,
        reset              => reset,
        Reset_sync_clk100 => Reset_sync_clk100
    );

    process
    begin
        clk100 <= '0';
        wait for clk_period / 2;  
        clk100 <= '1';
        wait for clk_period / 2;  
    end process;

     process
    begin
        wait for 22 ns;
        
        -- ==========================================
        -- 1. TEST DE L'ACTIVATION ASYNCHRONE
        -- ==========================================
        reset <= '1';
        
        wait for 43 ns; 
        
        -- ==========================================
        -- 2. TEST DU RELÂCHEMENT SYNCHRONE (Le plus important !)
        -- ==========================================
        reset <= '0';
        
        wait for 50 ns;
        
        -- ==========================================
        -- 3. TEST D'UN APPUI COURT
        -- ==========================================
        reset <= '1';
        wait for 12 ns;
        reset <= '0';
        
        -- Fin de la simulation
        wait for 100 ns;
        wait; -- Stoppe définitivement le processus
    end process;

end Behavioral;
