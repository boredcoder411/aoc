Code.require_file("solution.exs", __DIR__)

__DIR__
|> Path.join("input.txt")
|> File.read!()
|> Day02.part1()
|> IO.puts()
