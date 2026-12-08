import gleam/dict
import gleam/int
import gleam/list
import gleam/string

pub type Input {
  Input(seed: String, password_start: Int, password_length: Int)
}

pub fn parse(input: String) -> Input {
  let assert [seed, password_start, password_length] =
    string.trim(input)
    |> string.split("\n")
    |> list.map(fn(line) {
      let assert Ok(#(_, val)) = string.split_once(line, ": ")
      val
    })
  let assert Ok(password_start) = int.parse(password_start)
  let assert Ok(password_length) = int.parse(password_length)
  Input(seed:, password_start:, password_length:)
}

pub fn seed_position(position: Int, seed_length: Int) -> Int {
  case position <= seed_length {
    True -> position
    False ->
      seed_position(source_position(position - seed_length, 1), seed_length)
  }
}

fn source_position(offset: Int, block_size: Int) -> Int {
  case offset <= block_size {
    True -> 2 * block_size - offset
    False -> source_position(offset - block_size, block_size + 1)
  }
}

pub fn pt_1(input: Input) {
  let seed_chars =
    string.to_utf_codepoints(input.seed)
    |> list.index_fold(dict.new(), fn(acc, c, i) {
      dict.insert(acc, i + 1, string.from_utf_codepoints([c]))
    })
  let seed_length = dict.size(seed_chars)
  int.range(
    input.password_start,
    input.password_start + input.password_length,
    "",
    fn(password, position) {
      let assert Ok(char) =
        dict.get(seed_chars, seed_position(position, seed_length))
      password <> char
    },
  )
}

pub fn pt_2(input: Input) {
  Input(..input, password_start: input.password_start + 100_000_000_000_000)
  |> pt_1
}
