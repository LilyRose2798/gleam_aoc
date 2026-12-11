import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/result
import gleam/set.{type Set}

pub type Point {
  Point(x: Int, y: Int)
}

pub type SubRegion {
  SubRegion(robot: Point, shelter: Point, paths: Set(Point))
}

pub fn parse(input: String) -> List(List(SubRegion)) {
  input |> bit_array.from_string |> do_parse(0, 0, [], [], [], [])
}

fn do_parse(
  input: BitArray,
  x: Int,
  y: Int,
  robots: List(Point),
  shelters: List(Point),
  paths: List(Point),
  regions: List(List(SubRegion)),
) -> List(List(SubRegion)) {
  case input {
    <<"\r\n">> | <<"\n">> | <<>> -> {
      let regions = [split_region(x, robots, shelters, paths), ..regions]
      list.reverse(regions)
    }
    <<"\r\n\r\n", input:bits>> | <<"\n\n", input:bits>> -> {
      let regions = [split_region(x, robots, shelters, paths), ..regions]
      do_parse(input, 0, 0, [], [], [], regions)
    }
    <<"\r\n", input:bits>> | <<"\n", input:bits>> ->
      do_parse(input, 0, y + 1, robots, shelters, paths, regions)
    <<"#", input:bits>> ->
      do_parse(input, x + 1, y, robots, shelters, paths, regions)
    <<".", input:bits>> -> {
      let p = Point(x:, y:)
      do_parse(input, x + 1, y, robots, shelters, [p, ..paths], regions)
    }
    <<"@", input:bits>> -> {
      let p = Point(x:, y:)
      do_parse(input, x + 1, y, [p, ..robots], shelters, [p, ..paths], regions)
    }
    <<"S", input:bits>> -> {
      let p = Point(x:, y:)
      do_parse(input, x + 1, y, robots, [p, ..shelters], [p, ..paths], regions)
    }
    _ -> panic as "unreachable"
  }
}

fn split_region(
  width: Int,
  robots: List(Point),
  shelters: List(Point),
  paths: List(Point),
) -> List(SubRegion) {
  let subregion_width = { width - 1 } / list.length(robots)
  list.group(paths, fn(p) { p.x / subregion_width })
  |> dict.values
  |> list.map(fn(paths) {
    let paths = set.from_list(paths)
    let assert Ok(robot) = list.find(robots, set.contains(paths, _))
    let assert Ok(shelter) = list.find(shelters, set.contains(paths, _))
    SubRegion(robot:, shelter:, paths:)
  })
}

const move_offsets = [Point(0, -1), Point(0, 1), Point(-1, 0), Point(1, 0)]

fn shelter_distances(shelter: Point, paths: Set(Point)) -> Dict(Point, Int) {
  let distances = dict.from_list([#(shelter, 0)])
  do_shelter_distances([shelter], paths, 1, distances)
}

fn do_shelter_distances(
  frontier: List(Point),
  paths: Set(Point),
  steps: Int,
  distances: Dict(Point, Int),
) -> Dict(Point, Int) {
  case frontier {
    [] -> distances
    _ -> {
      let #(frontier, distances) =
        list.fold(frontier, #([], distances), fn(acc, p) {
          list.fold(move_offsets, acc, fn(acc, o) {
            let p = Point(x: p.x + o.x, y: p.y + o.y)
            let #(frontier, distances) = acc
            case set.contains(paths, p) && !dict.has_key(distances, p) {
              True -> #([p, ..frontier], dict.insert(distances, p, steps))
              False -> acc
            }
          })
        })
      do_shelter_distances(frontier, paths, steps + 1, distances)
    }
  }
}

pub fn pt_1(regions: List(List(SubRegion))) -> Int {
  list.fold(regions, 1, fn(acc, region) {
    acc
    * list.fold(region, 0, fn(acc, subregion) {
      let SubRegion(robot:, shelter:, paths:) = subregion
      let assert Ok(distance) =
        shelter_distances(shelter, paths) |> dict.get(robot)
      acc + distance
    })
  })
}

fn min_moves_left(
  distances: List(Dict(Point, Int)),
  robots: List(Point),
) -> Int {
  list.map2(distances, robots, fn(subregion_distances, robot) {
    let assert Ok(distance) = dict.get(subregion_distances, robot)
    distance
  })
  |> list.fold(0, int.max)
}

fn find_synchronised_distance(
  distances: List(Dict(Point, Int)),
  queue: Dict(Int, List(#(Int, List(Point)))),
  fewest_moves: Dict(List(Point), Int),
  estimate: Int,
) -> Int {
  case dict.get(queue, estimate) {
    Ok([#(moves, _), ..]) if moves == estimate -> moves
    Ok([#(moves, robots), ..rest]) -> {
      let queue = dict.insert(queue, estimate, rest)
      let moves = moves + 1
      let #(queue, fewest_moves) =
        list.fold(move_offsets, #(queue, fewest_moves), fn(acc, o) {
          let #(queue, fewest_moves) = acc
          let next =
            list.map2(distances, robots, fn(subregion_distances, robot) {
              let p = Point(x: robot.x + o.x, y: robot.y + o.y)
              case dict.has_key(subregion_distances, p) {
                True -> p
                False -> robot
              }
            })
          case dict.get(fewest_moves, next) {
            Ok(known_moves) if known_moves <= moves -> acc
            _ -> {
              let next_estimate = moves + min_moves_left(distances, next)
              let bucket = dict.get(queue, next_estimate) |> result.unwrap([])
              let queue =
                dict.insert(queue, next_estimate, [#(moves, next), ..bucket])
              let fewest_moves = dict.insert(fewest_moves, next, moves)
              #(queue, fewest_moves)
            }
          }
        })
      find_synchronised_distance(distances, queue, fewest_moves, estimate)
    }
    Error(Nil) | Ok([]) -> {
      let queue = dict.delete(queue, estimate)
      case dict.is_empty(queue) {
        True -> panic as "shelters unreachable"
        False ->
          find_synchronised_distance(
            distances,
            queue,
            fewest_moves,
            estimate + 1,
          )
      }
    }
  }
}

pub fn pt_2(regions: List(List(SubRegion))) -> Int {
  list.fold(regions, 1, fn(acc, region) {
    let distances =
      list.map(region, fn(subregion) {
        shelter_distances(subregion.shelter, subregion.paths)
      })
    let robots = list.map(region, fn(s) { s.robot })
    let estimate = min_moves_left(distances, robots)
    let queue = dict.from_list([#(estimate, [#(0, robots)])])
    let fewest_moves = dict.from_list([#(robots, 0)])
    acc * find_synchronised_distance(distances, queue, fewest_moves, estimate)
  })
}
