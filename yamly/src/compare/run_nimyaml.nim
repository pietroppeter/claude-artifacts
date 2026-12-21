import yaml, yamlcases
for (id, what, doc) in samples:
  try:
    var p: Pkg
    load(doc, p)
    echo id, "\t", p.show
  except CatchableError as e: echo id, "\terror: ", e.msg.oneLine
