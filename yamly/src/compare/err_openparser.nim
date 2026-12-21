import openparser/yaml
type P = object
  name: string
  port: int
try: discard parseYAML("name: a\nport: eighty\n", P)
except CatchableError as e: echo e.msg
try: discard parseYAML("name: a\n  port: [1, 2\n", P)
except CatchableError as e: echo e.msg
