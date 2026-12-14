defmodule Day09 do
  @directions [{-1, 0}, {0, 1}, {1, 0}, {0, -1}]

  @shapes %{
    "|" => [0, 2],
    "-" => [1, 3],
    "F" => [1, 2],
    "7" => [2, 3],
    "L" => [0, 1],
    "J" => [0, 3]
  }

  @costs %{
    "|" => 2,
    "-" => 3,
    "F" => 5,
    "7" => 7,
    "L" => 11,
    "J" => 13
  }

  def part1(input) do
    input
    |> parse()
    |> repair()
    |> print_time()
  end

  def part2(input) do
    cells = input |> parse() |> circuit_cells()
    ends = Map.new(cells, fn {point, _} -> {point, point} end)

    case complete_circuit(propagate({{cells, ends, 0}, Map.keys(cells)})) do
      :conflict ->
        raise ArgumentError, "the traces cannot form a single circuit"

      {cells, _ends, _edges} ->
        shapes = Map.new(@shapes, fn {shape, directions} -> {directions, shape} end)

        cells
        |> Map.new(fn {point, {links, _}} ->
          directions =
            for {direction, index} <- Enum.with_index(@directions),
                step(point, direction) in links,
                do: index

          {point, Map.fetch!(shapes, directions)}
        end)
        |> print_time()
    end
  end

  defp circuit_cells(grid) do
    for {point, tile} <- grid, tile != "#", into: %{} do
      choices =
        for index <- Map.get(@shapes, tile, 0..3),
            other = step(point, Enum.at(@directions, index)),
            neighbor = Map.get(grid, other),
            neighbor == "." or rem(index + 2, 4) in Map.get(@shapes, neighbor, []),
            do: other

      {point, {[], choices}}
    end
  end

  defp complete_circuit(:conflict), do: :conflict

  defp complete_circuit({cells, _ends, edges} = state) when edges == map_size(cells), do: state

  defp complete_circuit({cells, _ends, _edges} = state) do
    {point, {_, [neighbor | _]}} =
      cells
      |> Enum.reject(fn {_point, {_, choices}} -> choices == [] end)
      |> Enum.min_by(fn {_point, {_, choices}} -> length(choices) end)

    case complete_circuit(propagate(decide(state, point, neighbor, true, []))) do
      :conflict -> complete_circuit(propagate(decide(state, point, neighbor, false, [])))
      solution -> solution
    end
  end

  defp propagate(:conflict), do: :conflict
  defp propagate({state, []}), do: state

  defp propagate({{cells, _ends, _edges} = state, [point | pending]}) do
    {links, choices} = Map.fetch!(cells, point)
    need = 2 - length(links)
    available = length(choices)

    cond do
      need < 0 or need > available ->
        :conflict

      available > 0 and (need == 0 or need == available) ->
        [neighbor | _] = choices
        propagate(decide(state, point, neighbor, need > 0, pending))

      true ->
        propagate({state, pending})
    end
  end

  defp decide({cells, ends, edges}, point, neighbor, false, pending) do
    cells = update_edge(cells, point, neighbor, false)
    {{cells, ends, edges}, [point, neighbor | pending]}
  end

  defp decide({cells, ends, edges}, point, neighbor, true, pending) do
    first = Map.fetch!(ends, point)
    last = Map.fetch!(ends, neighbor)
    edges = edges + 1

    if first == neighbor and edges < map_size(cells) do
      :conflict
    else
      cells = update_edge(cells, point, neighbor, true)
      ends = ends |> Map.delete(point) |> Map.delete(neighbor)
      pending = [point, neighbor | pending]

      if first == neighbor do
        {{cells, ends, edges}, pending}
      else
        ends = ends |> Map.put(first, last) |> Map.put(last, first)
        {_, choices} = Map.fetch!(cells, first)

        if edges < map_size(cells) - 1 and last in choices do
          decide({cells, ends, edges}, first, last, false, pending)
        else
          {{cells, ends, edges}, pending}
        end
      end
    end
  end

  defp update_edge(cells, from, to, connect?) do
    cells
    |> Map.update!(from, &update_links(&1, to, connect?))
    |> Map.update!(to, &update_links(&1, from, connect?))
  end

  defp update_links({links, choices}, other, connect?) do
    links = if connect?, do: [other | links], else: links
    {links, List.delete(choices, other)}
  end

  defp step({r, c}, {dr, dc}), do: {r + dr, c + dc}

  defp parse(input) do
    for {line, r} <- Enum.with_index(String.split(input, "\n", trim: true)),
        {tile, c} <- Enum.with_index(String.graphemes(String.trim(line))),
        into: %{} do
      {{r, c}, tile}
    end
  end

  defp repair(grid) do
    updated =
      Enum.reduce(grid, grid, fn
        {{r, c}, "."}, acc ->
          case possible_shapes(acc, r, c) do
            [shape] -> Map.put(acc, {r, c}, shape)
            _ -> acc
          end

        _, acc ->
          acc
      end)

    if updated == grid do
      grid
    else
      repair(updated)
    end
  end

  defp possible_shapes(grid, r, c) do
    for {shape, connections} <- @shapes,
        valid?(grid, r, c, connections),
        do: shape
  end

  defp valid?(grid, r, c, connections) do
    @directions
    |> Enum.with_index()
    |> Enum.all?(fn {{dr, dc}, d} ->
      neighbor = Map.get(grid, {r + dr, c + dc}, "#")
      connects = d in connections

      case neighbor do
        "#" ->
          not connects

        "." ->
          true

        shape ->
          opposite = rem(d + 2, 4)
          incoming = opposite in Map.fetch!(@shapes, shape)

          connects == incoming
      end
    end)
  end

  defp print_time(grid) do
    Enum.reduce(grid, 0, fn {{r, c}, tile}, total ->
      total + Map.get(@costs, tile, 0) * (1 + r + 1000 * c)
    end)
  end
end
