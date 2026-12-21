import yamly
type P = object
  name: string
  port: int
try: discard "name: a\nport: eighty\n".fromYaml(P)
except YamlError as e: echo e.msg
try: discard "name: a\n  port: [1, 2\n".fromYaml(P)
except YamlError as e: echo e.msg
