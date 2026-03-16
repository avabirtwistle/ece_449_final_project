library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- ============================================================
-- IF/ID Pipeline Register
-- Sits between Instruction Fetch and Instruction Decode stages.
-- Captures the raw 16-bit instruction from memory and the
-- incremented PC (PC + 2) on every rising clock edge.
--
-- Contents latched:
--   instruction  : full 16-bit instruction word from memory
--   pc_plus2     : PC + 2, forwarded for branch target calc
--
-- The Decode stage will crack the instruction into:
--   bits 15:9  -> opcode   (sent to Controller)
--   bits  8:6  -> ra       (destination register index)
--   bits  5:3  -> rb       (source register index 1)
--   bits  2:0  -> rc       (source register index 2 / imm LSBs)
-- ============================================================

entity IF_ID is
    port(
        clk         : in  std_logic;
        reset       : in  std_logic;

        -- Inputs from Fetch stage
        in_instr    : in  std_logic_vector(15 downto 0); -- raw instruction from memory
        in_pc_plus2 : in  std_logic_vector(15 downto 0); -- PC + 2

        -- Outputs to Decode stage
        out_instr    : out std_logic_vector(15 downto 0);
        out_pc_plus2 : out std_logic_vector(15 downto 0)
    );
end IF_ID;

architecture behavioral of IF_ID is
begin

    process(clk, reset)
    begin
        if reset = '1' then
            -- Flush register to NOP state on reset
            out_instr    <= (others => '0');
            out_pc_plus2 <= (others => '0');

        elsif rising_edge(clk) then
            -- Latch fetch stage outputs into decode stage inputs
            out_instr    <= in_instr;
            out_pc_plus2 <= in_pc_plus2;
        end if;
    end process;

end behavioral;
