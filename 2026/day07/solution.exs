defmodule Day07 do
  @zero {0, 1}
  @one {1, 1}
  @origin {@zero, @zero}

  def part1(input) do
    spots = input |> instruction_lines() |> Map.new(&parse_instruction/1)
    {x, y} = locate("SHOVEL", spots)
    "#{x},#{y}"
  end

  def part2(input) do
    {x, y} = input |> resolve() |> Map.fetch!("X")
    "#{format_coordinate(x)},#{format_coordinate(y)}"
  end

  def resolve(input) do
    rules =
      input
      |> instruction_lines()
      |> Enum.reduce(%{}, &compile_instruction/2)

    {resolved, _rules} =
      Enum.reduce(Map.keys(rules), {%{}, rules}, fn name, {resolved, rules} ->
        {terms, point, rules} = expand(%{name => @one}, @origin, rules)
        resolved = if map_size(terms) == 0, do: Map.put(resolved, name, point), else: resolved
        {resolved, rules}
      end)

    resolved
  end

  defp instruction_lines(input), do: String.split(input, ~r/\R/, trim: true)

  defp locate(name, spots) do
    case Map.fetch!(spots, name) do
      {:at, point} ->
        point

      {:between, left, right} ->
        {ax, ay} = locate(left, spots)
        {bx, by} = locate(right, spots)
        {Integer.floor_div(ax + bx, 2), Integer.floor_div(ay + by, 2)}

      {:offset, {dx, dy}, reference} ->
        {x, y} = locate(reference, spots)
        {x + dx, y + dy}
    end
  end

  defp compile_instruction(line, rules) do
    {terms, {x, y}} = line |> parse_instruction() |> equation()
    {terms, {dx, dy}, rules} = expand(terms, @origin, rules)
    point = {add(x, negate(dx)), add(y, negate(dy))}

    case {map_size(terms), point} do
      {0, @origin} ->
        rules

      {0, _point} ->
        raise ArgumentError, "Contradiction: #{line}"

      _ ->
        # Choosing the first name keeps each rule dependent only on later names.
        name = terms |> Map.keys() |> Enum.min()
        {coefficient, remaining} = Map.pop!(terms, name)

        dependencies =
          Map.new(remaining, fn {dependency, value} ->
            {dependency, divide(negate(value), coefficient)}
          end)

        {x, y} = point
        Map.put(rules, name, {dependencies, {divide(x, coefficient), divide(y, coefficient)}})
    end
  end

  defp parse_instruction(line) do
    case String.split(line) do
      [name, "is", "at", point] ->
        {name, {:at, coordinates(point)}}

      [name, "is", "between", left, "and", right] ->
        {name, {:between, left, right}}

      [name, "is", offset, "from", reference] ->
        {name, {:offset, coordinates(offset), reference}}
    end
  end

  defp equation({name, {:at, {x, y}}}), do: {%{name => @one}, {{x, 1}, {y, 1}}}

  defp equation({name, {:between, left, right}}) do
    terms = %{name => @one} |> add_term(left, {-1, 2}) |> add_term(right, {-1, 2})
    {terms, @origin}
  end

  defp equation({name, {:offset, {dx, dy}, reference}}) do
    {%{name => @one} |> add_term(reference, {-1, 1}), {{dx, 1}, {dy, 1}}}
  end

  defp coordinates(point) do
    [x, y] = String.split(point, ",")
    {String.to_integer(x), String.to_integer(y)}
  end

  defp expand(terms, point, rules) do
    Enum.reduce(terms, {%{}, point, rules}, fn {name, coefficient}, {result, {x, y}, rules} ->
      case Map.fetch(rules, name) do
        {:ok, {dependencies, offset}} ->
          {expanded, {dx, dy} = offset, rules} = expand(dependencies, offset, rules)
          rules = Map.put(rules, name, {expanded, offset})

          result =
            Enum.reduce(expanded, result, fn {dependency, value}, result ->
              add_term(result, dependency, multiply(coefficient, value))
            end)

          point = {add(x, multiply(coefficient, dx)), add(y, multiply(coefficient, dy))}
          {result, point, rules}

        :error ->
          {add_term(result, name, coefficient), {x, y}, rules}
      end
    end)
  end

  defp add_term(terms, name, coefficient) do
    case add(Map.get(terms, name, @zero), coefficient) do
      @zero -> Map.delete(terms, name)
      total -> Map.put(terms, name, total)
    end
  end

  defp add({a, b}, {c, d}), do: fraction(a * d + b * c, b * d)
  defp negate({numerator, denominator}), do: {-numerator, denominator}
  defp multiply({a, b}, {c, d}), do: fraction(a * c, b * d)
  defp divide({a, b}, {c, d}), do: fraction(a * d, b * c)

  defp fraction(numerator, denominator) do
    sign = if denominator < 0, do: -1, else: 1
    divisor = sign * Integer.gcd(numerator, denominator)
    {div(numerator, divisor), div(denominator, divisor)}
  end

  defp format_coordinate({numerator, 1}), do: Integer.to_string(numerator)
  defp format_coordinate({numerator, denominator}), do: "#{numerator}/#{denominator}"
end
