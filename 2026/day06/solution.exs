defmodule Day06 do
  @anchors [{1, {47, 30}}, {2, {29, 59}}, {3, {56, 35}}]

  def part1(input), do: input |> parse() |> center()

  def part2(input, anchors \\ @anchors, target \\ 2026) do
    positions = grid_positions(parse(input), [target | Enum.map(anchors, &elem(&1, 0))])
    [{first, destination} | other_anchors] = anchors
    reference = Map.fetch!(positions, first)

    # Swapping axes and changing their signs covers all rotations and reflections.
    [orientation] =
      for swap? <- [false, true],
          sign_x <- [-1, 1],
          sign_y <- [-1, 1],
          orientation = {swap?, sign_x, sign_y},
          Enum.all?(other_anchors, fn {light, expected} ->
            point = Map.fetch!(positions, light)
            orient(point, reference, destination, orientation) == expected
          end) do
        orientation
      end

    {x, y} = orient(Map.fetch!(positions, target), reference, destination, orientation)
    "#{x},#{y}"
  end

  defp parse(input) do
    input
    |> String.split()
    |> Enum.reduce(%{}, fn line, graph ->
      [light | neighbors] =
        line |> String.split(["-", ","]) |> Enum.map(&String.to_integer/1)

      Enum.reduce(neighbors, graph, fn neighbor, graph ->
        graph
        |> connect(light, neighbor)
        |> connect(neighbor, light)
      end)
    end)
  end

  defp connect(graph, from, to) do
    Map.update(graph, from, MapSet.new([to]), &MapSet.put(&1, to))
  end

  defp center(graph) when map_size(graph) == 1 do
    [id] = Map.keys(graph)
    id
  end

  defp center(graph) do
    graph
    |> Map.filter(fn {_light, neighbors} ->
      Enum.count(neighbors, &Map.has_key?(graph, &1)) == 4
    end)
    |> center()
  end

  defp grid_positions(graph, lights) do
    corners = for {light, neighbors} <- graph, MapSet.size(neighbors) == 2, do: light
    [origin | other_corners] = Enum.sort(corners)
    from_origin = distances(graph, origin)
    adjacent = Enum.min_by(other_corners, &Map.fetch!(from_origin, &1))
    width = Map.fetch!(from_origin, adjacent)
    from_adjacent = distances(graph, adjacent)

    Map.new(lights, fn light ->
      # The two distances are x + y and width - x + y.
      origin_distance = Map.fetch!(from_origin, light)
      adjacent_distance = Map.fetch!(from_adjacent, light)
      x = div(origin_distance - adjacent_distance + width, 2)
      {light, {x, origin_distance - x}}
    end)
  end

  defp distances(graph, start) do
    distances(graph, :queue.in(start, :queue.new()), %{start => 0})
  end

  defp distances(graph, queue, seen) do
    case :queue.out(queue) do
      {:empty, _queue} ->
        seen

      {{:value, light}, queue} ->
        steps = Map.fetch!(seen, light) + 1

        {queue, seen} =
          Enum.reduce(Map.fetch!(graph, light), {queue, seen}, fn neighbor, {queue, seen} ->
            if Map.has_key?(seen, neighbor) do
              {queue, seen}
            else
              {:queue.in(neighbor, queue), Map.put(seen, neighbor, steps)}
            end
          end)

        distances(graph, queue, seen)
    end
  end

  defp orient({x, y}, {origin_x, origin_y}, {anchor_x, anchor_y}, {swap?, sign_x, sign_y}) do
    dx = x - origin_x
    dy = y - origin_y
    {dx, dy} = if swap?, do: {dy, dx}, else: {dx, dy}
    {anchor_x + sign_x * dx, anchor_y + sign_y * dy}
  end
end
