library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity high_pass_filter is
Port (
  clk, reset_n    : in  std_logic;
  filter_en       : in  std_logic;
  data_in         : in  std_logic_vector(15 downto 0);
  data_out        : out std_logic_vector(15 downto 0)
  );
end high_pass_filter;

architecture arch of high_pass_filter is

  --LPM_MULT
  component multiplier is
    port(
      dataa   : in  std_logic_vector(15 downto 0);
      datab   : in  std_logic_vector(15 downto 0);
      result  : out std_logic_vector(31 downto 0)
    );
  end component;

  type reg_array    is array (0 to 15) of std_logic_vector(15 downto 0);
  type tap_array    is array (0 to 16) of std_logic_vector(15 downto 0);
  type full_array   is array (0 to 16) of std_logic_vector(31 downto 0);
  type coef_array   is array (0 to 16) of integer;
  
  --Table low pass coefficients scaled by 2^15
  constant S : coef_array := (62, -102, -354, 0, 1334, 1458, -2644, -9545, 19602,
                              -9545, -2644, 1458, 1334, 0, -354, -102, 62);
  
  signal samples    : reg_array := (others => (others => '0'));
  signal taps       : tap_array;
  signal mult_full  : full_array;
  signal mult_out   : tap_array;
  signal result     : signed(15 downto 0) := (others => '0');
  
  
begin

  --Multiplier inputs
  taps(0) <= data_in;
  gen_taps : for i in 1 to 16 generate
    taps(i) <= samples(i-1);
  end generate;
  
  --17 multipliers
  gen_mult : for i in 0 to 16 generate
    mult_i : multiplier
      port map(
        dataa   => taps(i),
        datab   => std_logic_vector(to_signed(S(i), 16)),
        result  => mult_full(i)
      );
    --Drop 15 LSBs and the extra sign bit
    mult_out(i) <= mult_full(i)(30 downto 15);
  end generate;

  --Delay + adder
  process (clk, reset_n)
    variable sum : signed(15 downto 0);
  begin
    if reset_n = '0' then
      samples <= (others => (others => '0'));
      result  <= (others => '0');
      
    elsif rising_edge(clk) then
      if filter_en = '1' then
        samples(0) <= data_in;
        for i in 1 to 15 loop
          samples(i) <= samples(i-1);
        end loop;
        
        sum := (others => '0');
        for i in 0 to 16 loop
          sum := sum + signed(mult_out(i));
        end loop;
        result <= sum;
      end if;
    end if;
  end process;
  
  data_out <= std_logic_vector(result);
  
end arch;