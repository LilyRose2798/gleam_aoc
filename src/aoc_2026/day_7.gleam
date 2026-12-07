import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/option
import gleam/string
import shellout
import simplifile
import temporary

pub type Coords {
  Coords(x: Int, y: Int)
}

fn parse_coords(coords: String) -> Coords {
  case string.split_once(coords, ",") {
    Ok(#(x, y)) -> {
      let assert Ok(x) = int.parse(x) as { "invalid x coord: \"" <> x <> "\"" }
      let assert Ok(y) = int.parse(y) as { "invalid y coord: \"" <> y <> "\"" }
      Coords(x:, y:)
    }
    _ -> panic as { "invalid coords: \"" <> coords <> "\"" }
  }
}

pub type Instruction {
  At(coords: Coords)
  From(coords: Coords, from: String)
  Between(start: String, end: String)
}

pub fn parse(input: String) -> Dict(String, List(Instruction)) {
  input
  |> string.trim
  |> string.split("\n")
  |> list.fold(dict.new(), fn(instructions, line) {
    case string.split(line, " ") {
      [name, "is", "at", coords] ->
        dict.upsert(instructions, name, fn(is) {
          [At(coords: parse_coords(coords)), ..option.unwrap(is, [])]
        })
      [name, "is", coords, "from", from] ->
        dict.upsert(instructions, name, fn(is) {
          [From(coords: parse_coords(coords), from:), ..option.unwrap(is, [])]
        })
      [name, "is", "between", start, "and", end] ->
        dict.upsert(instructions, name, fn(is) {
          [Between(start:, end:), ..option.unwrap(is, [])]
        })
      _ -> panic as { "invalid input line: \"" <> line <> "\"" }
    }
  })
}

fn resolve_location(
  name: String,
  instructions: Dict(String, List(Instruction)),
) -> Coords {
  let assert Ok([instruction, ..]) = dict.get(instructions, name)
    as { "expected location with name \"" <> name <> "\"" }
  case instruction {
    At(coords:) -> coords
    From(coords:, from:) -> {
      let from = resolve_location(from, instructions)
      Coords(x: from.x + coords.x, y: from.y + coords.y)
    }
    Between(start:, end:) -> {
      let start = resolve_location(start, instructions)
      let end = resolve_location(end, instructions)
      Coords(x: { start.x + end.x } / 2, y: { start.y + end.y } / 2)
    }
  }
}

pub fn pt_1(instructions: Dict(String, List(Instruction))) -> String {
  let Coords(x:, y:) = resolve_location("SHOVEL", instructions)
  int.to_string(x) <> "," <> int.to_string(y)
}

pub fn pt_2(instructions: Dict(String, List(Instruction))) -> String {
  let location = fn(name) {
    let hex = name |> bit_array.from_string |> bit_array.base16_encode
    let assert Ok(id) = int.base_parse("1" <> hex, 16)
    "(location " <> int.to_string(id) <> ")"
  }
  let point = fn(coords: Coords) {
    "(point "
    <> int.to_string(coords.x)
    <> " "
    <> int.to_string(coords.y)
    <> ")"
  }
  let assertions =
    instructions
    |> dict.to_list
    |> list.flat_map(fn(entry) {
      let target = location(entry.0)
      list.map(entry.1, fn(instruction) {
        let #(left, right) = case instruction {
          At(coords) -> #(target, point(coords))
          From(coords, from) -> #(
            target,
            "(add " <> location(from) <> " " <> point(coords) <> ")",
          )
          Between(start, end) -> #(
            "(add " <> target <> " " <> target <> ")",
            "(add " <> location(start) <> " " <> location(end) <> ")",
          )
        }
        "(assert (= " <> left <> " " <> right <> "))"
      })
    })
  let script =
    string.join(
      [
        "(declare-datatype Point ((point (px Real) (py Real))))",
        "(declare-fun x (Int) Real)",
        "(declare-fun y (Int) Real)",
        "(define-fun location ((id Int)) Point (point (x id) (y id)))",
        "(define-fun add ((a Point) (b Point)) Point",
        "  (point (+ (px a) (px b)) (+ (py a) (py b))))",
        string.join(assertions, "\n"),
        "(check-sat)",
        "(eval " <> location("X") <> ")",
      ],
      "\n",
    )
  let assert Ok(result) =
    temporary.create(temporary.file(), fn(file) {
      let assert Ok(_) = simplifile.write(script, to: file)
        as "could not write the temporary Z3 input file"
      shellout.command(run: "z3", with: ["-smt2", file], in: ".", opt: [])
    })
    as "could not create a temporary Z3 input file"
  let assert Ok(output) = result as "could not run z3"
  let assert ["sat", "(point " <> coords] =
    output |> string.trim |> string.split("\n") |> list.map(string.trim)
  coords
  |> string.replace("(- ", "-")
  |> string.replace(")", "")
  |> string.replace(".0", "")
  |> string.replace(" ", ",")
}
