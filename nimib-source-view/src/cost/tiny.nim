## The smallest nimib page worth the name: a title, a paragraph, a code block and its output.
## cost.nim builds it as nimib makes it and watched by the source view, to measure what the view adds.
import nimib

nbInit
nbText: """
# A small page
Three blocks: this text, the code below, and what it prints.
"""
nbCode:
  let xs = @[1, 2, 3]
  echo "the sum is ", xs[0] + xs[1] + xs[2]
nbSave
