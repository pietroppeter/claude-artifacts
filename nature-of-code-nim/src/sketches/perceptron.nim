## Example 10.1, a perceptron learning which side of a line a point is on (chapter 10), with p5nim.
import p5
import noc, brain

proc main =
  randomize()
  var perceptron = newPerceptron(3, 0.0001)
  let training = trainingSet(2000)
  var count = 0
  instance("perceptron"):
    setup:
      createCanvas(W, H)
    draw:
      background(255)
      translate(W / 2, H / 2)
      scale(1, y = -1)              # y up, as in a maths book (named: p5nim has two scale(s, _))
      stroke(0)
      strokeWeight(2)
      line(-W / 2, f(-W / 2), W / 2, f(W / 2))
      for _ in 1..5:                # five points a frame, one at a time as in the book
        perceptron.train(training[count], answer(training[count]))
        count = (count + 1) mod training.len
      strokeWeight(1)
      for pt in training[0 ..< 600]:
        if perceptron.feedforward(pt) > 0: fill(127) else: fill(255)
        ellipse(pt[0], pt[1], 7, 7)

main()
