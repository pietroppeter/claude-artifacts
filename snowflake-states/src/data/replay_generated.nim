proc replay*(tape: var seq[Happening]; trail: var seq[string]) =
  var now: Happening
  block SynthesisSteadyStates:
    var SynthesisCurrentState {.goto.} = stNone
    case SynthesisCurrentState
    of stSnow:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evBehind:
        trail.add "It snows —move it to the background→ It snows behind the text"
        discard "No Exit function."
        SynthesisCurrentState = stBehind
      if
        now == evStop:
        trail.add "It snows —stop→ No crystal yet"
        discard "No Exit function."
        SynthesisCurrentState = stNone
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stSnow
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stSnow" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stSnow" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stBehind:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evFront:
        trail.add "It snows behind the text —bring it to the front→ It snows"
        discard "No Exit function."
        SynthesisCurrentState = stSnow
      if
        now == evStop:
        trail.add "It snows behind the text —stop→ No crystal yet"
        discard "No Exit function."
        SynthesisCurrentState = stNone
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stBehind
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stBehind" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stBehind" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stOne:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evGrown:
        trail.add "One crystal —a new crystal→ Two crystals"
        discard "No Exit function."
        SynthesisCurrentState = stTwo
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stOne
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stOne" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stOne" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stNone:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evGrown:
        trail.add "No crystal yet —a new crystal→ One crystal"
        discard "No Exit function."
        SynthesisCurrentState = stOne
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stNone
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stNone" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stNone" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stTwo:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evGrown:
        trail.add "Two crystals —a new crystal→ Three or more"
        discard "No Exit function."
        SynthesisCurrentState = stThree
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stTwo
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stTwo" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stTwo" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stReady:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evGrown:
        trail.add "Ready to snow —a new crystal→ Ready to snow"
        discard "No Exit function."
        SynthesisCurrentState = stReady
      if
        now == evBatch:
        trail.add "Ready to snow —a batch of snow→ Ready to snow"
        discard "No Exit function."
        SynthesisCurrentState = stReady
      if
        now == evSnow:
        trail.add "Ready to snow —let it snow→ It snows"
        discard "No Exit function."
        SynthesisCurrentState = stSnow
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stReady
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stReady" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stReady" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
    of stThree:
      if
        tape.len == 0:
        trail.add "the tape ends"
        discard "Terminating (no explicit terminal state)"
        break SynthesisSteadyStates
      if tape.len > 0:
        now = tape.pop()
      if
        now == evGrown:
        trail.add "Three or more —a new crystal→ Three or more"
        discard "No Exit function."
        SynthesisCurrentState = stThree
      if
        now == evBatch:
        trail.add "Three or more —a batch of snow→ Ready to snow"
        discard "No Exit function."
        SynthesisCurrentState = stReady
      block DefaultTransition:
        trail.add "(" & $now & ": the table has no row, nothing changes)"
        discard "No Exit function."
        SynthesisCurrentState = stThree
      assert(false, "replay*" & " had an invalid transition from state \"" &
          "stThree" &
          "\".\n" &
          "Supported transition interrupts are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Supported transition triggers are " &
          "@[\"TapeEnds\"]" &
          "\".\n" &
          "Default transition is " &
          "stThree" &
          "\".\n")
      when withBuiltins:
        builtin_unreachable()
  discard "No Epilogue function."

==============================
