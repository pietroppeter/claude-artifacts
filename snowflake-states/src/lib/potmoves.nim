## The moves of the pot, shared by its diagram (diagrams.nim) and its app (app/water.nim).
const waterMoves* = [
  ## Every move of the pot, in the order of the Mermaid text: nimaki numbers the edges in that
  ## order (edge0 is the start arrow), which is how app/water.nim finds the one to light.
  ("Solid", "Liquid", "0 < t < 100"), ("Solid", "Gas", "100 < t"), ("Liquid", "Gas", "100 < t"),
  ("Liquid", "Solid", "t < 0"), ("Gas", "Solid", "t < 0"), ("Gas", "Liquid", "0 < t < 100"),
  ("Solid", "Solid", "steady"), ("Liquid", "Liquid", "steady"), ("Gas", "Gas", "steady")]
