import Contra.Data.Text

/-!
# A small subset of TOML

Enough for `data/figures.toml`: `[section]` headers, `key = value` lines,
`#` comments. Values are strings (`"quoted"` or bare words) or numbers.
-/

namespace Contra.Data

inductive Value where
  | str (s : String)
  | num (x : Float)
deriving Repr, Inhabited

def Value.asString : Value → String
  | .str s => s
  | .num x => showNumber x

abbrev Table := List (String × Value)

def parseValue (v : String) : Value :=
  if v.length ≥ 2 && v.startsWith "\"" && v.endsWith "\"" then
    .str (((v.drop 1).dropEnd 1).toString)
  else match parseNumber v with
    | some x => .num x
    | none => .str v

def parseToml (src : String) : Except String (List (String × Table)) := do
  let mut tables : Array (String × Array (String × Value)) := #[]
  let mut lineNo := 0
  for raw in src.splitOn "\n" do
    lineNo := lineNo + 1
    let line := (stripComment raw).trimAscii.toString
    if line.isEmpty then continue
    if line.startsWith "[" && line.endsWith "]" then
      tables := tables.push (((line.drop 1).dropEnd 1).trimAscii.toString, #[])
    else match line.splitOn "=" with
      | key :: rest@(_ :: _) =>
        if tables.isEmpty then throw s!"line {lineNo}: `{line}` comes before any [section]"
        let v := parseValue ("=".intercalate rest).trimAscii.toString
        tables := tables.modify (tables.size - 1) fun (n, kv) => (n, kv.push (key.trimAscii.toString, v))
      | _ => throw s!"line {lineNo}: expected `[section]` or `key = value`, got `{line}`"
  return tables.toList.map fun (n, kv) => (n, kv.toList)

end Contra.Data
