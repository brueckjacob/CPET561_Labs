library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity raminfr_be_tb is
end entity raminfr_be_tb;

architecture tb of raminfr_be_tb is

  signal clk               : std_logic := '0';
  signal reset_n           : std_logic := '0';
  signal writebyteenable_n : std_logic_vector(3 downto 0)  := "1111";
  signal address           : std_logic_vector(11 downto 0) := (others => '0');
  signal writedata         : std_logic_vector(31 downto 0) := (others => '0');
  signal readdata          : std_logic_vector(31 downto 0);

begin

  DUT : entity work.raminfr_be
    port map (
      clk               => clk,
      reset_n           => reset_n,
      writebyteenable_n => writebyteenable_n,
      address           => address,
      writedata         => writedata,
      readdata          => readdata
    );

  clk <= not clk after 10 ns;

  process
    variable errors : integer := 0;

    procedure run_test(be       : std_logic_vector(3 downto 0);
                       expected : std_logic_vector(31 downto 0)) is
    begin
      -- clear RAM
      writebyteenable_n <= "0000";
      writedata         <= x"00000000";
      for i in 0 to 4095 loop
        address <= std_logic_vector(to_unsigned(i, 12));
        wait until rising_edge(clk);
      end loop;

      -- write test data
      writebyteenable_n <= be;
      writedata         <= x"A1B2C3D4";
      for i in 0 to 4095 loop
        address <= std_logic_vector(to_unsigned(i, 12));
        wait until rising_edge(clk);
      end loop;

      -- read and check
      writebyteenable_n <= "1111";
      for i in 0 to 4095 loop
        address <= std_logic_vector(to_unsigned(i, 12));
        wait until rising_edge(clk);
        wait for 1 ns;
        if readdata /= expected then
          errors := errors + 1;
          report "Error at address " & integer'image(i) severity error;
        end if;
      end loop;
    end procedure;

  begin
    reset_n <= '0';
    wait for 50 ns;
    reset_n <= '1';
    wait until rising_edge(clk);

    run_test("1110", x"000000D4");  -- byte 0
    run_test("1101", x"0000C300");  -- byte 1
    run_test("1011", x"00B20000");  -- byte 2
    run_test("0111", x"A1000000");  -- byte 3
    run_test("1100", x"0000C3D4");  -- lower half
    run_test("0011", x"A1B20000");  -- upper half
    run_test("0000", x"A1B2C3D4");  -- word

    if errors = 0 then
      report "ALL TESTS PASSED";
    else
      report "TESTS FAILED: " & integer'image(errors) & " errors" severity error;
    end if;

    wait;
  end process;

end architecture tb;