defmodule Day10 do
  import Bitwise

  @directions [{-1, 0}, {1, 0}, {0, -1}, {0, 1}]

  def part1(input) do
    input
    |> regions()
    |> Enum.map(&minimum_moves/1)
    |> Enum.product()
  end

  def part2(input) do
    input
    |> regions()
    |> Enum.map(&minimum_broadcasts/1)
    |> Enum.product()
  end

  defp regions(input) do
    input |> String.trim() |> String.split(~r/\R\s*\R/, trim: true) |> Enum.map(&parse/1)
  end

  defp parse(region) do
    tiles =
      for {line, row} <- region |> String.split(~r/\R/) |> Enum.with_index(),
          {tile, col} <- line |> :binary.bin_to_list() |> Enum.with_index(),
          tile != ?#,
          into: %{} do
        {{row, col}, tile}
      end

    robots = for {position, ?@} <- tiles, do: position
    shelters = for {position, ?S} <- tiles, do: position
    {MapSet.new(Map.keys(tiles)), Enum.sort(robots), Enum.sort(shelters)}
  end

  defp minimum_moves({paths, robots, shelters}) do
    robots
    |> Enum.reduce(%{0 => 0}, fn robot, costs ->
      distances = distances(paths, robot)

      choices =
        for {shelter, i} <- Enum.with_index(shelters),
            steps = Map.get(distances, shelter),
            steps != nil,
            do: {1 <<< i, steps}

      for {used, cost} <- costs, {bit, steps} <- choices, (used &&& bit) == 0, reduce: %{} do
        next ->
          total = cost + steps
          Map.update(next, used ||| bit, total, &min(&1, total))
      end
    end)
    |> Map.values()
    |> Enum.min()
  end

  defp distances(paths, from), do: distances(paths, :queue.in(from, :queue.new()), %{from => 0})

  defp distances(paths, queue, seen) do
    case :queue.out(queue) do
      {:empty, _} ->
        seen

      {{:value, {r, c} = pos}, queue} ->
        steps = Map.fetch!(seen, pos) + 1

        {queue, seen} =
          Enum.reduce(@directions, {queue, seen}, fn {dr, dc}, {queue, seen} ->
            neighbor = {r + dr, c + dc}

            if MapSet.member?(paths, neighbor) and not Map.has_key?(seen, neighbor) do
              {:queue.in(neighbor, queue), Map.put(seen, neighbor, steps)}
            else
              {queue, seen}
            end
          end)

        distances(paths, queue, seen)
    end
  end

  defp minimum_broadcasts({paths, robots, shelters}) do
    areas = Enum.map(robots, &distances(paths, &1))

    if Enum.all?(areas, fn area ->
         Enum.count(robots, &Map.has_key?(area, &1)) == 1 and
           Enum.count(shelters, &Map.has_key?(area, &1)) == 1
       end) do
      robots
      |> Enum.zip(areas)
      |> Enum.map(fn {robot, area} ->
        goal = Enum.find(shelters, &Map.has_key?(area, &1))
        profile(Map.keys(area), robot, goal)
      end)
      |> Enum.uniq()
      |> broadcast()
    else
      start = MapSet.new(robots)

      shared_search(
        paths,
        MapSet.new(shelters),
        :queue.in({start, 0}, :queue.new()),
        MapSet.new([start])
      )
    end
  end

  defp profile(tiles, robot, goal) do
    ordered = Enum.sort(tiles)
    ids = ordered |> Enum.with_index() |> Map.new()

    moves =
      ordered
      |> Enum.with_index()
      |> Enum.map(fn {{r, c}, position} ->
        @directions
        |> Enum.map(fn {dr, dc} -> Map.get(ids, {r + dr, c + dc}, position) end)
        |> List.to_tuple()
      end)
      |> List.to_tuple()

    reverse =
      for from <- 0..(tuple_size(moves) - 1), direction <- 0..3, reduce: %{} do
        incoming ->
          to = moves |> elem(from) |> elem(direction)
          Map.update(incoming, {to, direction}, [from], &[from | &1])
      end

    reverse =
      0..(tuple_size(moves) - 1)
      |> Enum.map(fn to ->
        0..3 |> Enum.map(&Map.get(reverse, {to, &1}, [])) |> List.to_tuple()
      end)
      |> List.to_tuple()

    {moves, reverse, Map.fetch!(ids, robot), Map.fetch!(ids, goal)}
  end

  defp broadcast([]), do: 0
  defp broadcast([robot]), do: broadcast([robot, robot])

  defp broadcast([{_, left, start_left, goal_left}, {_, right, start_right, goal_right}]) do
    start = start_left * tuple_size(right) + start_right
    distances = pair_distances(left, right, goal_left, goal_right, start)
    Map.fetch!(distances, start)
  end

  defp broadcast(profiles) do
    indexed = Enum.with_index(profiles)

    pairs =
      for {{_, left, _, goal_left}, i} <- indexed,
          {{_, right, _, goal_right}, j} <- indexed,
          i < j do
        {i, j, tuple_size(right), pair_distances(left, right, goal_left, goal_right, nil)}
      end

    start = profiles |> Enum.map(&elem(&1, 2)) |> List.to_tuple()
    goal = profiles |> Enum.map(&elem(&1, 3)) |> List.to_tuple()
    movers = Enum.map(indexed, fn {{moves, _, _, _}, i} -> {moves, i} end)
    queue = :gb_sets.singleton({lower_bound(start, pairs), 0, start})
    broadcast_search(movers, pairs, goal, queue, %{start => 0})
  end

  defp pair_distances(left, right, goal_left, goal_right, stop) do
    width = tuple_size(right)
    goal = goal_left * width + goal_right
    pair_search(left, right, width, stop, :queue.in(goal, :queue.new()), %{goal => 0})
  end

  defp pair_search(left, right, width, stop, queue, seen) do
    case :queue.out(queue) do
      {:empty, _} ->
        seen

      {{:value, key}, _} when key == stop ->
        seen

      {{:value, key}, queue} ->
        a = elem(left, div(key, width))
        b = elem(right, rem(key, width))
        steps = Map.fetch!(seen, key) + 1

        {queue, seen} =
          for d <- 0..3, p <- elem(a, d), q <- elem(b, d), reduce: {queue, seen} do
            {queue, seen} ->
              previous = p * width + q

              if Map.has_key?(seen, previous) do
                {queue, seen}
              else
                {:queue.in(previous, queue), Map.put(seen, previous, steps)}
              end
          end

        pair_search(left, right, width, stop, queue, seen)
    end
  end

  defp lower_bound(state, pairs) do
    Enum.reduce_while(pairs, 0, fn {i, j, width, distances}, bound ->
      key = elem(state, i) * width + elem(state, j)

      case Map.fetch(distances, key) do
        {:ok, steps} -> {:cont, max(bound, steps)}
        :error -> {:halt, :unreachable}
      end
    end)
  end

  defp broadcast_search(movers, pairs, goal, queue, seen) do
    if :gb_sets.is_empty(queue),
      do: raise(ArgumentError, "no broadcast plan reaches all shelters")

    {{_priority, depth, state}, queue} = :gb_sets.take_smallest(queue)
    steps = -depth

    cond do
      state == goal ->
        steps

      steps != Map.fetch!(seen, state) ->
        broadcast_search(movers, pairs, goal, queue, seen)

      true ->
        {queue, seen} =
          Enum.reduce(0..3, {queue, seen}, fn direction, {queue, seen} ->
            next =
              movers
              |> Enum.map(fn {moves, index} ->
                moves |> elem(elem(state, index)) |> elem(direction)
              end)
              |> List.to_tuple()

            add_state(next, steps + 1, pairs, queue, seen)
          end)

        broadcast_search(movers, pairs, goal, queue, seen)
    end
  end

  defp add_state(state, steps, pairs, queue, seen) do
    case Map.fetch(seen, state) do
      {:ok, previous} when previous <= steps ->
        {queue, seen}

      _ ->
        case lower_bound(state, pairs) do
          :unreachable ->
            {queue, seen}

          bound ->
            {:gb_sets.add({steps + bound, -steps, state}, queue), Map.put(seen, state, steps)}
        end
    end
  end

  defp shared_search(paths, shelters, queue, seen) do
    case :queue.out(queue) do
      {:empty, _} ->
        raise ArgumentError, "no broadcast plan reaches all shelters"

      {{:value, {robots, steps}}, queue} ->
        if MapSet.subset?(robots, shelters) do
          steps
        else
          {queue, seen} =
            Enum.reduce(@directions, {queue, seen}, fn direction, {queue, seen} ->
              next = shared_move(robots, paths, direction)

              if MapSet.member?(seen, next) do
                {queue, seen}
              else
                {:queue.in({next, steps + 1}, queue), MapSet.put(seen, next)}
              end
            end)

          shared_search(paths, shelters, queue, seen)
        end
    end
  end

  defp shared_move(robots, paths, {dr, dc}) do
    robots
    |> Enum.sort_by(fn {r, c} -> r * dr + c * dc end, :desc)
    |> Enum.reduce(robots, fn {r, c} = point, occupied ->
      next = {r + dr, c + dc}

      if MapSet.member?(paths, next) and not MapSet.member?(occupied, next) do
        occupied |> MapSet.delete(point) |> MapSet.put(next)
      else
        occupied
      end
    end)
  end
end
