library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_time_generation is

end tb_time_generation;

architecture Behavioral of tb_time_generation is

    component time_generation
        Port ( 
            clk100            : in  STD_LOGIC;
            Reset_sync_clk100 : in  STD_LOGIC;
            clken_1us         : out STD_LOGIC;
            clken_10us        : out STD_LOGIC;
            clken_1ms         : out STD_LOGIC
        );
    end component;

    -- Signaux internes
    signal clk100            : STD_LOGIC := '0';
    signal Reset_sync_clk100 : STD_LOGIC := '0';
    signal clken_1us         : STD_LOGIC;
    signal clken_10us        : STD_LOGIC;
    signal clken_1ms         : STD_LOGIC;

    -- Période horloge système
    constant clk_period : time := 10 ns;

begin

    -- Instanciation de l'UUT
    uut: time_generation Port map (
        clk100 => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1us => clken_1us,
        clken_10us => clken_10us,
        clken_1ms => clken_1ms
    );

    -- Process de l'horloge
    process
    begin
        clk100 <= '0';
        wait for clk_period/2;
        clk100 <= '1';
        wait for clk_period/2;
    end process;

    -- Process principal de stimulus
    process
    begin
        -- Maintien du reset un instant
        Reset_sync_clk100 <= '1';
        wait for 100 ns;
        Reset_sync_clk100 <= '0';
        
        -- On doit attendre assez longtemps pour voir les pulses de 1ms
        -- 1 ms = 1 000 us = 100 000 cycles d'horloge. 
        wait for 2.2 ms;
        
        wait;
    end process;

end Behavioral;
