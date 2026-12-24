## 🦜 Polly the parrot repeats everything she hears.
## Every repetition might be a hidden string copy. Let's catch them.

proc getenv(name: cstring): cstring {.importc, header: "<stdlib.h>".}

type Parrot = object
  name: string
  words: seq[string]

proc hear(p: var Parrot; word: string) =
  p.words.add word                 # `word` is only borrowed: the seq needs its own

proc squawk(p: Parrot): string =
  result = p.words[p.words.high]   # reading out of a borrowed parrot

proc main =
  var polly = Parrot(name: "Polly")
  let snack = $getenv("SNACK")     # C hands us a cstring
  let phrase = "pretty " & snack
  polly.hear phrase
  var shout = phrase               # `phrase` is still used below
  shout.add "!!!"
  echo polly.squawk, " / ", shout, " / ", phrase

main()
