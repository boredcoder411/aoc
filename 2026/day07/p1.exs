Code.require_file("solution.exs", __DIR__)

__DIR__
|> Path.join("input.txt")
|> File.read!()
|> Day07.part1()
|> IO.puts()
