import Ridge.BoxCheck

/-! Read one rational certificate per line. No source code is read or evaluated.
The logical guarantee is Ridge.Check.box_sound on the decoded objects. -/

namespace Ridge.Packet
open Ridge.Check

def number (s : String) : Except String ℚ := do
  let [num,den] := s.splitOn "/" | throw "expected numerator/denominator"
  let some n := num.toInt? | throw "invalid numerator"
  let some d := den.toNat? | throw "invalid denominator"
  if d == 0 then throw "zero denominator"
  return (n : ℚ) / (d : ℚ)

def nat (s : String) : Except String Nat := do
  let some x := s.toNat? | throw "invalid natural number"
  return x

def checkLine (line : String) : Except String Bool := do
  let ns :: ps :: ms :: js :: rest := line.splitOn " " | throw "missing dimensions"
  let n ← nat ns
  let p ← nat ps
  let m ← nat ms
  let j ← nat js
  if n == 0 then throw "empty data"
  if hj : j < m then
    let a := 3
    let b := a+n*p
    let c := b+n
    let d := c+m*n
    let e := d+p
    let f := e+m*n
    if rest.length != f + m then throw "incorrect packet length"
    let q := (← rest.mapM number).toArray
    let H := fun (i : Fin n) (k : Fin p) => q[a+i.val*p+k.val]!
    let y := fun (i : Fin n) => q[b+i.val]!
    let Z := fun (h : Fin m) (i : Fin n) => q[c+h.val*n+i.val]!
    let w := fun (k : Fin p) => q[d+k.val]!
    let B := fun (h : Fin m) (i : Fin n) => q[e+h.val*n+i.val]!
    let t := fun (h : Fin m) => q[f+h.val]!
    return acceptBox H y Z q[0]! ⟨j,hj⟩ w q[1]! B q[2]! t
  else
    throw "winner index out of range"

end Ridge.Packet

def main (args : List String) : IO UInt32 := do
  let [file] := args | throw (IO.userError "provide one packet file")
  let lines ← IO.FS.lines file
  if lines.isEmpty then throw (IO.userError "empty packet file")
  let mut failed := false
  for line in lines do
    match Ridge.Packet.checkLine line with
    | .ok true => IO.println "ACCEPT"
    | .ok false =>
      IO.println "REJECT"
      failed := true
    | .error why => throw (IO.userError why)
  return if failed then 1 else 0
