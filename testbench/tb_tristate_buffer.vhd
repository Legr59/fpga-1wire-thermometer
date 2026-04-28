library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_tristate_buffer is
end tb_tristate_buffer;

architecture Behavioral of tb_tristate_buffer is

    -- Déclaration du composant à tester
    component tristate_buffer
        Port ( 
            onewire_out_clk100 : in  STD_LOGIC;
            onewire_out        : out STD_LOGIC
        );
    end component;

    -- Signaux internes 
    signal s_in  : STD_LOGIC := '0';
    signal s_out : STD_LOGIC;
    
begin

    -- Instanciation de l'UUT 
    uut: tristate_buffer
        port map (
            onewire_out_clk100 => s_in,
            onewire_out        => s_out
        );

    -- Processus 
    process
    begin
        -- Test 1 : Entrée à '0' -> La sortie doit être '0' (buffer actif)
        s_in <= '0';
        wait for 100 ns;
        
        -- Test 2 : Entrée à '1' -> La sortie doit être 'Z' (haute impédance)
        s_in <= '1';
        wait for 100 ns;
    
        -- Test 3 : Retour à '0'
        s_in <= '0';
        wait for 100 ns;
       
        wait for 100 ns;
    end process;

end Behavioral;
