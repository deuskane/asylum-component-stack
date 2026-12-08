-------------------------------------------------------------------------------
-- Title      : stack_pkg
-- Project    : stack
-------------------------------------------------------------------------------
-- File       : stack_pkg.vhd
-- Author     : mrosiere
-- Company    : 
-- Created    : 2016-11-11
-- Last update: 2017-03-14
-- Platform   : 
-- Standard   : VHDL'93/02
-------------------------------------------------------------------------------
-- Description: 
-------------------------------------------------------------------------------
-- Copyright (c) 2016 
-------------------------------------------------------------------------------
-- Revisions  :
-- Date        Version  Author  Description
-- 2016-11-11  1.0      mrosiere	Created
-- 2026-12-08  1.1      mrosiere SIM_RANDOM_INIT, component generated
--                               ([COMPONENT_INSERT], root make component)
-------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package stack_pkg is

-- [COMPONENT_INSERT][BEGIN]
component stack is
  -- =====[ Parameters ]==========================
  generic (
     WIDTH           : natural := 32;
     DEPTH           : natural := 4;
     OVERWRITE       : natural := 0;
     CYCLIC_PTR      : boolean := false; -- true : purely cyclic pointer (KCPSM3) :
                                          -- a pop on an empty stack still moves the
                                          -- pointer (requires OVERWRITE /= 0)
     SIM_RANDOM_INIT : boolean := false  -- Simulation only : pseudo-random initial
                                          -- content of the RAM (else 'U', see ram_1r1w)
     );
  -- =====[ Interfaces ]==========================
  port (
    clk_i       : in  std_logic;
    cke_i       : in  std_logic;
    arstn_i      : in  std_logic; -- Asynchronous reset, active low
    srst_i       : in  std_logic := '0'; -- Synchronous reset, active high (priority over cke_i)
    -- stack push
    push_val_i  : in  std_logic;
    push_ack_o  : out std_logic;
    push_data_i : in  std_logic_vector(WIDTH -1 downto 0);
    -- stack pop
    pop_val_o   : out std_logic;
    pop_ack_i   : in  std_logic;
    pop_data_o  : out std_logic_vector(WIDTH -1 downto 0));
end component stack;

-- [COMPONENT_INSERT][END]

end package stack_pkg;
