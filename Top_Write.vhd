library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Top_Write is
    Port (
        clk100            : IN  STD_LOGIC;
        Reset_sync_clk100 : IN  STD_LOGIC;
        clken_1us         : IN  STD_LOGIC;
        start_write       : IN  STD_LOGIC;
        data_byte         : IN  STD_LOGIC_VECTOR(7 downto 0);
        byte_done         : OUT STD_LOGIC;
        onewire_out_clk100: OUT STD_LOGIC
    );
end Top_Write;

architecture Behavioral of Top_Write is

    component Write is
        Port (
            clk100            : IN  STD_LOGIC;
            Reset_sync_clk100 : IN  STD_LOGIC;
            clken_1us         : IN  STD_LOGIC;
            enable_write      : IN  STD_LOGIC;
            data_bit          : IN  STD_LOGIC;
            write_done        : OUT STD_LOGIC;
            onewire_out_clk100: OUT STD_LOGIC
        );
    end component;

    component Write_control is
        Port(
            clk100            : IN  STD_LOGIC;
            Reset_sync_clk100 : IN  STD_LOGIC;
            Octet_in          : IN  STD_LOGIC_VECTOR(7 downto 0);
            Write_bit_DONE    : IN  STD_LOGIC;
            start_write_octet : IN  STD_LOGIC;
            bit_to_write      : OUT STD_LOGIC;
            start_write_bit   : OUT STD_LOGIC;
            Write_octet_DONE  : OUT STD_LOGIC
        );
    end component;

    -- Signaux internes
    signal s_enable_write : STD_LOGIC;
    signal s_data_bit     : STD_LOGIC;
    signal s_write_done   : STD_LOGIC;

begin

    Inst_Write: Write
    port map(
        clk100            => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        clken_1us         => clken_1us,
        enable_write      => s_enable_write,
        data_bit          => s_data_bit,
        write_done        => s_write_done,
        onewire_out_clk100=> onewire_out_clk100
    );

    Inst_Write_control: Write_control
    port map(
        clk100            => clk100,
        Reset_sync_clk100 => Reset_sync_clk100,
        Octet_in          => data_byte,
        Write_bit_DONE    => s_write_done,
        start_write_octet => start_write,
        bit_to_write      => s_data_bit,
        start_write_bit   => s_enable_write,
        Write_octet_DONE  => byte_done
    );

end Behavioral;
