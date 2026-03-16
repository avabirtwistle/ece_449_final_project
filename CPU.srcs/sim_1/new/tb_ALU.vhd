library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_ALU is
end tb_ALU;

architecture sim of tb_ALU is
    signal a           : std_logic_vector(15 downto 0) := (others => '0');
    signal b           : std_logic_vector(15 downto 0) := (others => '0');
    signal result      : std_logic_vector(15 downto 0);
    signal control_sel : std_logic_vector(2 downto 0) := (others => '0');
    signal Carry       : std_logic;
    signal Zero        : std_logic;
    signal Negative    : std_logic;
begin

    DUT : entity work.Alu
        port map (
            a           => a,
            b           => b,
            result      => result,
            control_sel => control_sel,
            Carry       => Carry,
            Zero        => Zero,
            Negative    => Negative
        );

    stim_proc : process
    begin
        -- NOP
        a <= x"1234"; b <= x"5678"; control_sel <= "000";
        wait for 20 ns;
        assert result = x"0000" severity error;
        assert Zero = '1' severity error;
        assert Negative = '0' severity error;

        -- ADD
        a <= x"0003"; b <= x"0004"; control_sel <= "001";
        wait for 20 ns;
        assert result = x"0007" severity error;
        assert Zero = '0' severity error;
        assert Negative = '0' severity error;

        -- SUB
        a <= x"0003"; b <= x"0005"; control_sel <= "010";
        wait for 20 ns;
        assert result = x"FFFE" severity error;
        assert Negative = '1' severity error;

        -- MUL
        a <= x"0003"; b <= x"0004"; control_sel <= "011";
        wait for 20 ns;
        assert result = x"000C" severity error;

        -- NAND
        a <= x"FFFF"; b <= x"0F0F"; control_sel <= "100";
        wait for 20 ns;
        assert result = x"F0F0" severity error;

        -- SHL by 2
        a <= x"0003"; b <= x"0002"; control_sel <= "101";
        wait for 20 ns;
        assert result = x"000C" severity error;

        -- SHR by 2
        a <= x"0008"; b <= x"0002"; control_sel <= "110";
        wait for 20 ns;
        assert result = x"0002" severity error;

        -- TEST zero
        a <= x"0000"; b <= x"0000"; control_sel <= "111";
        wait for 20 ns;
        assert Zero = '1' severity error;
        assert Negative = '0' severity error;

        -- TEST negative
        a <= x"8000"; b <= x"0000"; control_sel <= "111";
        wait for 20 ns;
        assert Zero = '0' severity error;
        assert Negative = '1' severity error;

        report "tb_ALU completed successfully" severity note;
        wait;
    end process;

end sim;