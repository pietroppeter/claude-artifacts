import datamancer

let diary = toDf({"fish": [%~ 3, null(), %~ 5]})
try:
  echo diary.mutate(f{int: "more" ~ `fish` + 1})
except ValueError as e:
  echo e.msg
