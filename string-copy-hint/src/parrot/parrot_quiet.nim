## 🦜 Polly, quietly: same tricks, no hidden copies.

proc getenv(name: cstring): cstring {.importc, header: "<stdlib.h>".}

type Parrot = object
  name: string
  words: seq[string]

proc hear(p: var Parrot; word: sink string) =
  p.words.add word                 # the caller hands the word over: a move

proc squawk(p: Parrot): lent string =
  p.words[p.words.high]            # lend it, don't copy it

proc main =
  var polly = Parrot(name: "Polly")
  var phrase = "pretty "
  phrase.add getenv("SNACK")       # append the cstring straight in
  let shout = phrase & "!!!"       # built fresh anyway: not a copy
  echo shout, " / ", phrase
  polly.hear phrase                # last use of `phrase`: moved
  echo polly.squawk

main()
