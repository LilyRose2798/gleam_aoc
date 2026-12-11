import aoc/utils
import gleam/int
import gleam/list
import gleam/string

pub type Operation {
  Add(Int)
  Sub(Int)
}

pub type Condition {
  Always
  LessThan(Int)
  GreaterThan(Int)
}

pub type Instruction {
  Instruction(operation: Operation, condition: Condition)
}

pub fn parse(input: String) -> List(Instruction) {
  string.trim(input)
  |> string.split("\n")
  |> list.map(fn(line) {
    let assert Ok(#(_, instruction)) = string.split_once(line, " = ")
    let #(operation, condition) = case string.split_once(instruction, " if ") {
      Ok(#(operation, "acc < " <> limit)) -> #(
        operation,
        LessThan(utils.unsafe_int_parse(limit)),
      )
      Ok(#(operation, "acc > " <> limit)) -> #(
        operation,
        GreaterThan(utils.unsafe_int_parse(limit)),
      )
      Ok(_) -> panic
      Error(Nil) -> #(instruction, Always)
    }
    let operation = case operation {
      "acc + " <> offset -> Add(utils.unsafe_int_parse(offset))
      _ -> {
        let assert Ok(#(offset, _)) = string.split_once(operation, " - ")
        Sub(utils.unsafe_int_parse(offset))
      }
    }
    Instruction(operation, condition)
  })
}

pub fn pt_1(instructions: List(Instruction)) -> Int {
  list.fold(instructions, 2026, fn(acc, instruction) {
    let Instruction(operation, condition) = instruction
    case condition {
      LessThan(limit) if acc >= limit -> acc
      GreaterThan(limit) if acc <= limit -> acc
      _ ->
        case operation {
          Add(offset) -> acc + offset
          Sub(offset) -> offset - acc
        }
    }
  })
}

type Interval {
  Interval(low: Int, high: Int)
}

pub fn pt_2(instructions: List(Instruction)) -> Int {
  list.fold(
    list.reverse(instructions),
    [Interval(2026, 2026)],
    fn(intervals, instruction) {
      let Instruction(operation, condition) = instruction
      list.fold(intervals, [], fn(previous, interval) {
        let Interval(low, high) = interval
        let before = case operation {
          Add(offset) -> Interval(low - offset, high - offset)
          Sub(offset) -> Interval(offset - high, offset - low)
        }
        case condition {
          Always -> [before, ..previous]
          LessThan(limit) -> [
            Interval(before.low, int.min(before.high, limit - 1)),
            Interval(int.max(low, limit), high),
            ..previous
          ]
          GreaterThan(limit) -> [
            Interval(int.max(before.low, limit + 1), before.high),
            Interval(low, int.min(high, limit)),
            ..previous
          ]
        }
      })
      |> list.filter(fn(interval) { interval.low <= interval.high })
      |> list.sort(fn(a, b) { int.compare(a.low, b.low) })
      |> list.fold([], fn(merged, interval) {
        case merged {
          [Interval(low, high), ..rest] if interval.low <= high + 1 -> [
            Interval(low, int.max(high, interval.high)),
            ..rest
          ]
          _ -> [interval, ..merged]
        }
      })
    },
  )
  |> list.fold(0, fn(count, interval) {
    count + interval.high - interval.low + 1
  })
}
