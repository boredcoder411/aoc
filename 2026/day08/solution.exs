defmodule Day08 do
  @part2_offset 100_000_000_000_000

  def part1(input), do: password(input, 0)
  def part2(input), do: password(input, @part2_offset)

  defp password(input, offset) do
    data =
      input
      |> String.split("\n", trim: true)
      |> Map.new(fn line ->
        [key, value] = String.trim(line) |> String.split(": ", parts: 2)
        {key, value}
      end)

    seed = data["Seed"]
    start = String.to_integer(data["Password start"]) + offset
    length = String.to_integer(data["Password length"])

    (start - 1)..(start + length - 2)//1
    |> Enum.map_join(&char_at(seed, &1))
  end

  defp char_at(seed, pos) do
    seed_length = byte_size(seed)
    step = find_step(seed_length, pos, 0, 1)
    index = unwind(pos, step, seed_length)

    binary_part(seed, index, 1)
  end

  defp find_step(seed_length, pos, low, high) do
    if seed_length + div(high * (high + 1), 2) > pos do
      binary_search_step(seed_length, pos, low, high)
    else
      find_step(seed_length, pos, high, high * 2)
    end
  end

  defp binary_search_step(_seed_length, _pos, low, high) when high - low <= 1,
    do: high

  defp binary_search_step(seed_length, pos, low, high) do
    mid = div(low + high, 2)

    if seed_length + div(mid * (mid + 1), 2) > pos do
      binary_search_step(seed_length, pos, low, mid)
    else
      binary_search_step(seed_length, pos, mid, high)
    end
  end

  defp unwind(pos, 0, _seed_length), do: pos

  defp unwind(pos, step, seed_length) do
    previous_length = seed_length + div((step - 1) * step, 2)

    pos =
      if pos >= previous_length do
        2 * step - 2 - (pos - previous_length)
      else
        pos
      end

    unwind(pos, step - 1, seed_length)
  end
end
