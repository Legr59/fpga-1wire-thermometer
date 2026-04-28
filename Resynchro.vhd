library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Bloc de resynchronisation (Resynchro)
-- Synchronise les entrées externes sur l'horloge système de 100MHz
-- Utilise Reset_sync_clk100 comme signal de remise à zéro interne
entity Resynchro is
    Port ( 
        clk100            : in  STD_LOGIC;  
        Reset_sync_clk100 : in  STD_LOGIC;  
        debug_in          : in  STD_LOGIC_VECTOR(7 downto 0); 
        onewire_in        : in  STD_LOGIC;  
        
        debug_in_clk100   : out STD_LOGIC_VECTOR(7 downto 0); 
        onewire_in_clk100 : out STD_LOGIC   
    );
end Resynchro;

architecture Behavioral of Resynchro is

    -- Chaînes de deux bascules pour la stabilité (évite la métastabilité)
    signal dbg_reg1, dbg_reg2 : STD_LOGIC_VECTOR(7 downto 0);
    signal ow_reg1, ow_reg2   : STD_LOGIC;

begin

    process(clk100, Reset_sync_clk100)
    begin
        -- Reset interne commandé par Reset_gen
        if Reset_sync_clk100 = '1' then
            dbg_reg1 <= (others => '0');
            dbg_reg2 <= (others => '0');
            ow_reg1  <= '1';
            ow_reg2  <= '1';
            
        elsif rising_edge(clk100) then
            -- Double étage de synchronisation pour le bus debug
            dbg_reg1 <= debug_in;
            dbg_reg2 <= dbg_reg1;
            
            -- Double étage de synchronisation pour OneWire
            ow_reg1 <= onewire_in;
            ow_reg2 <= ow_reg1;
        end if;
    end process;

    -- Affectation des sorties synchrones
    debug_in_clk100   <= dbg_reg2;
    onewire_in_clk100 <= ow_reg2;

end Behavioral;
