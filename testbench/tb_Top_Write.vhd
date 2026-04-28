library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_Top_Write is
end tb_Top_Write;

architecture Behavioral of tb_Top_Write is

    component Top_Write is
        Port (
            clk100            : IN  STD_LOGIC;
            Reset_sync_clk100 : IN  STD_LOGIC;
            clken_1us         : IN  STD_LOGIC;
            start_write       : IN  STD_LOGIC;
            data_byte         : IN  STD_LOGIC_VECTOR(7 downto 0);
            byte_done         : OUT STD_LOGIC;
            onewire_out_clk100: OUT STD_LOGIC
        );
    end component;

    signal clk100            : STD_LOGIC := '0';
    signal Reset_sync_clk100 : STD_LOGIC := '1';
    signal clken_1us         : STD_LOGIC := '0';
    signal start_write       : STD_LOGIC := '0';
    signal data_byte         : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal byte_done         : STD_LOGIC;
    signal onewire_out_clk100: STD_LOGIC;

    constant clk_period : time := 10 ns;

begin

    UUT: Top_Write port map (
        clk100            => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1us         => clken_1us,
        start_write       => start_write,
        data_byte         => data_byte,
        byte_done         => byte_done,
        onewire_out_clk100=> onewire_out_clk100
    );

    -- Génération de l'horloge 100 MHz
    clk_process: process
    begin
        clk100 <= '0';
        wait for clk_period/2;
        clk100 <= '1';
        wait for clk_period/2;
    end process;

    -- Génération de clken_1us (impulsion tous les 100 cycles)
    clken_process: process
    begin
        clken_1us <= '0';
        for i in 1 to 99 loop
            wait until rising_edge(clk100);
        end loop;
        clken_1us <= '1';
        wait until rising_edge(clk100);
    end process;

    -- Scénario de test principal
    stim_proc: process
    begin
        -- Maintenir le reset initial
        wait for 100 ns;
        wait until rising_edge(clk100);
        Reset_sync_clk100 <= '0';
        
        wait for 1 us;
        
        -- Demander l'écriture de l'octet x"CA" (11001010 en binaire)
        -- Le LSB (bit 0 = '0') va sortir en premier
        data_byte <= x"CA";
        wait until rising_edge(clk100);
        start_write <= '1';
        wait until rising_edge(clk100);
        start_write <= '0';
        
        -- On attend la fin de l'écriture (ça va prendre environ 8 * 120µs = ~1ms)
        wait until byte_done = '1';
        
        -- Attendre un peu pour observer le retour au repos
        wait for 100 us;
        
    end process;

end Behavioral;
