## The small pure-Nim toolbox the sketches share: the canvas size, a 2D vector that is a value
## (not a reference like p5.Vector) and the few helpers the book's examples use.
## Nothing here imports p5: the same code runs natively (the page build runs it) and in the browser.
import std/[math, random]
export math, random

const
  W* = 640.0   ## the book's canvas: createCanvas(640, 240)
  H* = 240.0

type Vec* = object
  x*, y*: float

func vec*(x, y: float): Vec = Vec(x: x, y: y)
func `+`*(a, b: Vec): Vec = vec(a.x + b.x, a.y + b.y)
func `-`*(a, b: Vec): Vec = vec(a.x - b.x, a.y - b.y)
func `*`*(a: Vec, s: float): Vec = vec(a.x * s, a.y * s)
func `/`*(a: Vec, s: float): Vec = vec(a.x / s, a.y / s)
func `+=`*(a: var Vec, b: Vec) = a = a + b
func `-=`*(a: var Vec, b: Vec) = a = a - b
func `*=`*(a: var Vec, s: float) = a = a * s
func `/=`*(a: var Vec, s: float) = a = a / s

func mag*(a: Vec): float = sqrt(a.x * a.x + a.y * a.y)
func dist*(a, b: Vec): float = mag(a - b)
func heading*(a: Vec): float = arctan2(a.y, a.x)
func normalize*(a: Vec): Vec =
  let m = a.mag
  if m > 0: a / m else: a
func setMag*(a: Vec, m: float): Vec = a.normalize * m
func limit*(a: Vec, m: float): Vec =
  if a.mag > m: a.setMag(m) else: a

proc randomUnit*(): Vec =
  ## p5.Vector.random2D()
  let t = rand(TAU)
  vec(cos(t), sin(t))
