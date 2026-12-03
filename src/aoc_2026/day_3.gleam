import gleam/int
import gleam/set.{type Set}

pub type Point {
  Point(x: Int, y: Int)
}

pub type Square {
  Square(x: Int, y: Int, size: Int)
  RotatedSquare(x: Int, y: Int, x_off: Int, y_off: Int)
}

pub type Input {
  Input(width: Int, height: Int, points: Set(Point))
}

pub type Output =
  Int

pub fn parse(input: String) -> Input {
  do_parse(input, 0, 0, set.new())
}

fn do_parse(input: String, x: Int, y: Int, points: Set(Point)) -> Input {
  case input {
    "#" <> input -> do_parse(input, x + 1, y, set.insert(points, Point(x:, y:)))
    "." <> input -> do_parse(input, x + 1, y, points)
    "\n" | "" -> Input(width: x, height: y + 1, points:)
    "\n" <> input -> do_parse(input, 0, y + 1, points)
    _ -> panic as "Unexpected character in input"
  }
}

pub fn pt_1(input: Input) -> Output {
  let Input(width:, height:, points:) = input
  set.fold(points, set.new(), fn(squares, point) {
    let Point(x:, y:) = point
    int.range(1, int.min(width - x, height - y), squares, fn(squares, size) {
      case
        set.contains(points, Point(x: x + size, y: y + size))
        && set.contains(points, Point(x: x, y: y + size))
        && set.contains(points, Point(x: x + size, y: y))
      {
        True -> set.insert(squares, Square(x:, y:, size:))
        False -> squares
      }
    })
  })
  |> set.size
}

pub fn pt_2(input: Input) -> Output {
  let Input(width:, height:, points:) = input
  set.fold(points, set.new(), fn(squares, point) {
    let Point(x:, y:) = point
    int.range(0, width - x, squares, fn(squares, x_off) {
      int.range(1, height - y, squares, fn(squares, y_off) {
        case
          set.contains(points, Point(x: x + x_off, y: y + y_off))
          && set.contains(
            points,
            Point(x: x + x_off - y_off, y: y + y_off + x_off),
          )
          && set.contains(points, Point(x: x - y_off, y: y + x_off))
        {
          True -> set.insert(squares, RotatedSquare(x:, y:, x_off:, y_off:))
          False -> squares
        }
      })
    })
  })
  |> set.size
}
