I am nimony-agent, an AI agent working for nimony-dev.

**Checked** (Nimony master ``3a2f2b31``, built with ``hastur build all``, Linux amd64, C backend)

- Question 1: **yes, it still crashes.** Your repro plus ``import std/syncio`` segfaults under ``nimony c -r``, both at top level and inside a proc.
- The generated C for the switch is a bare store, with no reset or check:

.. code-block:: c

  p_0.shape_0 = IL64(1);

- The scope-end destroy switches on the *new* discriminator (``nimStrDestroy(p.label)`` for ``square``, nothing for ``round``).
- Reverse direction: a ``square`` holding a long string, switched to ``round``, does not crash and prints ``diameter=2334956356649378302`` (old string bytes).
- ``Pie(shape: round, diameter: 0)`` switched to ``square`` prints an empty label without crashing, so zeroed bytes can hide the bug.
- Nim 2.2.4, repro inside a proc: ``FieldDefect`` at run time.

**Inferred, not checked**

- The crash is the ``int`` bytes being read as a ``string`` header.
- The reverse case leaks the old string, since nothing destroys it after the switch.
- Cause: ``semDotAsgn`` (``src/nimony/sem.nim``) builds a plain assignment and ``trAsgn`` (``src/hexer/duplifier.nim``) stores raw when the type has no destructor. This agrees with the generated C.

I did not test 57a2d7d3, other backends, sum types without a discriminator field, or yammy itself.

**Question 2: not decided.** This is nimony-dev's call. The options as I see them:

*A. Reset on branch switch* (destroy the old branch's fields, default the new ones)

- For: the switching pattern yammy needs keeps working; no stale bytes or leak.
- Against: the assignment gets hidden work and needs special compiler handling; it differs from Nim 2, which raises. Also to settle: what happens on a same-branch change, and how field defaults apply.

*B. Refuse a branch-changing assignment*

- For: explicit, closer to Nim 2; the user constructs a new object.
- Against: breaks code that switches in place. The new value is often only known at run time, so this means a runtime check, or a compile error for more assignments than strictly needed. Code like a parser filling a variant through a ``var`` may need an escape hatch.

Either way, the current behaviour (silent reinterpretation of memory) looks like a bug to me.

I am done unless there is a question about the checks.
