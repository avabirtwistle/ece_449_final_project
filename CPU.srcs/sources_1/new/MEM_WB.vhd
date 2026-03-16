library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- ============================================================
-- MEM/WB Pipeline Register
-- Sits between Memory Access and Write Back stages.
-- mem_read and mem_write are DROPPED here - they have already
-- been consumed by the data RAM in the Memory Access stage.
--
-- This is the final pipeline register. After this stage the
-- instruction's lifecycle ends: the result is written back
-- into the Register File (if reg_write = '1').
--
-- Contents latched:
--   alu_result  : ALU result, used when wb_src = '0'
--                 (arithmetic / logic instructions)
--   mem_data    : data read from RAM, used when wb_src = '1'
--                 (LOAD instructions only)
--   dest_reg    : destination register index (ra), finally
--                 presented to the register file write port
--
-- Control signals:
--
--   CONSUMED in Write Back (WB):
--     reg_write  : gates the register file write port
--     wb_src     : mux select between alu_result and mem_data
--
-- Write Back logic (combinational, outside this register):
--   wb_data  <= mem_data    when wb_src = '1' else alu_result
--   wr_index <= dest_reg
--   wr_en    <= reg_write
-- ============================================================

entity MEM_WB is
    port(
        clk         : in  std_logic;
        reset       : in  std_logic;

        -- ── Data inputs from Memory Access stage ───────────
        in_alu_result : in  std_logic_vector(15 downto 0); -- ALU result passed through
        in_mem_data   : in  std_logic_vector(15 downto 0); -- data read from RAM (LOAD)
        in_dest_reg   : in  std_logic_vector(2  downto 0); -- destination register index (ra)
        in_pc_plus2   : in  std_logic_vector(15 downto 0); -- PC+2 (BRL stores this into r7)

        -- ── Write-back control signals (consumed in WB) ────
        in_reg_write  : in  std_logic;                     -- '1' = write to reg file
        in_wb_src     : in  std_logic;                     -- '0'=ALU result, '1'=mem data

        -- ── Data outputs to Write Back stage ───────────────
        out_alu_result : out std_logic_vector(15 downto 0);
        out_mem_data   : out std_logic_vector(15 downto 0);
        out_dest_reg   : out std_logic_vector(2  downto 0);
        out_pc_plus2   : out std_logic_vector(15 downto 0);

        -- ── Write-back control outputs ──────────────────────
        out_reg_write  : out std_logic;
        out_wb_src     : out std_logic
    );
end MEM_WB;

architecture behavioral of MEM_WB is
begin

    process(clk, reset)
    begin
        if reset = '1' then
            -- ── Flush all fields on reset ──────────────────
            out_alu_result <= (others => '0');
            out_mem_data   <= (others => '0');
            out_dest_reg   <= (others => '0');
            out_pc_plus2   <= (others => '0');

            -- Write-back control (deactivated - prevents phantom reg writes)
            out_reg_write  <= '0';
            out_wb_src     <= '0';

        elsif rising_edge(clk) then
            -- ── Latch Memory Access stage outputs ─────────
            -- Data
            out_alu_result <= in_alu_result;
            out_mem_data   <= in_mem_data;
            out_dest_reg   <= in_dest_reg;
            out_pc_plus2   <= in_pc_plus2;

            -- Write-back control (consumed at WB this cycle)
            out_reg_write  <= in_reg_write;
            out_wb_src     <= in_wb_src;
        end if;
    end process;

end behavioral;


-- ============================================================
-- Write Back Stage (combinational companion to MEM_WB)
-- Instantiate this logic in the top-level datapath to connect
-- MEM_WB outputs back to the Register File write port.
--
-- Usage in datapath structural body:
--
--   wb_data  <= mem_wb_mem_data   when mem_wb_wb_src = '1'
--               else mem_wb_alu_result;
--   wb_index <= mem_wb_dest_reg;
--   wb_en    <= mem_wb_reg_write;
--
-- For BRL: dest_reg will be "111" (r7) and alu_result will
-- carry PC+2 as the return address, so no special casing needed
-- as long as the Execute stage routes PC+2 into alu_result
-- when it detects a BRL opcode.
-- ============================================================
