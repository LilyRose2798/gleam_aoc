import aoc/utils
import gleam/dict
import gleam/int
import gleam/list
import gleam/option
import gleam/pair

pub fn parse(input: String) -> List(Int) {
  utils.parsed_lines(input, utils.unsafe_int_parse)
}

fn solve(input: List(Int), top: Bool) -> Int {
  list.fold(input, dict.new(), fn(acc, x) {
    dict.upsert(acc, x, fn(n) { option.unwrap(n, 0) + 1 })
  })
  |> dict.to_list
  |> list.sort(fn(p, q) {
    case top {
      True -> int.compare(q.1, p.1)
      False -> int.compare(p.1, q.1)
    }
  })
  |> list.take(3)
  |> list.map(pair.first)
  |> int.product
}

pub fn pt_1(input: List(Int)) {
  solve(input, True)
}

pub fn pt_2(input: List(Int)) -> Int {
  solve(input, False)
}
