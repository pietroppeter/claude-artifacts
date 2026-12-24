## Example 7.2, the Game of Life (chapter 7), in Nim with p5nim. Tap the board to sow it again.
## The board is a plain fixed-size array: a value, so `board = next` copies it.
import p5
import noc

const
  w = 8
  cols = int(W) div w   # 80
  rows = int(H) div w   # 30

type Board = array[cols, array[rows, int]]

proc sow(): Board =
  for i in 1 ..< cols - 1:
    for j in 1 ..< rows - 1:
      result[i][j] = rand(1)

func generation(board: Board): Board =
  # skipping the edge cells, as the book does
  for i in 1 ..< cols - 1:
    for j in 1 ..< rows - 1:
      var neighbors = -board[i][j]
      for k in -1..1:
        for l in -1..1:
          neighbors += board[i + k][j + l]
      result[i][j] =
        if board[i][j] == 1 and neighbors < 2: 0       # loneliness
        elif board[i][j] == 1 and neighbors > 3: 0     # overpopulation
        elif board[i][j] == 0 and neighbors == 3: 1    # birth
        else: board[i][j]                              # stasis

proc main =
  randomize()
  var board = sow()
  var wasPressed = false
  instance("life"):
    setup:
      createCanvas(W, H)
    draw:
      if mouseIsPressed and not wasPressed:
        board = sow()
      wasPressed = mouseIsPressed
      stroke(0)
      for i in 0 ..< cols:
        for j in 0 ..< rows:
          fill(255 - board[i][j] * 255)
          rect(i * w, j * w, w, w)
      board = generation(board)

main()
