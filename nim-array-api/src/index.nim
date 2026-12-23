## An array for scientific Nim: the deep dive of the array section of scipy-sklearn-nim. What an
## array library contains, memory taken seriously, the array backends of Python and what each is
## good at, the backends Nim could use, concepts as capabilities, and one library for Nim 2 and
## Nimony (spikes in src/spike, run by both compilers).
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "An array for scientific Nim"
nb.useLabStyle
nbReview(tpage = "nim-array-api", tsource = "nim-array-api/src/index.nim")

const
  mainPage = "https://pietroppeter.github.io/claude-artifacts/scipy-sklearn-nim/"
  arrayApi = "https://data-apis.org/array-api/latest/"
  dlpack = "https://dmlc.github.io/dlpack/latest/"
  scipyArrayApi = "https://github.com/scipy/scipy/blob/main/doc/source/dev/api-dev/array_api.rst"
  jaxGotchas = "https://docs.jax.dev/en/latest/notebooks/Common_Gotchas_in_JAX.html"
  pjrt = "https://github.com/openxla/xla/blob/main/xla/pjrt/c/pjrt_c_api.h"
  rpjrt = "https://r-xla.github.io/pjrt/"
  mlxc = "https://github.com/ml-explore/mlx-c"
  flambeau = "https://github.com/SciNim/flambeau"
  arrayfire = "https://github.com/bitstormGER/ArrayFire-Nim"
  onnxrt = "https://github.com/YesDrX/onnxruntime-nim"
  arraymancer = "https://github.com/mratsim/Arraymancer"
  laser = "https://github.com/numforge/laser"
  nimonyDiff = "https://github.com/nim-lang/nimony/blob/main/doc/differences.md"
  nimonyPorting = "https://github.com/nim-lang/nimony/blob/main/doc/porting.md"
  nimiboth = "https://claude.ai/artifact/1BBThfFikSxrg5Pk9KPEJc"
  marray = "https://mdhaber.github.io/marray/tutorial.html"

proc spike(name: string): string = readFile(here / "spike" / name).strip
let versions = readFile(here / "spike" / "VERSIONS.txt").splitLines
let nimonyCommit = versions[0].split(' ')[1]

# ====================================================================== top
nbText: """
# An array for scientific Nim
"""

nbLede &"""
A deep dive of the [SciPy and scikit-learn in Nim]({mainPage}) page: what the array library under
both would contain, what taking memory seriously means for it, which array backends Python has and
what each one is good at, which of them Nim can reach, and what it takes to write one library for
both Nim 2 and Nimony. Every spike on this page is one source file compiled by both.
"""

nbPrompt("Pietro", "23 Dec 2026", """
So for backend, I think we also have Flambeau, libtorch bindings, and in terms of the other Python
backends, like Jax, it has a C++ implementation that we could wrap. Let's make a deep dive also on
what taking seriously memory would mean. So the idea is that we use the concept. The idea is to
make a library that works for both Nim2 and Nimony. […] Let's make a section in which we talk about
the array stuff and see what it means, what it contains, what it needs, what are the backends.
Also, let's learn something about the backends in Python side. What are the advantages of one or
the other?
""")

nbNote(nkCareful, """
"Taking seriously memory": I read it as voice dictation of *taking Nimony seriously* (it is in the
sentence about Nim 2 and Nimony), and wrote that section. Memory, taken seriously, got a section
too, since an array library is mostly about memory.
""")

nbTldr &"""
- **One library for Nim 2 and Nimony works today**: the spikes below compile and give the same
  output with Nim 2.4.2 and Nimony ({nimonyCommit}). Nim 2.2.4 cannot compile them. Only Nimony
  checks generic bodies: it found a real bug in one of my spikes that Nim 2 compiled and ran.
- An array library is **five layers**: memory (buffers, ownership, devices), views (shape,
  strides, dtype), semantics (broadcasting, promotion, views vs copies), ~180 operations, and
  execution (loops, SIMD, threads, or a graph for a compiler). The array API standard covers the
  middle three; memory and execution are the library's own.
- Python's backends differ on **when** code runs (NumPy, CuPy, PyTorch: now; Dask, MLX: later;
  JAX: traced and compiled), **where** (CPU, CUDA, TPU, Apple) and **what is allowed** (JAX
  arrays are immutable, and inside `jit` no shape may depend on values).
- JAX itself is Python; what you can wrap is **XLA through its C API, PJRT**: build a StableHLO
  program in Nim, let a PJRT plugin compile and run it on CPU, GPU or TPU. MLX (C API), libtorch
  (flambeau, C++) and ArrayFire (C API) are the other doors.
- **Backends as static libraries work**, even Nim to Nim: Arraymancer's `float64` kernels built
  once and linked are ~3x faster to compile against, and **Nimony links them too**, without
  compiling any of Arraymancer. Two Nim runtimes collide at link time; hiding the library's
  symbols fixes it.
- **Concepts can say what a backend can do**: an `Elementwise` concept that a tracer satisfies,
  an `Indexed` one that only eager arrays do. SciPy writes this in a docs table per function; in
  Nim it is a compile error at the call.
"""

nbTocHere

# ====================================================================== layers
nbText: &"""
## What an array library contains

NumPy is several things at once, and so would a Nim array be. From the bottom up:
"""

proc layersTable(): Tabella =
  type Row = tuple[layer, what, standard, nim: string]
  let rows: seq[Row] = @[
    ("1. Memory", "a buffer of bytes: who owns it, when it is freed, its alignment, which device it lives on, pinned or mapped from a file", "out of scope", "the library's own: destructors, `ref` or a handle"),
    ("2. View", "shape, strides (in elements or bytes), offset, element type; a view shares a buffer", "shape, `ndim`, `dtype`, `device`; strides unspecified", "an object of a few fields; Arraymancer keeps shape and strides inline up to rank 7"),
    ("3. Semantics", "broadcasting, type promotion, what `a[1:3]` returns (view or copy), in-place updates, `nan`, integer overflow", "specified, with views vs copies left to the library", "compile-time promotion on `T`; documented view rules"),
    ("4. Operations", "~180 functions: element-wise, reductions, indexing, sorting, sets, linear algebra, FFT", "the whole of it", "generic procs over concepts; LAPACK, FFT bound or ported"),
    ("5. Execution", "loops over strides, fused element-wise loops, SIMD, threads, or a graph handed to a compiler (XLA, MLX)", "out of scope", "Nim loops (Arraymancer's laser), or a backend"),
    ("+ Interchange", "hand a buffer to another library without a copy", "DLPack (`__dlpack__`, `from_dlpack`)", "DLPack as a C struct; Arrow C data for frames; nimpy for NumPy")]
  tabella(rows, rownameCol = "layer"):
    optCssTheme()
    optRowStriping()
    tabHeader "The layers of an array library", "and how much of each the array API standard covers"
    colsLabel {"what": "What it is", "standard": "In the standard", "nim": "In Nim"}
    fmtMarkdown cols("what", "standard", "nim")

nbTable layersTable()

nbText: &"""
The [array API standard]({arrayApi}) says what the functions do, not how arrays are stored: it is a
contract for layers 3 and 4. SciPy and scikit-learn write against that contract; NumPy, CuPy,
PyTorch and JAX fulfil it in four very different ways underneath. A Nim library that wants
backends has to draw the same line: the concepts are the contract, the backends own memory and
execution.

### What it needs from the language

- **Generic element types** (`float32`, `float64`, `int64`, `bool`, complex): Nim generics, with
  type promotion as a compile-time function on types. The standard's runtime `dtype` still exists
  for files, Python interop and type-erased arrays: an `AnyArray` variant next to `Array[T]`.
- **Dynamic rank**: shapes known only at run time (like NumPy), with an optional static-rank type
  for code that knows its shapes.
- **Operators and indexing**: `a + b`, `a[1..3, _]`, masks, integer arrays: Nim's operators and
  `[]` overloads, plus a small macro or template DSL for slices (Arraymancer has one).
- **Destructors and moves**: the buffer is freed exactly once, views do not copy, temporaries move.
- **Concepts**: the contract between generic code and backends, the subject of the next sections.
"""

# ====================================================================== memory
nbText: &"""
## Memory, taken seriously

In Python a NumPy array is a Python object pointing at a buffer, and the garbage collector decides
when it goes. In Nim the array library decides, and that is where it can be better than NumPy
or quietly worse.

### Who owns a buffer

A buffer has one owner and any number of views. In Nim 2 the natural shape is a `ref` to a
storage object (Arraymancer's `CpuStorage` is one), with `=destroy` freeing the memory: every view
holds the `ref`, the last one to go frees it. Under ARC/ORC this is deterministic, no GC pause, no
`del`. Nimony makes `ref` **atomic** by default: views can cross threads safely, and every copy of
a view pays an atomic increment, so a kernel loop should take a raw `ptr UncheckedArray[T]` (or an
`openArray`) once and not touch the `ref` inside the loop.

### Views or copies

NumPy slicing returns views and writes through them; the standard leaves views vs copies to the
library and says code must not rely on writes through views. JAX has no writes at all. The Nim
library must pick and document a rule: views for slicing and transposes (they are just new
strides), copies when a function needs contiguous memory, and an explicit `.copy()`.

Writes need care in Nimony for another reason: it rejects a call that passes the same location as
a `var` and as a plain parameter. That is `x += x`, a line every NumPy user writes:
"""

nbFile("src/spike/alias.nim", "nim", spike("alias.nim"))
nbFile("Nim 2.4.2", "text", spike("alias.nim2.txt"))
nbFile("Nimony", "text", spike("alias.nimony.txt"))

nbText: &"""
The fix is in the library, not in the user's code: in-place operators on arrays take the right
hand side as `sink` (or read it into a temporary when the two buffers overlap), or the module
turns on `{{.feature: "lenientAliasing".}}`. Nimony is right that it is a hazard: an in-place
kernel that reads `b` while writing `a` gives wrong results when they overlap with an offset
(`a[1..^1] += a[0..^2]`), which NumPy handles with an overlap check and a temporary.

### Alignment, devices, files

- **Alignment**: SIMD loads want 32 or 64-byte aligned buffers; NumPy takes what `malloc` gives
  (usually 16 bytes). A Nim allocator can align to 64 from the start.
- **Devices**: a buffer on a GPU is not a pointer the CPU can read. The view type carries a device
  tag, and only backends that own that device touch it; moving data is explicit (`toDevice`).
- **Files**: memory-mapped arrays (`std/memfiles`), `.npy` and Arrow IPC read without copying, the
  buffer's owner being the mapping.

### Handing memory to someone else

[DLPack]({dlpack}) is how Python libraries exchange arrays without copying (`torch.from_dlpack(x)`
works on a NumPy, CuPy or JAX array): a C struct with the data pointer, device, dtype, shape and
strides, and a deleter the consumer calls when it is done. In Nim the deleter is a destructor, so
a Nim array can be handed to PyTorch or JAX (through nimpy) and back, and a DLPack tensor from
libtorch, MLX or XLA can be viewed as a Nim array. It is the one interchange format worth
supporting on day one.
"""

nbNote(nkIdea, """
NumPy cannot free a buffer before the garbage collector says so, cannot know at compile time that
two arrays alias, and cannot move a temporary into the next operation. Nim can do all three:
destructors free exactly when the last view goes, `sink` moves temporaries (`a + b + c` can reuse
the buffer of `a + b`), and Nimony's aliasing check turns a silent wrong result into a compile error.
""")

# ====================================================================== python backends
nbText: &"""
## The array backends of Python

SciPy 2.0 tests against NumPy, CuPy, PyTorch, JAX and Dask, and its developer docs
([array_api.rst]({scipyArrayApi})) are frank about where each one bites. Here they are, with the others
that scikit-learn and the array API ecosystem care about:
"""

proc pyTable(): Tabella =
  type Row = tuple[lib, runs, where, good, cost: string]
  let rows: seq[Row] = @[
    ("NumPy", "now (eager)", "CPU", "the reference: every dtype, views, the C API every compiled library is built on, `float64` everywhere", "one thread for most operations, no GPU, no autograd, every expression a new temporary"),
    ("CuPy", "now", "NVIDIA and AMD GPUs", "NumPy's API on a GPU, with SciPy-like `cupyx.scipy` kernels; custom CUDA kernels from Python", "GPU only; copies to and from the host are on you"),
    ("PyTorch", "now; `torch.compile` to fuse", "CPU, CUDA, ROCm, Apple (MPS)", "autograd, a huge ecosystem, mutable tensors, C++ library (libtorch) usable without Python", "a large dependency; MPS has no `float64`"),
    ("JAX", "traced, then compiled by XLA (`jit`)", "CPU, GPU, TPU", "`grad`, `vmap`, `jit` fuse whole programs; the fastest on accelerators for array-heavy code", "immutable arrays (`x.at[i].set(v)`), pure functions only, no shapes that depend on values inside `jit`, `float32` by default"),
    ("Dask", "lazy, in chunks", "CPU clusters, out of core", "arrays bigger than memory, parallel over cores and machines", "every value-dependent step (`unique`, `nonzero`) forces a compute; overhead per chunk"),
    ("MLX", "lazy, evaluated on demand", "Apple silicon (unified memory), now CUDA too", "no copies between CPU and GPU on a Mac; C, C++, Swift and Go APIs", "young; Apple first"),
    ("ndonnx", "builds an ONNX graph", "wherever ONNX Runtime runs", "exports array code as a model file", "only what ONNX can express"),
    ("array-api-strict", "now", "CPU", "the standard and nothing more: a test backend that fails on anything non-standard", "not for real work"),
    (&"[MArray]({marray})", "wraps any of the above", "the wrapped one's", "missing data (masks) on top of any backend; SciPy's `stats` supports it", "a wrapper, so functions must be written mask-aware")]
  tabella(rows, rownameCol = "lib"):
    optCssTheme()
    optRowStriping()
    tabHeader "Python array backends", "what SciPy and scikit-learn can run on, December 2026"
    colsLabel {"runs": "When it runs", "where": "Where", "good": "Good at", "cost": "Costs"}
    fmtMarkdown cols("lib", "good", "cost")

nbTable pyTable()

nbText: &"""
### Three lessons from SciPy's experience

1. **Compiled code runs on the CPU only.** SciPy's C, C++ and Cython kernels take NumPy memory.
   With a CuPy or PyTorch GPU array, SciPy either *delegates* to the backend's own version
   (`cupyx.scipy.special`, `torch.special`, `jax.scipy`) or raises `TypeError`. GPU support for
   special functions is why SciPy split them out as xsf, header-only C++ that compiles for CUDA too.
2. **JAX changes what a function may do.** Inside `jit`: no in-place writes (SciPy uses
   `array_api_extra.at`), no exceptions from input validation, no Python `if` on values (use
   `where`), no output shape that depends on input values ([JAX's gotchas]({jaxGotchas})).
   Compiled kernels run only through a callback (`lazy_apply`), when their output shape is known
   from the input shapes.
3. **Defaults differ.** JAX is `float32` unless told otherwise and uses TensorFloat32 matrix
   products on recent GPUs; PyTorch on Apple has no `float64`. SciPy tests only where `float64`
   exists and recommends turning on JAX's x64 mode.

SciPy records all this per function in a capabilities table (`xp_capabilities`): CPU or GPU,
which backends, "no JIT" here, "Dask not supported" there. It is documentation, checked by tests.
"""

# ====================================================================== nim backends
nbText: &"""
## Backends Nim can reach

A Nim array library needs one backend it owns (the reference, on the CPU) and can adapt to others.
What is reachable from Nim, today:
"""

proc nimTable(): Tabella =
  type Row = tuple[backend, how, gives, state: string]
  let rows: seq[Row] = @[
    ("Reference CPU (new)", "plain Nim: strided loops, SIMD, threads, BLAS/LAPACK", "the semantics: every dtype, views, `float64`, exact NumPy behaviour", "to write; the base of everything"),
    (&"[Arraymancer]({arraymancer})", "an adapter: its `Tensor[T]` is a ref storage plus shape and strides, so a zero-copy view", "its kernels ([laser]({laser}): fused loops, OpenMP, SIMD), CUDA and OpenCL tensors, autograd", "active (commits Nov 2026), last release Oct 2024"),
    (&"[flambeau]({flambeau}) (libtorch)", "Nim's C++ backend (`nim cpp`) on libtorch's C++ API", "PyTorch's kernels and autograd on CPU, CUDA, ROCm, MPS", "its README: \"not ready for general use\"; last commit Jan 2026; needs `nim cpp`"),
    ("XLA via PJRT (JAX's engine)", &"the [PJRT C API]({pjrt}): load a plugin (.so), compile a StableHLO program, run it on buffers", "JAX-class compilation and fusion on CPU, GPU, TPU, without Python", &"no Nim binding yet; R's [pjrt]({rpjrt}) package does exactly this"),
    (&"[MLX]({mlxc}) via mlx-c", "its C API: arrays, streams, lazy ops, `eval`", "Apple GPUs with unified memory (no copies), CUDA too", "mlx-c active (Dec 2026); no Nim binding yet"),
    (&"[ArrayFire]({arrayfire})", "its C API (a Nim wrapper exists)", "CPU, CUDA, OpenCL with a JIT for element-wise code", "wrapper last updated Nov 2024"),
    (&"[ONNX Runtime]({onnxrt})", "its C API (a Nim wrapper exists)", "run exported models on many devices", "inference only; wrapper from 2021")]
  tabella(rows, rownameCol = "backend"):
    optCssTheme()
    optRowStriping()
    tabHeader "Array backends from Nim", "checked 23 Dec 2026"
    colsLabel {"how": "How Nim talks to it", "gives": "What it gives", "state": "State"}
    fmtMarkdown cols("backend", "how", "gives", "state")

nbTable nimTable()

nbNote(nkNim, """
**Wrapping JAX means wrapping XLA.** JAX's own code is Python: it traces a function into a
graph (a jaxpr), lowers it to StableHLO (an MLIR dialect) and hands it to XLA through PJRT. The C++
part, XLA, is reachable through PJRT's C API, which is designed to be stable for plugins. So the
Nim side is a **tracer**: a backend whose arrays record operations instead of computing them, then
print StableHLO and give it to a PJRT plugin. That is a few thousand lines, and the next section
shows the small version of it.
""")

nbNote(nkRock, """
libtorch through flambeau needs Nim's C++ code generator, and Nimony has no C++ interop story yet
(its docs mention C++ only as a possible backend). A Nim-2-and-Nimony library should reach
backends through **C APIs** (PJRT, mlx-c, ArrayFire, DLPack), and keep libtorch as a Nim 2 only
adapter.
""")

# ====================================================================== static libraries
nbText: """
## Backends as static libraries

Your proposal: ship a backend as a compiled static library, even when both sides are Nim, so a
user links it instead of compiling its source every time. I tried it on Arraymancer: four of its
`float64` operations (a BLAS matrix product, `exp`, `sum`, LAPACK's SVD) behind a C ABI, built once
with `--app:staticlib`, then linked by a small Nim 2 program and by a Nimony one.
"""

nbFile("src/staticlib/amkernels.nim: the library", "nim", readFile(here / "staticlib" / "amkernels.nim").strip)
nbFile("src/staticlib/client_lib.nim: a Nim 2 client, no Arraymancer source", "nim", readFile(here / "staticlib" / "client_lib.nim").strip)

nbText: """
The first link failed: a Nim static library carries its own copy of Nim's runtime (`system`), and
the client has one too, so the linker found every runtime symbol twice (`multiple definition of
'allocPages_u0__system'`). `--nimMainPrefix` renames only `NimMain`. The fix is three standard
tools after the build: merge the library's objects into one (`ld -r`), make every symbol local
except the five exported ones (`objcopy --keep-global-symbols`), and archive it again. Then each
side has a private runtime and they never meet (`src/staticlib/build.sh` does all of it):
"""

nbFile("Build times on this container (src/staticlib/results.txt)", "text", readFile(here / "staticlib" / "results.txt").strip)
nbFile("Output of the client that imports Arraymancer, and of the one that links it (the same)", "text", readFile(here / "staticlib" / "out_lib.txt").strip)

nbText: """
And the part I did not expect to work so easily: **Nimony links it too.** Arraymancer is a Nim 2
library full of macros (I did not try to compile it with Nimony), but its compiled kernels are just
C symbols:
"""

nbFile("src/staticlib/client_nimony.nim", "nim", readFile(here / "staticlib" / "client_nimony.nim").strip)
nbFile("Its output, with Nimony", "text", readFile(here / "staticlib" / "out_nimony.txt").strip)

nbText: """
### My opinion: yes, for the leaves, with a generic layer on top

I agree, and the spike makes the case stronger than compile times alone:

- **Compile time.** For this four-line client, about 3x faster cold and warm, and 8k lines of
  generated C instead of 65k. In a real program that instantiates many generics the gap grows,
  because Nim 2 has no incremental compilation and re-instantiates every generic on every build.
  (Nimony compiles modules separately and caches them, so the gap may shrink there.)
- **The bridge between compilers.** A Nim 2 library (Arraymancer, flambeau with its C++ libtorch)
  built as a static library with a C ABI is usable from Nimony today. This solves the C++ problem
  above: libtorch stays behind a library built with `nim cpp`, and the Nimony side only sees C.
- **No dependency resolution for users**: Arraymancer pulls nine other Nimble packages; the library is
  one file plus BLAS and LAPACK.
- **The same library serves C, Python and Rust**, as nanuq does for Polars in the other direction.

What it costs, and how to pay it:

- **Genericity, by monomorphization.** Every exported function exists for a fixed list of
  types. That is how NumPy works too: its ufuncs are precompiled loops per dtype. Ship `float32`,
  `float64`, `int32`, `int64`, `bool`, `complex64`, `complex128`, and keep the **generic Nim source
  path** for everything else (units, dual numbers, intervals): the front end picks the compiled
  kernel when `T` is a shipped type (`when T is float64`) and the generic one otherwise.
- **No fusion across the boundary.** `exp(a) * b + c` becomes three calls and two temporaries;
  Arraymancer's fused `map_inline` with a user's expression cannot cross a C ABI. Either export the
  common fused kernels, or let the generic path (or a tracer for XLA) handle expressions.
- **Two runtimes, two allocators.** Memory allocated inside the library must be freed inside it.
  In the spike the caller owns every buffer, which is the clean rule (DLPack's deleter is the other
  way). Exceptions cannot cross either: return error codes.
- **Builds per platform**, and CPU features: build for a baseline and dispatch at run time (as
  NumPy does) or ship variants (AVX2, AVX-512, NEON).
- **The symbol step is a workaround.** Nim could do it itself: a `--app:staticlib` that keeps only
  `exportc` symbols global would be a small, useful compiler or Nimble feature.

So in the architecture of this page: the **backends are the static libraries** (an
Arraymancer-based CPU kernel library, libtorch, and the C APIs of XLA and MLX), the **concepts and
the generic front end are source**, compiled by Nim 2 and Nimony. I could not find what went wrong
with earlier attempts to ship Arraymancer as a library, so I have not compared with them.
"""

# ====================================================================== capabilities
nbText: &"""
## Concepts as capabilities

SciPy's capabilities table becomes types. Split the contract by what a backend can do: an
`Elementwise` concept (arithmetic, `maximum`, reductions to a 0-d array) that a tracer can
satisfy, and an `Indexed` one (read element `i`) that only eager arrays can. A generic function
asks for what it uses, and the compiler says which backends can run it. Two backends: `Dense`
computes, `Traced` records the computation as text, as a tracer that emits StableHLO would:
"""

nbFile("src/spike/capabilities.nim", "nim", spike("capabilities.nim"))
nbFile("Output, the same with Nim 2.4.2 and with Nimony", "text", spike("capabilities.nimony.txt"))

nbText: """
`relu` and `sumSquares` ran on both backends; on `Traced` they built a program instead of a number.
`loopMax` reads elements, so it asks for `Indexed`, and a tracer is refused at the call, by both
compilers:
"""

nbFile("src/spike/notraced.nim", "nim", spike("notraced.nim"))
nbFile("Nim 2.4.2", "text", spike("notraced.nim2.txt"))
nbFile("Nimony", "text", spike("notraced.nimony.txt"))

nbNote(nkIdea, &"""
This is SciPy's "⚠️ no JIT" turned into a compile error. A function that needs value-dependent
shapes (`unique`, `nonzero`) or element access asks for `Indexed` or `Eager`; everything written
against `Elementwise` runs on a tracer and so, one day, on XLA. In Python the same split exists, as
`array_api_extra.lazy_apply` and docstring tables.
""")

nbText: """
Neither compiler says *which* requirement failed: both answer "type mismatch" (Nim 2 lists the
candidate, Nimony says `Traced does not match constraint A`). A library can help with a
`when not (Traced is Indexed[float64])` check in its tests, or a template that tries each
requirement and names the missing one.
"""

# ====================================================================== nimony seriously
nbText: &"""
## Taking Nimony seriously

One library for both compilers is the [nimiboth]({nimiboth}) idea applied to arrays: write in the
subset both accept, put the few differences behind `when defined(nimony)` (as Nimony's own
[porting guide]({nimonyPorting}) recommends), and run both in CI. The spike of the main page shows
it works for concepts, generics and backends:
"""

nbFile("src/spike/arrayapi.nim", "nim", spike("arrayapi.nim"))
nbFile("Output, the same with Nim 2.4.2 and with Nimony", "text", spike("arrayapi.nimony.txt"))

nbText: """
### What only Nimony checks

The same concept in both compilers accepts the same types at a call. The difference is the body.
This is the first version of `loopMax` from the capabilities spike, before Nimony corrected me: it
compares elements with `<`, but nothing promised that `T` has a `<`.
"""

nbFile("src/spike/bug.nim", "nim", spike("bug.nim"))
nbFile("Nim 2.4.2: compiles and runs (seq[float64] has a `<`)", "text", spike("bug.nim2.txt"))
nbFile("Nimony: rejected where it is written", "text", spike("bug.nimony.txt"))

nbText: """
With Nim 2 the bug waits for the first element type without `<` (a complex number, say), and then
the error points inside the library. With Nimony it is the library author's error, on the line
that has it. Over 400k lines this is the reason to take Nimony seriously: Nim 2 users get the
library, and Nimony checks it.

### What changes for an array library
"""

proc diffTable(): Tabella =
  type Row = tuple[change, arrays, doing: string]
  let rows: seq[Row] = @[
    ("Generic bodies checked against concepts", "every operation a generic uses must be in a concept, `default(T)` included (`HasDefault`)", "spell concepts out in full; both compilers accept them"),
    ("`concept of` (inheritance)", "Nimony only: Nim 2's parser rejects it", "repeat the requirements, or `when defined(nimony)` around the type section"),
    ("No aliasing of `var` and plain parameters", "`x += x` is rejected", "`sink` right-hand sides or `lenientAliasing`; overlap checks in kernels"),
    ("Polymorphic accessors", "one `[]` returning `var T` instead of a `var` and a `lent` overload", "keep the two Nim 2 overloads behind `when not defined(nimony)`"),
    ("Signed overflow wraps", "same as NumPy's integer arrays", "nothing: good for compatibility"),
    ("Globals need `.sync` access", "random generator state, BLAS handles, caches", "pass generators explicitly (as NumPy's `default_rng` does), or `assumeSync`"),
    ("Exceptions are `ErrorCode` or one `ref` type", "shape and dtype errors carry no message as `ErrorCode`", "one `ref ArrayError` with a message"),
    ("Macros run as separate programs; plugins preferred", "slicing DSLs (`a[_, 1..^1]`) and Arraymancer-style macros", "templates and `[]` overloads in the core; macros only at the edges"),
    ("Implicit generics off (`proc f(x: SomeFloat)`)", "Nim 2 style signatures", "always write `[T: SomeFloat]`"),
    ("Case sensitive; `strformat` replaced", "names and messages", "consistent names; build messages with `&` and `$`"),
    ("No C++ interop yet, no package manager", "libtorch, Nimble packages", "C APIs for backends; dependencies by path in CI")]
  tabella(rows, rownameCol = "change"):
    optCssTheme()
    optRowStriping()
    tabHeader "Nimony's differences that matter for arrays", "from differences.md and porting.md, plus the spikes above"
    colsLabel {"arrays": "What it means for arrays", "doing": "What the library does"}
    fmtMarkdown cols("change", "arrays", "doing")

nbTable diffTable()

nbText: &"""
### What it costs

- **Nim 2.4 or later.** Nim 2.2.4 fails on the spike (`cannot instantiate: 'T'` in `sum`): the
  library cannot support older Nim 2 releases.
- **A pinned Nimony.** It changes daily; CI builds it from source (about five minutes) at a commit
  that is bumped on purpose. Today's is {nimonyCommit}.
- **The intersection of two languages.** No `concept of`, no macros in the core, no
  `strformat`, explicit generics, explicit `mixin` for names Nim 2 must bind late (the
  capabilities spike needs `mixin maximum`; Nimony ignores it).
- **Less help from the ecosystem on the Nimony side**: no Arraymancer, nimpy or Nimble there yet.
  The reference backend and the C-API backends must be the library's own.

## So, the array library

Putting it together, a first version would be:

1. `concepts`: `Number`, `Real`, `Elementwise[T]`, `Indexed[T]`, `Mutable[T]`, `Eager[T]`, and the
   array API's groups (creation, manipulation, linear algebra, FFT) as concepts that backends
   satisfy in part.
2. `dense`: the reference backend: owned aligned buffers, strided views, broadcasting, type
   promotion, the ~180 functions on the CPU, NumPy's random generators.
3. `dlpack`: import and export, so Nim arrays meet PyTorch, JAX, CuPy and MLX without copies.
4. Adapters, each its own module: Arraymancer (Nim 2), libtorch through flambeau (Nim 2, C++),
   then a tracer to StableHLO and PJRT, and mlx-c.
5. A conformance suite: the standard's behaviour, tested per concept, run with Nim 2.4 and Nimony.

The first two and a test suite are the "week of thread work" of the main page; the tracer and
PJRT are the most interesting next step, because they would give Nim what JAX gives Python.
"""

# ====================================================================== sources
nbText: &"""
## How this was checked

- The spikes are in `src/spike/`; `run.sh` compiles each with Nim 2.4.2 and with Nimony
  ({versions[0]}) and writes the outputs this page shows. Nim 2.2.4 was tried on `arrayapi.nim`.
- Nimony's differences and porting guide: [differences.md]({nimonyDiff}), [porting.md]({nimonyPorting}).
- SciPy's developer notes on backends: [array_api.rst]({scipyArrayApi}) (capabilities table, JAX,
  MArray, default dtypes).
- Backend states: the repositories' last commits and READMEs, 23 Dec 2026.
"""

nbSave
addToc(nb.doc.filename)

# a one-paragraph description for the artifact gallery's search (claude:search), after <title>
block:
  let path = nb.doc.filename
  const search = """<meta name="claude:search" content="A deep dive on designing an array library for the Nim programming language that compiles with both Nim 2 and Nimony: layers of an array library, memory ownership and views, Python array backends compared (NumPy, CuPy, PyTorch, JAX, Dask, MLX), backends reachable from Nim such as XLA through PJRT, and concepts as backend capabilities, with spikes run by both compilers.">"""
  writeFile(path, readFile(path).replace("</title>", "</title>\n" & search))
