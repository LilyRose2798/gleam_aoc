import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/set.{type Set}
import gleam/string

pub fn parse(input: String) -> Dict(Int, Set(Int)) {
  let connections =
    input
    |> string.trim
    |> string.split("\n")
    |> list.fold(dict.new(), fn(connections, line) {
      let assert Ok(#(from, to)) = string.split_once(line, "-")
        as "expected \"-\" in input line"
      let assert Ok(from) = int.parse(from)
        as "expected integer on left of \"-\""
      let assert Ok(to) = string.split(to, ",") |> list.try_map(int.parse)
        as "expected list of integers on right of \"-\""
      let to = set.from_list(to)
      dict.insert(connections, from, to)
    })
  dict.fold(connections, connections, fn(connections, from, to) {
    set.fold(to, connections, fn(connections, to) {
      dict.upsert(connections, to, fn(to) {
        case to {
          Some(to) -> set.insert(to, from)
          None -> set.from_list([from])
        }
      })
    })
  })
}

fn find_center(connections: Dict(Int, Set(Int)), ring: Set(Int)) -> Int {
  let #(connections, new_ring) =
    set.fold(ring, #(connections, set.new()), fn(acc, id) {
      let #(connections, next_ring) = acc
      let assert Ok(neighbors) = dict.get(connections, id)
        as { "expected connections for id " <> int.to_string(id) }
      #(dict.delete(connections, id), set.union(next_ring, neighbors))
    })
  case dict.size(connections) {
    1 -> {
      let assert [id] = dict.keys(connections)
      id
    }
    _ -> {
      let ring = set.filter(new_ring, dict.has_key(connections, _))
      find_center(connections, ring)
    }
  }
}

pub fn pt_1(connections: Dict(Int, Set(Int))) -> Int {
  let ring =
    dict.fold(connections, set.new(), fn(ring, from, to) {
      case set.size(to) {
        2 | 3 -> set.insert(ring, from)
        _ -> ring
      }
    })
  find_center(connections, ring)
}

fn find_distances(
  connections: Dict(Int, Set(Int)),
  frontier: Set(Int),
  distances: Dict(Int, Int),
  distance: Int,
) -> Dict(Int, Int) {
  case set.size(frontier) {
    0 -> distances
    _ -> {
      let #(distances, next_ring) =
        set.fold(frontier, #(distances, set.new()), fn(acc, id) {
          let #(distances, next_ring) = acc
          let assert Ok(neighbors) = dict.get(connections, id)
          #(
            dict.insert(distances, id, distance),
            set.union(next_ring, neighbors),
          )
        })
      let next_ring =
        set.filter(next_ring, fn(id) { !dict.has_key(distances, id) })
      find_distances(connections, next_ring, distances, distance + 1)
    }
  }
}

pub fn pt_2(connections: Dict(Int, Set(Int))) -> String {
  let #(corners, edge_count) =
    dict.fold(connections, #(set.new(), 0), fn(acc, id, neighbors) {
      let #(corners, edge_count) = acc
      case set.size(neighbors) {
        2 -> #(set.insert(corners, id), edge_count + 1)
        3 -> #(corners, edge_count + 1)
        _ -> acc
      }
    })

  let side_length = edge_count / 4
  let #(target, anchor_one, anchor_two, anchor_three) = case side_length {
    2 -> #(7, #(11, 20), #(10, 22), #(12, 20))
    _ -> #(2026, #(47, 30), #(29, 59), #(56, 35))
  }

  let assert [first_corner, ..other_corners] = set.to_list(corners)
    as "expected corners in the grid"
  let distances_from_first_corner =
    find_distances(connections, set.from_list([first_corner]), dict.new(), 0)
  let assert Ok(second_corner) =
    list.find(other_corners, fn(id) {
      dict.get(distances_from_first_corner, id) == Ok(side_length)
    })
    as "expected an adjacent corner"
  let distances_from_second_corner =
    find_distances(connections, set.from_list([second_corner]), dict.new(), 0)

  let local_position = fn(id) {
    let assert Ok(first_distance) = dict.get(distances_from_first_corner, id)
      as { "expected a distance for light " <> int.to_string(id) }
    let assert Ok(second_distance) = dict.get(distances_from_second_corner, id)
      as { "expected a distance for light " <> int.to_string(id) }
    let x = { first_distance - second_distance + side_length } / 2
    #(x, first_distance - x)
  }

  let local_one = local_position(1)
  let local_two = local_position(2)
  let local_three = local_position(3)

  let assert Ok(#(x, y)) =
    list.find_map(
      [
        fn(x, y) { #(x, y) },
        fn(x, y) { #(-x, y) },
        fn(x, y) { #(x, -y) },
        fn(x, y) { #(-x, -y) },
        fn(x, y) { #(y, x) },
        fn(x, y) { #(-y, x) },
        fn(x, y) { #(y, -x) },
        fn(x, y) { #(-y, -x) },
      ],
      fn(orient) {
        let #(x, y) = orient(local_one.0, local_one.1)
        let offset_x = anchor_one.0 - x
        let offset_y = anchor_one.1 - y
        let locate = fn(position: #(Int, Int)) {
          let #(x, y) = orient(position.0, position.1)
          #(x + offset_x, y + offset_y)
        }
        case
          locate(local_two) == anchor_two && locate(local_three) == anchor_three
        {
          True -> Ok(locate(local_position(target)))
          False -> Error(Nil)
        }
      },
    )
    as "expected an orientation that fits all three anchors"

  int.to_string(x) <> "," <> int.to_string(y)
}
