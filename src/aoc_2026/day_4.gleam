import gleam/list

pub type Colour {
  Any
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
}

pub type Input =
  List(List(Colour))

pub type Output =
  Int

pub fn parse(input: String) -> Input {
  do_parse(input, [], [])
}

fn do_parse(
  input: String,
  barcode: List(Colour),
  barcodes: List(List(Colour)),
) -> Input {
  case input {
    "r" <> input -> do_parse(input, [Red, ..barcode], barcodes)
    "o" <> input -> do_parse(input, [Orange, ..barcode], barcodes)
    "y" <> input -> do_parse(input, [Yellow, ..barcode], barcodes)
    "g" <> input -> do_parse(input, [Green, ..barcode], barcodes)
    "b" <> input -> do_parse(input, [Blue, ..barcode], barcodes)
    "v" <> input -> do_parse(input, [Violet, ..barcode], barcodes)
    "?" <> input -> do_parse(input, [Any, ..barcode], barcodes)
    "\n" | "" -> [barcode, ..barcodes]
    "\n" <> input -> do_parse(input, [], [barcode, ..barcodes])
    _ -> panic as "Unexpected character in input"
  }
}

fn has_shift_conflict(left: List(Colour), right: List(Colour)) -> Bool {
  case left, right {
    [a, ..], [b, ..] if a != Any && b != Any && a != b -> True
    [_, ..left], [_, ..right] -> has_shift_conflict(left, right)
    _, _ -> False
  }
}

fn has_period_conflict(
  barcode: List(Colour),
  shifted: List(Colour),
  length: Int,
) -> Bool {
  case shifted {
    [] -> False
    _ ->
      has_shift_conflict(barcode, shifted)
      || has_period_conflict(barcode, list.drop(shifted, length), length)
  }
}

fn search_length(
  barcode: List(Colour),
  shifted: List(Colour),
  length: Int,
) -> Int {
  case shifted {
    [] -> length
    [_, ..next] ->
      case has_period_conflict(barcode, shifted, length) {
        True -> search_length(barcode, next, length + 1)
        False -> length
      }
  }
}

fn find_min_length(barcode: List(Colour)) -> Int {
  search_length(barcode, list.drop(barcode, 1), 1)
}

pub fn pt_1(input: Input) -> Output {
  list.fold(input, 0, fn(acc, b) { acc + find_min_length(b) })
}

pub fn pt_2(input: Input) -> Output {
  find_min_length(list.flatten(input))
}
