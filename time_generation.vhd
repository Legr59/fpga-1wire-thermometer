library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity time_generation is
    Port ( 
        clk100            : in STD_LOGIC;  
        Reset_sync_clk100 : in STD_LOGIC;  
        clken_1us         : out STD_LOGIC;  
        clken_10us        : out STD_LOGIC;  
        clken_1ms         : out STD_LOGIC   
    );
end time_generation;


architecture Behavioral of time_generation is
    -- Compteurs internes indépendants
    signal counter_1us  : integer range 0 to 99; 
    signal counter_10us : integer range 0 to 999; 
    signal counter_1ms  : integer range 0 to 99999; 

begin
    process(clk100, Reset_sync_clk100)
    begin
        if Reset_sync_clk100 = '1' then
            -- Reset complet de l'état
            counter_1us  <= 0;
            counter_10us <= 0;
            counter_1ms  <= 0;
            clken_1us    <= '0';
            clken_10us   <= '0';
            clken_1ms    <= '0';
        elsif rising_edge(clk100) then
                -- 1. Logique du compteur 1µs (division par 100)
                if counter_1us = 99 then
                    counter_1us <= 0;
                    clken_1us   <= '1'; -- Impulsion système de 10ns
                else
                    counter_1us <= counter_1us + 1;
                    clken_1us   <= '0';
                end if;

                -- 2. Logique du compteur 10µs (division par 1000)
                if counter_10us = 999 then
                    counter_10us <= 0;
                    clken_10us   <= '1'; -- Impulsion système de 10ns
                else
                    counter_10us <= counter_10us + 1;
                    clken_10us   <= '0';
                end if;

                -- 3. Logique du compteur 1ms (division par 100000)
                if counter_1ms = 99999 then
                    counter_1ms <= 0;
                    clken_1ms   <= '1'; -- Impulsion système de 10ns
                else
                    counter_1ms <= counter_1ms + 1;
                    clken_1ms   <= '0';
                end if;
        end if;
    end process;

end Behavioral;
