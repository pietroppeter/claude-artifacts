## Example 5.9, flocking (chapter 5), as a flock of Nim crowns. Press and hold to scare them.
## Because a Boid is a value, `let before = flock` is a snapshot: every crown steers by where the
## others WERE this frame, not by a mix of moved and unmoved neighbours (the JS updates in place).
import p5
import noc

type Boid = object
  pos, vel: Vec

const
  maxSpeed = 3.0
  maxForce = 0.05
  r = 7.0

func steer(b: Boid, desired: Vec): Vec =
  ## Reynolds: steering = desired - velocity
  (desired.setMag(maxSpeed) - b.vel).limit(maxForce)

func flockForce(b: Boid, others: openArray[Boid]): Vec =
  var sep, ali, coh: Vec
  var nSep, nNear = 0
  for o in others:
    let d = dist(b.pos, o.pos)
    if d > 0 and d < 25:
      sep += (b.pos - o.pos).normalize / d
      inc nSep
    if d > 0 and d < 50:
      ali += o.vel
      coh += o.pos
      inc nNear
  if nSep > 0 and sep.mag > 0: result += b.steer(sep) * 1.5
  if nNear > 0:
    result += b.steer(ali)
    result += b.steer(coh / nNear.float - b.pos)

func wrap(v: Vec): Vec =
  result = v
  if result.x < -r: result.x = W + r
  if result.y < -r: result.y = H + r
  if result.x > W + r: result.x = -r
  if result.y > H + r: result.y = -r

proc show(b: Boid, p: P5Instance) =
  p.push()
  p.translate(b.pos.x, b.pos.y)
  p.rotate(b.vel.heading + math.PI / 2)   # the crown points where it flies
  p.fill(255, 214, 10)
  p.stroke(60, 40, 0)
  p.strokeWeight(1)
  p.beginShape()
  for (x, y) in [(-r, r), (r, r), (r, -r), (r / 2, 0.0), (0.0, -r * 1.4),
                 (-r / 2, 0.0), (-r, -r)]:
    p.vertex(x, y)
  p.endShape("close")
  p.pop()

proc main =
  randomize()
  var flock: seq[Boid]
  for _ in 1..90:
    flock.add Boid(pos: vec(W / 2, H / 2), vel: randomUnit())
  instance("crowns"):
    setup:
      createCanvas(W, H)
    draw:
      background(24, 32, 48)
      let before = flock               # a copy: the snapshot every crown reads
      let mouse = vec(p5Inst.mouseX, p5Inst.mouseY)   # explicit: see "rough edges"
      for i, b in flock.mpairs:
        var force = b.flockForce(before)
        if mouseIsPressed and dist(b.pos, mouse) < 80:
          force += b.steer(b.pos - mouse) * 4   # flee the finger
        b.vel = (b.vel + force).limit(maxSpeed)
        b.pos = wrap(b.pos + b.vel)
        b.show(p5Inst)

main()
