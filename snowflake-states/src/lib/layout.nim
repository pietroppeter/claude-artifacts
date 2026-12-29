## Where each phase of the snowflake app is drawn: shared by the page's static diagram (build)
## and the explorer's map (browser), so both show the table in the same shape.
import std/math
import states

const
  mapW* = 360.0
  mapH* = 470.0
  centre*: array[State, (float, float)] = [
    (56.0, 62.0), (180.0, 62.0), (304.0, 62.0),      # no crystal, one, two
    (304.0, 238.0), (180.0, 238.0), (56.0, 238.0),   # three or more, ready, it snows
    (56.0, 398.0)]                                    # it snows behind the text
  spacing* = 4.6

func radius*(n: int): float = spacing * sqrt(float(n)) + 4

func dotAt*(s: State; k: int): (float, float) =
  ## The k-th state of a phase, on a sunflower spiral around the phase's centre.
  let r = spacing * sqrt(float(k) + 0.5)
  let a = float(k) * 2.399963
  (centre[s][0] + r * cos(a), centre[s][1] + r * sin(a))
