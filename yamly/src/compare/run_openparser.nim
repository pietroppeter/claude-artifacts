import openparser/yaml, yamlcases
for (id, what, doc) in samples:
  try: echo id, "\t", parseYAML(doc, Pkg).show
  except CatchableError as e: echo id, "\terror: ", e.msg.oneLine
