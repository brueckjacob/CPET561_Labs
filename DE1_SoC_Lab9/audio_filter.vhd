library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity audio_filter is
Port (
  clk, reset_n    : in  std_logic;
  write           : in  std_logic;
  address         : in  std_logic;
  writedata       : in  std_logic_vector(15 downto 0);
  readdata        : out std_logic_vector(15 downto 0)
  );
end audio_filter;

architecture arch of audio_filter is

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
  
  --Table coefficients scaled by 2^15
  constant LP : coef_array := (82, 187, 482, 1032, 1819, 2733, 3601, 4224, 4450,
                              4224, 3601, 2733, 1819, 1032, 482, 187, 82);
  constant HP : coef_array := (62, -102, -354, 0, 1334, 1458, -2644, -9545, 19602,
                              -9545, -2644, 1458, 1334, 0, -354, -102, 62);
  
  signal samples    : reg_array := (others => (others => '0'));
  signal taps       : tap_array;
  signal mult_full  : full_array;
  signal mult_out   : tap_array;
  signal result     : signed(15 downto 0) := (others => '0');
  signal hp_sel     : std_logic := '0';
  signal coefs      : coef_array;
  
begin

  coefs <= HP when hp_sel = '1' else LP;

  --Multiplier inputs
  taps(0) <= writedata;
  gen_taps : for i in 1 to 16 generate
    taps(i) <= samples(i-1);
  end generate;
  
  --17 multipliers
  gen_mult : for i in 0 to 16 generate
    mult_i : multiplier
      port map(
        dataa   => taps(i),
        datab   => std_logic_vector(to_signed(coefs(i), 16)),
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
      hp_sel  <= '0';
      
    elsif rising_edge(clk) then
      if write = '1' then
        if address = '0' then
          samples(0) <= writedata;
          for i in 1 to 15 loop
            samples(i) <= samples(i-1);
          end loop;
        
          sum := (others => '0');
          for i in 0 to 16 loop
            sum := sum + signed(mult_out(i));
          end loop;
          result <= sum;
          else
            hp_sel <= writedata(0);
        end if;
      end if;
    end if;
  end process;
  
  readdata <= std_logic_vector(result);
  
end arch;