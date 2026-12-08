-------------------------------------------------------------------------------
-- Title      : tb_stack_pop_empty_pkg
-- Project    : stack
-------------------------------------------------------------------------------
-- File       : tb_stack_pop_empty_pkg.vhd
-- Author     : mrosiere
-------------------------------------------------------------------------------
-- Description: Scenario pop_empty of tb_stack, from reset (CYCLIC_PTR and
--              SIM_RANDOM_INIT = true) :
--              DEPTH pops on the empty stack : each one moves the pointer
--              (KCPSM3 RETURN on an empty stack) and pop_data_o, the word
--              below the pointer, is made of '0' and '1' only. Run first in
--              the list, every word read was never written : the initial
--              content of the RAM.
-------------------------------------------------------------------------------
-- Copyright (c) 2026
-------------------------------------------------------------------------------
-- Revisions  :
-- Date        Version  Author   Description
-- 2026-12-08  1.0      mrosiere Created
-------------------------------------------------------------------------------

library ieee;
use     ieee.std_logic_1164.all;

library uvvm_util;
context uvvm_util.uvvm_util_context;

library work;
use     work.tb_stack_bfm_pkg.all;

package tb_stack_pop_empty_pkg is

  -- DEPTH pops on the empty stack : pop_data_o is made of '0' and '1' only
  procedure run
    (constant cfg      : in    cfg_t
    ;constant first    : in    natural      -- Number of the first word pushed
    ;signal   clk      : in    std_logic
    ;signal   din      : out   stack_in_t
    ;signal   dout     : in    stack_out_t
    );

end package tb_stack_pop_empty_pkg;

package body tb_stack_pop_empty_pkg is

  procedure run
    (constant cfg      : in    cfg_t
    ;constant first    : in    natural      -- Number of the first word pushed
    ;signal   clk      : in    std_logic
    ;signal   din      : out   stack_in_t
    ;signal   dout     : in    stack_out_t
    ) is
  begin
    for i in 1 to cfg.depth loop
      wait until falling_edge(clk);
      din.pop_ack <= '1';
      wait for C_CLK_PERIOD/4;
      check_value(not is_x(dout.pop_data), ERROR, "pop " & to_string(i) & " on the empty stack : pop_data_o = " & to_string(dout.pop_data, BIN, KEEP_LEADING_0) & " defined", C_TB_SCOPE);
      wait until rising_edge(clk);
    end loop;
    idle(clk, din);
  end procedure;

end package body tb_stack_pop_empty_pkg;
