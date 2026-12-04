import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/string

pub type Colour {
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
}

fn char_to_int(char: String) -> Int {
  let assert [n] = string.to_utf_codepoints(char)
  string.utf_codepoint_to_int(n)
}

fn do_parse(
  input: String,
  length: Int,
  barcode: List(#(Int, Int)),
  barcodes: List(List(#(Int, Int))),
) -> List(List(#(Int, Int))) {
  case input {
    "r" as colour <> input
    | "o" as colour <> input
    | "y" as colour <> input
    | "g" as colour <> input
    | "b" as colour <> input
    | "v" as colour <> input ->
      do_parse(
        input,
        length + 1,
        [#(length, char_to_int(colour)), ..barcode],
        barcodes,
      )
    "?" <> input -> do_parse(input, length + 1, barcode, barcodes)
    "\n" | "" -> [barcode, ..barcodes] |> list.reverse
    "\n" <> input -> do_parse(input, 0, [], [barcode, ..barcodes])
    _ -> panic as "Unexpected character in input"
  }
}

fn find_min_length(
  barcode: List(#(Int, Int)),
  remaining_barcode: List(#(Int, Int)),
  constraints: Dict(Int, Int),
  length: Int,
) -> Int {
  case remaining_barcode {
    [] -> length
    [#(position, colour), ..remaining_barcode] -> {
      let position_mod = position % length
      case dict.get(constraints, position_mod) {
        Ok(colour_constraint) if colour == colour_constraint ->
          find_min_length(barcode, remaining_barcode, constraints, length)
        Ok(_) -> find_min_length(barcode, barcode, dict.new(), length + 1)
        Error(Nil) -> {
          let constraints = dict.insert(constraints, position_mod, colour)
          find_min_length(barcode, remaining_barcode, constraints, length)
        }
      }
    }
  }
}

fn solve(input: String) -> Int {
  do_parse(input, 0, [], [])
  |> list.map(fn(r) { find_min_length(r, r, dict.new(), 1) })
  |> int.sum
}

pub fn pt_1(input: String) -> Int {
  solve(input)
}

pub fn pt_2(input: String) -> Int {
  string.replace(input, "\n", "") |> solve
}
