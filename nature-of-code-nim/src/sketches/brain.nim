## The perceptron of Example 10.1 (chapter 10) in pure Nim: no p5, no ml5.
## The page build trains it natively; the sketch trains the same code in the browser.
import noc

type Perceptron* = object
  weights*: seq[float]
  learningRate*: float

proc newPerceptron*(n: int, learningRate: float): Perceptron =
  result.learningRate = learningRate
  for _ in 1..n: result.weights.add rand(-1.0..1.0)

func feedforward*(p: Perceptron, inputs: openArray[float]): int =
  var sum = 0.0
  for i, w in p.weights: sum += inputs[i] * w
  if sum > 0: 1 else: -1

proc train*(p: var Perceptron, inputs: openArray[float], desired: int) =
  let error = float(desired - p.feedforward(inputs))
  for i in 0 ..< p.weights.len:
    p.weights[i] += error * inputs[i] * p.learningRate

func f*(x: float): float = 0.5 * x + 1   # the line the perceptron has to find

proc trainingSet*(n: int): seq[array[3, float]] =
  ## points in the canvas, centred on the origin; the third input is the bias
  for _ in 1..n:
    result.add [rand(-W / 2 .. W / 2), rand(-H / 2 .. H / 2), 1.0]

func answer*(pt: array[3, float]): int = (if pt[1] > f(pt[0]): 1 else: -1)
