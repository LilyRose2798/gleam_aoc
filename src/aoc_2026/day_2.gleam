import gleam/int
import gleam/list
import gleam/result

pub type Input =
  List(Int)

pub type Output =
  Int

pub fn parse(input: String) -> Input {
  do_parse(input, [])
}

fn do_parse(input: String, acc: Input) -> Input {
  case input {
    "r" <> input -> do_parse(input, [6, ..acc])
    "o" <> input -> do_parse(input, [1, ..acc])
    "y" <> input -> do_parse(input, [2, ..acc])
    "g" <> input -> do_parse(input, [3, ..acc])
    "b" <> input -> do_parse(input, [4, ..acc])
    "v" <> input -> do_parse(input, [5, ..acc])
    _ -> list.reverse(acc)
  }
}

pub fn pt_1(input: Input) -> Output {
  list.fold(input, #(0, 0), fn(acc, next) {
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

pub fn pt_2(input: Input) -> Output {
  6
  * list.length(input)
  - {
    list.find_map([1, 2, 3, 4, 5, 6], fn(n) {
      case list.contains(input, n) {
        True -> Ok(6 - n)
        False -> Error(Nil)
      }
    })
    |> result.unwrap(0)
  }
}
