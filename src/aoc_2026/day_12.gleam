import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/set.{type Set}
import gleam/string

pub type Point {
  Point(x: Int, y: Int)
}

pub type Room {
  Room(recursive: Dict(Point, Int), mundane: Set(Point))
}

pub type Input {
  Input(rooms: Dict(Int, Room), room_size: Int)
}

pub fn parse(input: String) -> Input {
  string.split(input, "\n\n\n")
  |> list.fold(Input(rooms: dict.new(), room_size: 0), fn(acc, room) {
    let assert [["Room \"" <> name], recursive, mundane] =
      string.split(room, "\n\n") |> list.map(string.split(_, "\n"))
    let assert [name, _, _] = string.to_utf_codepoints(name)
    let name = string.utf_codepoint_to_int(name)
    let room_size = list.length(recursive)
    let recursive =
      list.index_fold(recursive, dict.new(), fn(acc, line, y) {
        string.to_utf_codepoints(line)
        |> list.index_fold(acc, fn(acc, c, x) {
          dict.insert(acc, Point(x:, y:), string.utf_codepoint_to_int(c))
        })
      })
    let mundane =
      list.index_fold(mundane, set.new(), fn(acc, line, y) {
        string.to_graphemes(line)
        |> list.index_fold(acc, fn(acc, cell, x) {
          case cell {
            "." -> set.insert(acc, Point(x:, y:))
            _ -> acc
          }
        })
      })
    let room = Room(recursive:, mundane:)
    let rooms = dict.insert(acc.rooms, name, room)
    Input(rooms:, room_size:)
  })
}

type Door {
  Door(point: Point, facing: Point)
}

type Routes =
  Dict(Door, List(#(Door, Int)))

fn take_min(
  pending: List(#(node, Int)),
  best: #(node, Int),
  rest: List(#(node, Int)),
) -> #(#(node, Int), List(#(node, Int))) {
  case pending {
    [] -> #(best, rest)
    [candidate, ..pending] if candidate.1 < best.1 ->
      take_min(pending, candidate, [best, ..rest])
    [candidate, ..pending] -> take_min(pending, best, [candidate, ..rest])
  }
}

fn shortest_distances(
  queue: List(#(node, Int)),
  settled: Dict(node, Int),
  neighbours: fn(node) -> List(#(node, Int)),
) -> Dict(node, Int) {
  case queue {
    [] -> settled
    [first, ..rest] -> {
      let #(#(node, distance), queue) = take_min(rest, first, [])
      case dict.has_key(settled, node) {
        True -> shortest_distances(queue, settled, neighbours)
        False -> {
          let queue =
            list.fold(neighbours(node), queue, fn(queue, edge) {
              let #(next, cost) = edge
              [#(next, distance + cost), ..queue]
            })
          let settled = dict.insert(settled, node, distance)
          shortest_distances(queue, settled, neighbours)
        }
      }
    }
  }
}

fn boundary_routes(
  boundary: List(Door),
  locate: fn(Door) -> node,
  neighbours: fn(node) -> List(#(node, Int)),
) -> Routes {
  list.fold(boundary, dict.new(), fn(routes, door) {
    let distances =
      shortest_distances([#(locate(door), 0)], dict.new(), neighbours)
    let crossings =
      list.filter_map(boundary, fn(exit) {
        case dict.get(distances, locate(exit)) {
          Ok(steps) if exit != door -> Ok(#(exit, steps))
          _ -> Error(Nil)
        }
      })
    case crossings {
      [] -> routes
      _ -> dict.insert(routes, door, crossings)
    }
  })
}

const left = Point(-1, 0)

const right = Point(1, 0)

const up = Point(0, -1)

const down = Point(0, 1)

const move_offsets = [left, right, up, down]

fn move(point: Point, offset: Point) -> Point {
  Point(point.x + offset.x, point.y + offset.y)
}

fn mundane_routes(points: Set(Point), size: Int) -> Routes {
  let mid = size / 2
  let last = size - 1
  let boundary =
    [
      Door(Point(0, mid), left),
      Door(Point(last, mid), right),
      Door(Point(mid, 0), up),
      Door(Point(mid, last), down),
    ]
    |> list.filter(fn(door) { set.contains(points, door.point) })
  boundary_routes(boundary, fn(door) { door.point }, fn(point) {
    list.filter_map(move_offsets, fn(offset) {
      let next = move(point, offset)
      case set.contains(points, next) {
        True -> Ok(#(next, 1))
        False -> Error(Nil)
      }
    })
  })
}

fn recursive_routes(
  layout: Dict(Point, Int),
  room_size: Int,
  child_width: Int,
  children: Dict(Int, Routes),
) -> Routes {
  let doors =
    dict.fold(layout, dict.new(), fn(doors, tile, name) {
      let assert Ok(routes) = dict.get(children, name)
      let origin = Point(tile.x * child_width, tile.y * child_width)
      dict.fold(routes, doors, fn(doors, door, crossings) {
        let crossings =
          list.map(crossings, fn(crossing) {
            let #(exit, cost) = crossing
            let exit = Door(..exit, point: move(exit.point, origin))
            #(exit, cost)
          })
        let door = Door(..door, point: move(door.point, origin))
        dict.insert(doors, door, crossings)
      })
    })
  let width = room_size * child_width
  let boundary =
    dict.keys(doors)
    |> list.filter(fn(door) {
      let Point(x, y) = move(door.point, door.facing)
      x < 0 || y < 0 || x >= width || y >= width
    })
  boundary_routes(boundary, fn(door) { door }, fn(door) {
    let assert Ok(crossings) = dict.get(doors, door)
    let across =
      Door(move(door.point, door.facing), Point(-door.facing.x, -door.facing.y))
    case dict.has_key(doors, across) {
      True -> [#(across, 1), ..crossings]
      False -> crossings
    }
  })
}

pub fn pt_1(input: Input) -> Int {
  let Input(rooms:, room_size:) = input
  let assert [root_name] = string.to_utf_codepoints("T")
  let assert Ok(root) = dict.get(rooms, string.utf_codepoint_to_int(root_name))
  let mundane =
    dict.map_values(rooms, fn(_, room) {
      mundane_routes(room.mundane, room_size)
    })
  let #(child_width, child_routes) =
    int.range(0, 8, #(room_size, mundane), fn(acc, _) {
      let #(width, children) = acc
      let routes =
        dict.map_values(rooms, fn(_, room) {
          recursive_routes(room.recursive, room_size, width, children)
        })
      #(width * room_size, routes)
    })
  let assert Ok(steps) =
    recursive_routes(root.recursive, room_size, child_width, child_routes)
    |> dict.filter(fn(door, _) { door.facing == left })
    |> dict.values
    |> list.flatten
    |> list.filter_map(fn(crossing) {
      case crossing {
        #(exit, steps) if exit.facing == right -> Ok(steps)
        _ -> Error(Nil)
      }
    })
    |> list.reduce(int.min)
    as "no path found"
  steps
}

pub fn pt_2(_: Input) -> Int {
  0
}
