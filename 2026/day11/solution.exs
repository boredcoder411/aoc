defmodule Day11 do
  def part1(input) do
    input
    |> program()
    |> Enum.reduce(2026, fn {sign, offset, condition}, acc ->
      if passes?(acc, condition), do: sign * acc + offset, else: acc
    end)
  end

  def part2(input) do
    input
    |> program()
    |> Enum.reverse()
    |> Enum.reduce([{2026, 2026}], fn instruction, ranges ->
      ranges
      |> Enum.flat_map(&preimages(&1, instruction))
      |> Enum.filter(fn {low, high} -> low <= high end)
      |> Enum.sort()
      |> Enum.reduce([], &merge_range/2)
    end)
    |> Enum.sum_by(fn {low, high} -> high - low + 1 end)
  end

  defp preimages({low, high}, {sign, offset, condition}) do
    {first, last} =
      if sign == 1, do: {low - offset, high - offset}, else: {offset - high, offset - low}

    case condition do
      :always -> [{first, last}]
      {:lt, limit} -> [{first, min(last, limit - 1)}, {max(low, limit), high}]
      {:gt, limit} -> [{max(first, limit + 1), last}, {low, min(high, limit)}]
    end
  end

  defp merge_range({low, high}, [{first, last} | rest]) when low <= last + 1,
    do: [{first, max(last, high)} | rest]

  defp merge_range(range, merged), do: [range | merged]

  defp program(input), do: input |> String.split(~r/\R/, trim: true) |> Enum.map(&instruction/1)

  defp instruction(line) do
    ["acc", "=" | tokens] = String.split(line)

    case tokens do
      ["acc", "+", offset | condition] -> {1, String.to_integer(offset), condition(condition)}
      [offset, "-", "acc" | condition] -> {-1, String.to_integer(offset), condition(condition)}
    end
  end

  defp condition([]), do: :always
  defp condition(["if", "acc", "<", limit]), do: {:lt, String.to_integer(limit)}
  defp condition(["if", "acc", ">", limit]), do: {:gt, String.to_integer(limit)}

  defp passes?(_, :always), do: true
  defp passes?(acc, {:lt, limit}), do: acc < limit
  defp passes?(acc, {:gt, limit}), do: acc > limit
end
