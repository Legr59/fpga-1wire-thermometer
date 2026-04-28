library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_resynchro is
end tb_resynchro;

architecture Behavioral of tb_resynchro is

    -- Déclaration du composant à tester
    component Resynchro
        Port ( 
            clk100            : in  STD_LOGIC;  
            Reset_sync_clk100 : in  STD_LOGIC;  
            debug_in          : in  STD_LOGIC_VECTOR(7 downto 0); 
            onewire_in        : in  STD_LOGIC;  
            debug_in_clk100   : out STD_LOGIC_VECTOR(7 downto 0); 
            onewire_in_clk100 : out STD_LOGIC   
        );
    end component;

    -- Signaux internes 
    signal clk100            : STD_LOGIC := '0';
    signal reset             : STD_LOGIC := '0';
    signal debug_in          : STD_LOGIC_VECTOR(7 downto 0):= (others => '0');
    signal onewire_in        : STD_LOGIC := '0';
    signal debug_in_clk100   : STD_LOGIC_VECTOR(7 downto 0);
    signal onewire_in_clk100 : STD_LOGIC;

    constant clk_period : time := 10 ns;
    
begin

    -- Instanciation de l'UUT 
    uut: Resynchro
        port map (
            clk100            => clk100,
            Reset_sync_clk100 => reset,
            debug_in          => debug_in,
            onewire_in        => onewire_in,
            debug_in_clk100   => debug_in_clk100,
            onewire_in_clk100 => onewire_in_clk100
        );

    process
    begin
        clk100 <= '0';
        wait for clk_period/2;
        clk100 <= '1';
        wait for clk_period/2;
    end process;

    
    process
    begin
        reset <= '1';
        wait for 22 ns;
        reset <= '0';
        wait for 100 ns;
        debug_in <= "10101010";
        wait for 50 ns;
        debug_in <= "01010101";
        wait for 100 ns;
        onewire_in <= '1';
        wait for 50 ns;
        onewire_in <= '0';
        wait for 100 ns;
    end process;

end Behavioral;
