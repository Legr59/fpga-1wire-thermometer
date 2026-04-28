library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Buffer Tri-State avec entrée nommée onewire_out_clk100
entity tristate_buffer is
    Port ( 
        onewire_out_clk100 : in  STD_LOGIC; -- Entrée synchrone depuis la logique interne
        onewire_out        : out STD_LOGIC  -- Port physique de sortie de la puce
    );
end tristate_buffer;

architecture Behavioral of tristate_buffer is
begin
    -- On force l'état physique à '0' si la logique interne demande '0', sinon on laisse à 'Z'
    onewire_out <= '0' when onewire_out_clk100 = '0' else 'Z';
end Behavioral;
