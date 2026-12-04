import gleam/int
import gleam/list
import gleam/result

pub fn parse(input: String) -> List(Int) {
  do_parse(input, [])
}

fn do_parse(input: String, colours: List(Int)) -> List(Int) {
  case input {
    "r" <> input -> do_parse(input, [6, ..colours])
    "o" <> input -> do_parse(input, [1, ..colours])
    "y" <> input -> do_parse(input, [2, ..colours])
    "g" <> input -> do_parse(input, [3, ..colours])
    "b" <> input -> do_parse(input, [4, ..colours])
    "v" <> input -> do_parse(input, [5, ..colours])
    _ -> list.reverse(colours)
  }
}

pub fn pt_1(colours: List(Int)) -> Int {
  list.fold(colours, #(0, 0), fn(acc, next) {
    let #(cur, distance) = acc
    let distance =
      distance
      + case int.modulo(next - cur, 6) {
        Ok(0) -> 6
        Ok(n) -> n
        _ -> panic
      }
    #(next, distance)
  }).1
}

pub fn pt_2(colours: List(Int)) -> Int {
  6
  * list.length(colours)
  - {
    list.find_map([1, 2, 3, 4, 5, 6], fn(n) {
      case list.contains(colours, n) {
        True -> Ok(6 - n)
        False -> Error(Nil)
      }
    })
    |> result.unwrap(0)
  }
}
