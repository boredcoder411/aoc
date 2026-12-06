defmodule Day02 do
  @position %{?r => 0, ?o => 1, ?y => 2, ?g => 3, ?b => 4, ?v => 5}

  def part1(input), do: input |> colors() |> distance()

  def part2(input) do
    input
    |> colors()
    |> Enum.sort_by(fn color -> Integer.mod(-Map.fetch!(@position, color), 6) end)
    |> distance()
  end

  defp colors(input), do: input |> String.trim() |> :binary.bin_to_list()

  defp distance(colors) do
    {_position, total} =
      Enum.reduce(colors, {0, 0}, fn color, {current, total} ->
        target = Map.fetch!(@position, color)
        gap = Integer.mod(target - current, 6)
        step = if gap == 0, do: 6, else: gap
        {target, total + step}
      end)

    total
  end
end
