## Example 8.9, an L-system (chapter 8), in Nim with p5nim.
## The sentence is grown by the compiler: `const` runs `generate` at compile time, so the browser
## gets the 4th generation as a string literal. The page adds a breeze and lets the plant grow.
import p5
import noc

func rule(c: char): string =
  case c
  of 'F': "FF+[+F-F-F]-[-F+F+F]"
  else: $c

func generate(axiom: string, generations: int): string =
  result = axiom
  for _ in 1..generations:
    var next = ""
    for c in result: next.add rule(c)
    result = next

const sentence = generate("F", 4)   # computed while compiling

proc render(p: P5Instance, s: string, len, angle: float) =
  p.stroke(36, 80, 40)
  for c in s:
    case c
    of 'F':
      p.line(0, 0, 0, -len)
      p.translate(0, -len)
    of 'G': p.translate(0, -len)
    of '+': p.rotate(angle)
    of '-': p.rotate(-angle)
    of '[': p.push()
    of ']': p.pop()
    else: discard

proc main =
  var t = 0
  instance("lsystem"):
    setup:
      createCanvas(W, H)
    draw:
      inc t
      background(255)
      translate(W / 2, H)
      let grown = min(sentence.len, t * 40)    # grow: draw more of the sentence every frame
      let breeze = degToRad(25.0) + 0.03 * math.sin(t.float / 40)
      render(p5Inst, sentence[0 ..< grown], 4, breeze)

main()
