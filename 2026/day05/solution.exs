defmodule Day05 do
  def part1(input) do
    buttons = buttons(input)
    start = MapSet.new([0])

    {_current, seen} =
      Enum.reduce(1..3, {start, start}, fn _, {current, seen} ->
        next = next_values(current, buttons)
        {next, MapSet.union(seen, next)}
      end)

    Enum.sum(seen)
  end

  def part2(input) do
    start = MapSet.new([0])
    input |> buttons() |> explore(start, start) |> Enum.sum()
  end

  defp buttons(input) do
    for [button] <- Regex.scan(~r/\[([^\]]+)\]/, input, capture: :all_but_first), do: button
  end

  defp explore(buttons, current, seen) do
    next =
      current
      |> next_values(buttons)
      |> MapSet.filter(&(&1 in 0..9999))
      |> MapSet.difference(seen)

    if MapSet.size(next) == 0 do
      seen
    else
      explore(buttons, next, MapSet.union(seen, next))
    end
  end

  defp next_values(current, buttons) do
    for number <- current, button <- buttons, into: MapSet.new(), do: press(number, button)
  end

  defp press(number, "oct"), do: number |> Integer.to_string(8) |> String.to_integer()
  defp press(number, "bksp"), do: div(number, 10)
  defp press(number, "*" <> factor), do: number * String.to_integer(factor)
  defp press(number, "/" <> divisor), do: div(number, String.to_integer(divisor))

  defp press(number, button) do
    digits = Integer.to_string(number)

    case String.split(button, "->", parts: 2) do
      [old, new] -> digits |> String.replace(old, new) |> String.to_integer()
      [suffix] -> String.to_integer(digits <> suffix)
    end
  end
end
