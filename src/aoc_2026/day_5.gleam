import gleam/int
import gleam/list
import gleam/set.{type Set}
import gleam/string

pub type Button {
  Octal
  Backspace
  Append(Int)
  Multiply(Int)
  Divide(Int)
  Replace(Int, Int)
}

pub fn parse(input: String) -> List(Button) {
  string.trim(input)
  |> string.split(" ")
  |> list.map(fn(button) {
    case button |> string.drop_start(1) |> string.drop_end(1) {
      "oct" -> Octal
      "bksp" -> Backspace
      "*" <> value -> {
        let assert Ok(value) = int.parse(value)
          as "expected integer for multiply button"
        Multiply(value)
      }
      "/" <> value -> {
        let assert Ok(value) = int.parse(value)
          as "expected integer for divide button"
        Divide(value)
      }
      button ->
        case string.split_once(button, "->") {
          Ok(#(a, b)) -> {
            let assert Ok(a) = int.parse(a)
              as "expected integer for left of replacement button"
            let assert Ok(b) = int.parse(b)
              as "expected integer for right of replacement button"
            Replace(a, b)
          }
          Error(Nil) -> {
            let assert Ok(value) = int.parse(button)
              as "expected integer for append button"
            Append(value)
          }
        }
    }
  })
}

fn octal_display(number: Int) -> Int {
  case number / 8 {
    0 -> number
    prefix -> 10 * octal_display(prefix) + number % 8
  }
}

fn replace_digit(number: Int, from: Int, to: Int) -> Int {
  let digit = number % 10
  let digit = case digit == from {
    True -> to
    False -> digit
  }
  case number < 10 {
    True -> digit
    False -> 10 * replace_digit(number / 10, from, to) + digit
  }
}

fn press_button(cur: Int, button: Button) -> Int {
  let new = case button {
    Octal if cur >= 4096 -> cur
    Octal -> octal_display(cur)
    Backspace -> cur / 10
    Append(value) -> 10 * cur + value
    Multiply(value) -> cur * value
    Divide(value) -> cur / value
    Replace(from, to) -> replace_digit(cur, from, to)
  }
  case new > 9999 {
    True -> cur
    False -> new
  }
}

pub fn pt_1(buttons: List(Button)) -> Int {
  int.range(0, 3, set.from_list([0]), fn(seen, _) {
    set.fold(seen, set.new(), fn(next, cur) {
      list.fold(buttons, next, fn(next, button) {
        set.insert(next, press_button(cur, button))
      })
    })
  })
  |> set.fold(0, fn(acc, n) { acc + n })
}

fn evaluate_all(buttons: List(Button), seen: Set(Int), cur: Int) -> Set(Int) {
  list.fold(buttons, seen, fn(seen, button) {
    let new = press_button(cur, button)
    case set.contains(seen, new) {
      True -> seen
      False -> evaluate_all(buttons, set.insert(seen, new), new)
    }
  })
}

pub fn pt_2(buttons: List(Button)) -> Int {
  evaluate_all(buttons, set.from_list([0]), 0)
  |> set.fold(0, fn(acc, n) { acc + n })
}
