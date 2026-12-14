/-!
# Calendar dates

Proleptic Gregorian civil dates mapped to a day count, enough to compute
statutory deadlines ("18 months after enactment", "one year after
authorization"). Uses H. Hinnant's `days_from_civil` algorithm, over `Int`.
Business days and public holidays are **not** modelled: every rule that counts
business days takes the business-day count as an input.
-/

namespace Disola

structure Date where
  y : Int
  m : Nat
  d : Nat
  deriving DecidableEq, Repr

namespace Date

/-- Days since 1970-01-01. -/
def toDays (dt : Date) : Int :=
  let y : Int := if dt.m ≤ 2 then dt.y - 1 else dt.y
  let era : Int := (if y ≥ 0 then y else y - 399) / 400
  let yoe : Int := y - era * 400
  let mp : Int := if dt.m > 2 then (dt.m : Int) - 3 else (dt.m : Int) + 9
  let doy : Int := (153 * mp + 2) / 5 + (dt.d : Int) - 1
  let doe : Int := yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe - 719468

/-- Same day-of-month `k` months later. Only used where the day exists in the
target month; no end-of-month clamping is done, and none is needed for the
dates used here. -/
def addMonths (dt : Date) (k : Nat) : Date :=
  let total : Int := dt.y * 12 + ((dt.m : Int) - 1) + k
  { y := total / 12, m := (total % 12).toNat + 1, d := dt.d }

def addDays (dt : Date) (k : Int) : Int := dt.toDays + k

def le (a b : Date) : Bool := a.toDays ≤ b.toDays

/-- The earlier of two dates. -/
def min (a b : Date) : Date := if a.toDays ≤ b.toDays then a else b

theorem epoch : (Date.mk 1970 1 1).toDays = 0 := by decide

end Date
end Disola
