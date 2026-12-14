import Contra.Data.Text

/-!
# Dance files

```
# comment
title: Sampler
formation: duple improper

A1   8  long-lines
     8  allemande  who=larks hand=left turns=1½
A2   4  balance    who=partners
```

Header lines are `key: value`. Each other line is one figure:
`[PART] [BEATS] FIGURE [key=value ...]`. The part (A1, B2, …) carries over
from the line above when left out, and the beats default to the figure's
usual length.
-/

namespace Contra.Data

structure StepSpec where
  line : Nat
  part : String
  beats : Option Float
  figure : String
  args : List (String × String)
deriving Repr

structure DanceSpec where
  header : List (String × String)
  steps : List StepSpec
deriving Repr

def DanceSpec.get? (d : DanceSpec) (key : String) : Option String := d.header.lookup key

private def isPart (s : String) : Bool :=
  match s.toList with
  | c :: rest => c.isUpper && rest.all Char.isDigit && rest.length ≤ 2
  | [] => false

def parseDance (src : String) : Except String DanceSpec := do
  let mut header : Array (String × String) := #[]
  let mut steps : Array StepSpec := #[]
  let mut part := ""
  let mut lineNo := 0
  for raw in src.splitOn "\n" do
    lineNo := lineNo + 1
    let line := (stripComment raw).trimAscii.toString
    if line.isEmpty then continue
    let words := (line.split Char.isWhitespace).toList.map (·.toString) |>.filter (!·.isEmpty)
    match words with
    | w :: _ =>
      if w.endsWith ":" then
        let key := (w.dropEnd 1).toString
        let value := (line.drop (w.length)).trimAscii.toString
        header := header.push (key, value)
        continue
    | [] => continue
    let mut ws := words
    if let w :: rest := ws then
      if isPart w then
        part := w
        ws := rest
    let mut beats := none
    if let w :: rest := ws then
      if let some b := parseNumber w then
        beats := some b
        ws := rest
    match ws with
    | [] => throw s!"line {lineNo}: no figure named"
    | fig :: argWords =>
      let mut args := #[]
      for a in argWords do
        match a.splitOn "=" with
        | [k, v] => args := args.push (k, v)
        | _ => throw s!"line {lineNo}: expected key=value, got `{a}`"
      if part.isEmpty then throw s!"line {lineNo}: first figure needs a part (A1, …)"
      steps := steps.push { line := lineNo, part, beats, figure := fig, args := args.toList }
  return { header := header.toList, steps := steps.toList }

end Contra.Data
