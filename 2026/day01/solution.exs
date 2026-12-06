defmodule Day01 do
  def part1(input), do: product_of_ranked_ids(input, 3)
  def part2(input), do: product_of_ranked_ids(input, -3)

  defp product_of_ranked_ids(input, count) do
    ids = input |> String.split() |> Enum.map(&String.to_integer/1)
    frequencies = Enum.frequencies(ids)

    ids
    |> Enum.uniq()
    |> Enum.sort_by(&Map.fetch!(frequencies, &1), :desc)
    |> Enum.take(count)
    |> Enum.product()
  end
end
