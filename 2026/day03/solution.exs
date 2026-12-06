defmodule Day03 do
  def part1(input) do
    trees = trees(input)
    rows = Enum.group_by(trees, &elem(&1, 0), &elem(&1, 1))

    for {row, cols} <- rows, left <- cols, right <- cols, right > left, reduce: 0 do
      total ->
        bottom = row + right - left

        if MapSet.member?(trees, {bottom, left}) and MapSet.member?(trees, {bottom, right}) do
          total + 1
        else
          total
        end
    end
  end

  def part2(input) do
    trees = trees(input)
    points = MapSet.to_list(trees)

    for {row, col} <- points,
        {right_row, right_col} <- points,
        right_row >= row and right_col > col,
        reduce: 0 do
      total ->
        across = right_col - col
        down = right_row - row
        bottom = {right_row + across, right_col - down}
        left = {row + across, col - down}

        if MapSet.member?(trees, bottom) and MapSet.member?(trees, left) do
          total + 1
        else
          total
        end
    end
  end

  defp trees(input) do
    rows = input |> String.trim_trailing() |> String.split(~r/\R/) |> Enum.with_index()

    for {line, row} <- rows,
        {?#, col} <- line |> :binary.bin_to_list() |> Enum.with_index(),
        into: MapSet.new() do
      {row, col}
    end
  end
end
