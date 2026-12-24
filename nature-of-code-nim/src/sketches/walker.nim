## Example 0.1, a traditional random walk (The Nature of Code, chapter 0), in Nim with p5nim.
import p5
import noc

type Walker = object
  x, y: float

proc step(w: var Walker) =
  case rand(3)
  of 0: w.x += 1
  of 1: w.x -= 1
  of 2: w.y += 1
  else: w.y -= 1

proc show(w: Walker, p: P5Instance) =
  p.stroke(0)
  p.point(w.x, w.y)

proc main =
  randomize()
  var walker = Walker(x: W / 2, y: H / 2)
  instance("walker"):
    setup:
      createCanvas(W, H)
      background(255)
    draw:
      for _ in 1..4:   # four steps a frame: a phone screen is a patient reader's enemy
        walker.step()
        walker.show(p5Inst)

main()
