library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Read_control is
    Port (
        clk100            : IN  STD_LOGIC;
        Reset_sync_clk100 : IN  STD_LOGIC;
        start_read_octet  : IN  STD_LOGIC;
        read_bit_done     : IN  STD_LOGIC;
        bit_read          : IN  STD_LOGIC;
        start_read_bit    : OUT STD_LOGIC;
        read_octet_done   : OUT STD_LOGIC;
        data_byte_out     : OUT STD_LOGIC_VECTOR(7 downto 0)
    );
end Read_control;

architecture Behavioral of Read_control is

    type state_type is (IDLE, READING, BIT_EVOLUTION, DONE);
    signal current_state : state_type;
    signal current_bit   : integer range 0 to 7;
    signal shift_reg     : STD_LOGIC_VECTOR(7 downto 0);

begin

    process(clk100, Reset_sync_clk100)
    begin
        if Reset_sync_clk100 = '1' then
            current_state    <= IDLE;
            current_bit      <= 0;
            shift_reg        <= "00000000";
            start_read_bit   <= '0';
            read_octet_done  <= '0';
        elsif rising_edge(clk100) then
            case current_state is
                when IDLE =>
                    start_read_bit  <= '0';
                    read_octet_done <= '0';
                    current_bit     <= 0;
                    if start_read_octet = '1' then
                        current_state <= READING;
                    end if;

                when READING =>
                    start_read_bit <= '1';
                    current_state  <= BIT_EVOLUTION;

                when BIT_EVOLUTION =>
                    start_read_bit <= '0';
                    if read_bit_done = '1' then
                        -- Protocole 1-Wire : le LSB arrive en premier.
                        -- On décale le registre vers la droite et le nouveau bit arrive en MSB.
                        shift_reg <= bit_read & shift_reg(7 downto 1);
                        
                        if current_bit >= 7 then
                            current_state <= DONE;
                        else
                            current_bit   <= current_bit + 1;
                            current_state <= READING;
                        end if;
                    end if;

                when DONE =>
                    read_octet_done <= '1';
                    current_state   <= IDLE;
                    
            end case;
        end if;
    end process;
    
    data_byte_out <= shift_reg;

end Behavioral;
