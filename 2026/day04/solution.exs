defmodule Day04 do
  def part1(input), do: input |> String.split() |> Enum.map(&shortest_period/1) |> Enum.sum()

  def part2(input), do: input |> String.split() |> Enum.join() |> shortest_period()

  defp shortest_period(""), do: 0

  defp shortest_period(barcode) do
    known =
      barcode
      |> :binary.bin_to_list()
      |> Enum.with_index()
      |> Enum.reject(fn {color, _index} -> color == ?? end)

    Enum.find(1..byte_size(barcode), &compatible?(known, &1))
  end

  defp compatible?(known, period) do
    result =
      Enum.reduce_while(known, %{}, fn {color, index}, instructions ->
        slot = rem(index, period)

        case instructions do
          %{^slot => ^color} -> {:cont, instructions}
          %{^slot => _other} -> {:halt, :conflict}
          %{} -> {:cont, Map.put(instructions, slot, color)}
        end
      end)

    result != :conflict
  end
end
