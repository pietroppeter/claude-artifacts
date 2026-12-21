import yaml
type P = object
  name: string
  port: int
var p: P
try: load("name: a\nport: eighty\n", p)
except YamlConstructionError as e:
  echo e.msg; echo "mark: ", e.mark; echo e.lineContent
try: load("name: a\n  port: [1, 2\n", p)
except YamlLoadingError as e:
  echo e.msg; echo "mark: ", e.mark; echo e.lineContent
