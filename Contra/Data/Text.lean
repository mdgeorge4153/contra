/-!
# Text helpers for the data files
-/

namespace Contra.Data

/-- Parse a number: `12`, `-0.5`, `1.25`, `3/4`, `½`, `1½`, `1¼`, `2¾`. -/
def parseNumber (s : String) : Option Float := Id.run do
  let s := s.trimAscii.toString
  if s.isEmpty then return none
  let (neg, s) := if s.startsWith "-" then (true, (s.drop 1).toString) else (false, s)
  let glyphs : List (Char × Float) := [('¼', 0.25), ('½', 0.5), ('¾', 0.75)]
  let (s, extra) := match s.toList.getLast?.bind (glyphs.lookup ·) with
    | some g => ((s.dropEnd 1).toString, g)
    | none => (s, 0)
  let body : Option Float :=
    if s.isEmpty then (if extra > 0 then some 0 else none)
    else match s.splitOn "/" with
      | [n, d] => match n.toNat?, d.toNat? with
        | some n, some d => if d == 0 then none else some (n.toFloat / d.toFloat)
        | _, _ => none
      | [x] => match x.splitOn "." with
        | [i] => i.toNat?.map Nat.toFloat
        | [i, f] =>
          let i := if i.isEmpty then some 0 else i.toNat?
          match i, f.toNat? with
          | some i, some fv => some (i.toFloat + fv.toFloat / Float.pow 10 f.length.toFloat)
          | _, _ => none
        | _ => none
      | _ => none
  return body.map fun b => (if neg then -1 else 1) * (b + extra)

/-- `1.5` → `1½`, `0.75` → `¾`, `2` → `2`, `-3` → `-3`. -/
def showNumber (x : Float) : String :=
  if x < 0 then "-" ++ showNonneg (-x) else showNonneg x
where showNonneg (x : Float) : String :=
  let whole := x.floor
  let frac := x - whole
  let glyph := [(0.25, "¼"), (0.5, "½"), (0.75, "¾")].find? (fun (v, _) => (frac - v).abs < 1e-9)
  let w := toString whole.toUInt64.toNat
  if frac.abs < 1e-9 then w
  else match glyph with
    | some (_, g) => if whole == 0 then g else w ++ g
    | none => toString x

/-- Drop a `#` comment (outside double quotes). -/
def stripComment (line : String) : String := Id.run do
  let mut out := ""
  let mut quoted := false
  for c in line.toList do
    if c == '"' then quoted := !quoted
    if c == '#' && !quoted then break
    out := out.push c
  return out

def capitalize (s : String) : String :=
  match s.toList with
  | c :: rest => String.ofList (c.toUpper :: rest)
  | [] => s

/-- Replace each `{key}` in `template` with its value. -/
def fill (template : String) (vars : List (String × String)) : String :=
  vars.foldl (fun acc (k, v) => acc.replace ("{" ++ k ++ "}") v) template

end Contra.Data
