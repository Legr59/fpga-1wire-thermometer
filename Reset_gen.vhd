library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Reset_gen is
    Port ( 
        clk100            : in STD_LOGIC;  
        reset             : in STD_LOGIC;  
        Reset_sync_clk100 : out STD_LOGIC  
    );
end Reset_gen;

architecture Behavioral of Reset_gen is

    signal rst_int1 : STD_LOGIC; -- 1ère bascule : Absorbe la potentielle métastabilité au relâchement
    signal rst_int2 : STD_LOGIC; -- 2ème bascule : Distribue un signal propre et stable au reste du FPGA

begin

    process(clk100, reset) 
    begin
        -- 1. ACTIVATION ASYNCHRONE 
        if reset = '1' then
            rst_int1 <= '1';
            rst_int2 <= '1';
        
        -- 2. RELÂCHEMENT SYNCHRONE 
        elsif rising_edge(clk100) then
            rst_int1 <= '0';
            rst_int2 <= rst_int1;
        end if;
    end process;

    -- On connecte la sortie 
    Reset_sync_clk100 <= rst_int2;

end Behavioral;
