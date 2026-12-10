import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/list

pub type Point {
  Point(x: Int, y: Int)
}

pub type Tile {
  Obstruction
  Damaged
  Vertical
  Horizontal
  Corner(top: Bool, left: Bool)
}

pub fn parse(input: String) -> Dict(Point, Tile) {
  input |> bit_array.from_string |> do_parse(0, 0, dict.new())
}

fn do_parse(
  input: BitArray,
  x: Int,
  y: Int,
  grid: Dict(Point, Tile),
) -> Dict(Point, Tile) {
  case input {
    <<>> -> grid
    <<"\r", input:bits>> -> do_parse(input, x, y, grid)
    <<"\n", input:bits>> -> do_parse(input, 0, y + 1, grid)
    <<char:1-bytes, input:bits>> -> {
      case char {
        <<"#">> -> Obstruction
        <<".">> -> Damaged
        <<"|">> -> Vertical
        <<"-">> -> Horizontal
        <<"F">> -> Corner(top: False, left: False)
        <<"7">> -> Corner(top: False, left: True)
        <<"L">> -> Corner(top: True, left: False)
        <<"J">> -> Corner(top: True, left: True)
        _ -> panic as "invalid input"
      }
      |> dict.insert(grid, Point(x:, y:), _)
      |> do_parse(input, x + 1, y, _)
    }
    _ -> panic as "unreachable"
  }
}

type Direction {
  Up
  Down
  Left
  Right
}

const directions = [Up, Down, Left, Right]

const traces = [
  Vertical,
  Horizontal,
  Corner(top: False, left: False),
  Corner(top: False, left: True),
  Corner(top: True, left: False),
  Corner(top: True, left: True),
]

fn step(point: Point, direction: Direction) -> Point {
  case direction {
    Up -> Point(..point, y: point.y - 1)
    Down -> Point(..point, y: point.y + 1)
    Left -> Point(..point, x: point.x - 1)
    Right -> Point(..point, x: point.x + 1)
  }
}

fn tile_directions(tile: Tile) -> List(Direction) {
  case tile {
    Obstruction | Damaged -> []
    Vertical -> [Up, Down]
    Horizontal -> [Left, Right]
    Corner(top: False, left: False) -> [Down, Right]
    Corner(top: False, left: True) -> [Down, Left]
    Corner(top: True, left: False) -> [Up, Right]
    Corner(top: True, left: True) -> [Up, Left]
  }
}

fn connections(grid: Dict(Point, Tile), point: Point) -> List(Point) {
  case dict.get(grid, point) {
    Ok(tile) -> list.map(tile_directions(tile), step(point, _))
    Error(Nil) -> []
  }
}

fn repair_options(
  grid: Dict(Point, Tile),
  point: Point,
  prevent_loops: Bool,
) -> List(Tile) {
  let neighbours =
    list.map(directions, fn(direction) {
      let other = step(point, direction)
      let damaged = dict.get(grid, other) == Ok(Damaged)
      let points_back = list.contains(connections(grid, other), point)
      #(direction, damaged, points_back)
    })
  list.filter(traces, fn(tile) {
    let tile_directions = tile_directions(tile)
    let fits =
      list.all(neighbours, fn(neighbour) {
        let #(direction, damaged, points_back) = neighbour
        let points_out = list.contains(tile_directions, direction)
        damaged || points_out == points_back
      })
    case fits {
      True if prevent_loops -> {
        let assert [a, b] = list.map(tile_directions, step(point, _))
        case dict.get(grid, a), dict.get(grid, b) {
          Ok(Damaged), _ -> !leads_to(grid, point, b, a)
          _, Ok(Damaged) -> !leads_to(grid, point, a, b)
          _, _ -> True
        }
      }
      _ -> fits
    }
  })
}

fn leads_to(
  grid: Dict(Point, Tile),
  from: Point,
  current: Point,
  target: Point,
) -> Bool {
  let onward =
    connections(grid, current)
    |> list.filter(fn(next) { next != from })
  current == target
  || case onward {
    [next] -> leads_to(grid, current, next, target)
    _ -> False
  }
}

fn converge(value: a, func: fn(a) -> a) -> a {
  case func(value) {
    next if value == next -> next
    next -> converge(next, func)
  }
}

fn solve(grid: Dict(Point, Tile), prevent_loops: Bool) -> Int {
  converge(grid, fn(grid) {
    dict.fold(grid, grid, fn(grid, point, tile) {
      case tile {
        Damaged ->
          case repair_options(grid, point, prevent_loops) {
            [repaired] -> dict.insert(grid, point, repaired)
            _ -> grid
          }
        _ -> grid
      }
    })
  })
  |> dict.fold(0, fn(acc, point, tile) {
    let base_print_time = case tile {
      Obstruction | Damaged -> 0
      Vertical -> 2
      Horizontal -> 3
      Corner(top: False, left: False) -> 5
      Corner(top: False, left: True) -> 7
      Corner(top: True, left: False) -> 11
      Corner(top: True, left: True) -> 13
    }
    let position_factor = 1 + point.y + 1000 * point.x
    acc + base_print_time * position_factor
  })
}

pub fn pt_1(grid: Dict(Point, Tile)) -> Int {
  solve(grid, False)
}

pub fn pt_2(grid: Dict(Point, Tile)) -> Int {
  solve(grid, True)
}
