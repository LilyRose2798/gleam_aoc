import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/string

type Colour {
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
}

fn do_parse(
  input: String,
  position: Int,
  barcode: List(#(Int, Colour)),
  barcodes: List(List(#(Int, Colour))),
) -> List(List(#(Int, Colour))) {
  case input {
    "r" <> input ->
      do_parse(input, position + 1, [#(position, Red), ..barcode], barcodes)
    "o" <> input ->
      do_parse(input, position + 1, [#(position, Orange), ..barcode], barcodes)
    "y" <> input ->
      do_parse(input, position + 1, [#(position, Yellow), ..barcode], barcodes)
    "g" <> input ->
      do_parse(input, position + 1, [#(position, Green), ..barcode], barcodes)
    "b" <> input ->
      do_parse(input, position + 1, [#(position, Blue), ..barcode], barcodes)
    "v" <> input ->
      do_parse(input, position + 1, [#(position, Violet), ..barcode], barcodes)
    "?" <> input -> do_parse(input, position + 1, barcode, barcodes)
    "\n" | "" -> [barcode, ..barcodes] |> list.reverse
    "\n" <> input -> do_parse(input, 0, [], [barcode, ..barcodes])
    _ -> panic as "Unexpected character in input"
  }
}

fn find_min_length(
  barcode: List(#(Int, Colour)),
  remaining_barcode: List(#(Int, Colour)),
  constraints: Dict(Int, Colour),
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
  |> list.map(fn(barcode) { find_min_length(barcode, barcode, dict.new(), 1) })
  |> int.sum
}

pub fn pt_1(input: String) -> Int {
  solve(input)
}

pub fn pt_2(input: String) -> Int {
  string.replace(input, "\n", "") |> solve
}
