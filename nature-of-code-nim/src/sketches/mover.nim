## Examples 1.10 and 1.11, movers accelerating towards the mouse (chapter 1), in Nim with p5nim.
## Vec is a value: `acc = dir` copies, so no mover can ever share a vector with another.
import p5
import noc

type Mover = object
  pos, vel, acc: Vec
  topSpeed: float

proc update(m: var Mover, target: Vec) =
  let dir = (target - m.pos).normalize   # step 1 and 2: direction, unit length
  m.acc = dir * 0.2                      # step 3: scale; step 4: accelerate
  m.vel = (m.vel + m.acc).limit(m.topSpeed)
  m.pos += m.vel

proc show(m: Mover, p: P5Instance) =
  p.stroke(0)
  p.strokeWeight(2)
  p.fill(127, 100)
  p.ellipse(m.pos.x, m.pos.y, 24, 24)

proc main =
  randomize()
  var movers: seq[Mover]
  for _ in 1..12:
    movers.add Mover(pos: vec(rand(W), rand(H)), topSpeed: rand(3.0..6.0))
  instance("mover"):
    setup:
      createCanvas(W, H)
    draw:
      background(255)
      let mouse = vec(p5Inst.mouseX, p5Inst.mouseY)   # explicit: see "rough edges"
      for m in movers.mitems:
        m.update(mouse)
        m.show(p5Inst)

main()
