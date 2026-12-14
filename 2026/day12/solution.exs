defmodule Day12 do
  @directions [{-1, 0}, {1, 0}, {0, -1}, {0, 1}]

  def part1(input, expansions \\ 8) do
    {templates, rooms} = parse(input)

    rooms =
      Enum.reduce(1..expansions//1, rooms, fn _, rooms ->
        Map.new(templates, fn {name, rows} -> {name, rows |> assemble(rooms) |> summarize()} end)
      end)

    {size, graph} = templates |> Map.fetch!(?T) |> assemble(rooms)
    starts = for {{_row, 0} = port, _} <- graph, into: %{}, do: {port, 0}

    graph
    |> distances(starts)
    |> Enum.flat_map(fn
      {{_row, col}, distance} when col == size - 1 -> [distance]
      _ -> []
    end)
    |> Enum.min()
  end

  defp parse(input) do
    input
    |> String.trim()
    |> String.split(~r/\R\s*\R/, trim: true)
    |> Enum.chunk_every(3)
    |> Enum.reduce({%{}, %{}}, fn [header, template, mundane], {templates, rooms} ->
      [name] = Regex.run(~r/^Room "(.)":$/, header, capture: :all_but_first)
      <<name>> = name

      {Map.put(templates, name, grid(template)),
       Map.put(rooms, name, mundane |> grid() |> mundane_room())}
    end)
  end

  defp grid(text), do: text |> String.split(~r/\R/) |> Enum.map(&:binary.bin_to_list/1)

  defp mundane_room(rows) do
    tiles =
      for {row, r} <- Enum.with_index(rows),
          {?., c} <- Enum.with_index(row),
          into: MapSet.new(),
          do: {r, c}

    graph =
      Map.new(tiles, fn tile ->
        exits = for neighbor <- neighbors(tile), neighbor in tiles, into: %{}, do: {neighbor, 1}
        {tile, exits}
      end)

    summarize({length(rows), graph})
  end

  defp assemble(rows, rooms) do
    [{tile_size, _} | _] = Map.values(rooms)

    graph =
      for {row, r} <- Enum.with_index(rows),
          {name, c} <- Enum.with_index(row),
          {_size, ports} = Map.fetch!(rooms, name),
          {port, links} <- ports,
          into: %{} do
        origin = {r * tile_size, c * tile_size}
        {offset(port, origin), Map.new(links, fn {to, cost} -> {offset(to, origin), cost} end)}
      end

    joined =
      Map.new(graph, fn {{r, c} = port, links} ->
        links =
          Enum.reduce(neighbors(port), links, fn {nr, nc} = neighbor, links ->
            crosses =
              div(r, tile_size) != div(nr, tile_size) or div(c, tile_size) != div(nc, tile_size)

            if crosses and Map.has_key?(graph, neighbor),
              do: Map.put(links, neighbor, 1),
              else: links
          end)

        {port, links}
      end)

    {length(rows) * tile_size, joined}
  end

  defp summarize({size, graph}) do
    edge = size - 1
    ports = for {{r, c} = port, _} <- graph, r in [0, edge] or c in [0, edge], do: port

    summary =
      for port <- ports,
          links = graph |> distances(%{port => 0}) |> Map.take(ports) |> Map.delete(port),
          map_size(links) > 0,
          into: %{},
          do: {port, links}

    {size, summary}
  end

  defp distances(graph, starts) do
    queue = :gb_sets.from_list(Enum.map(starts, fn {port, distance} -> {distance, port} end))
    distances(graph, queue, starts)
  end

  defp distances(graph, queue, seen) do
    if :gb_sets.is_empty(queue) do
      seen
    else
      {{distance, port}, queue} = :gb_sets.take_smallest(queue)

      if distance == Map.fetch!(seen, port) do
        {queue, seen} =
          Enum.reduce(Map.fetch!(graph, port), {queue, seen}, fn {neighbor, cost},
                                                                 {queue, seen} ->
            next = distance + cost

            case Map.fetch(seen, neighbor) do
              {:ok, old} when old <= next -> {queue, seen}
              _ -> {:gb_sets.add({next, neighbor}, queue), Map.put(seen, neighbor, next)}
            end
          end)

        distances(graph, queue, seen)
      else
        distances(graph, queue, seen)
      end
    end
  end

  defp neighbors(point), do: Enum.map(@directions, &offset(point, &1))
  defp offset({r, c}, {dr, dc}), do: {r + dr, c + dc}
end
