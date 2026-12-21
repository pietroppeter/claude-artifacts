import yamly, yamlcases
for (id, what, doc) in samples:
  try: echo id, "\t", doc.fromYaml(Pkg).show
  except YamlError as e: echo id, "\terror: ", e.msg.oneLine
