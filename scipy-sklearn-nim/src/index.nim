## SciPy and scikit-learn in Nim, how much work is it? Sizes of SciPy 2.0 and scikit-learn 1.10
## measured on their sources, what they stand on, the part of SciPy scikit-learn needs, the array
## API and Nimony's checked concepts (a spike that runs), what Nim has, a repo split and an estimate.
## Build: sh deps.sh && nim r -d:release index.nim   (from this folder; writes ../index.html)
import std/[os, strutils, strformat, sequtils, algorithm]
import nimib
import tabelline, tabelline/nimib
import lib/[blocks, toc]
import lib/style as pagestyle   # (as: tabelline exports a `style` too)
import review   # tabelline's review mode, from shared/review at the root of this repository (config.nims)

let here = currentSourcePath().parentDir

nbInit
nb.doc.filename = here.parentDir / "index.html"
nb.title = "SciPy and scikit-learn in Nim: how much work?"
nb.useLabStyle
nbReview(tpage = "scipy-sklearn-nim", tsource = "scipy-sklearn-nim/src/index.nim")

const
  scipyGh = "https://github.com/scipy/scipy"
  sklearnGh = "https://github.com/scikit-learn/scikit-learn"
  notes20 = "https://github.com/scipy/scipy/blob/main/doc/source/release/2.0.0-notes.rst"
  pypiScipy = "https://pypi.org/project/scipy/#history"
  pypiSklearn = "https://pypi.org/project/scikit-learn/"
  roadmapTalk = "https://pretalx.com/compute-paris-2026/talk/RUCENH/"
  arrayApi = "https://data-apis.org/array-api/latest/"
  arrayApi2025 = "https://data-apis.org/blog/array_api_v2025_release/"
  narwhals = "https://narwhals-dev.github.io/narwhals/"
  xsf = "https://github.com/scipy/xsf"
  nimony = "https://github.com/nim-lang/nimony"
  nimonyConcepts = "https://github.com/nim-lang/nimony/blob/main/doc/language.md#concepts"
  nimonyDiff = "https://github.com/nim-lang/nimony/blob/main/doc/differences.md"
  talk = "https://pietroppeter.github.io/talk-sailing-seas-scientific-nim/"
  talkBlog = "https://pietroppeter.github.io/talk-sailing-seas-scientific-nim/blog.html"
  ddPenguins = "https://pietroppeter.github.io/talk-sailing-seas-scientific-nim/deepdive/penguins_data_stack.html"
  ddPolars = "https://pietroppeter.github.io/talk-sailing-seas-scientific-nim/deepdive/penguins_polars.html"
  ddInterop = "https://pietroppeter.github.io/talk-sailing-seas-scientific-nim/deepdive/interoperability.html"
  arraymancer = "https://github.com/mratsim/Arraymancer"
  numericalnim = "https://github.com/SciNim/numericalnim"
  datamancer = "https://github.com/SciNim/Datamancer"
  nanuq = "https://github.com/pietroppeter/nanuq"
  tabellineGh = "https://github.com/pietroppeter/tabelline"
  naffprop = "https://github.com/pietroppeter/naffprop"
  scinim = "https://github.com/SciNim"
  nimiboth = "https://claude.ai/artifact/1BBThfFikSxrg5Pk9KPEJc"
  arrayDeepDive = "https://pietroppeter.github.io/claude-artifacts/nim-array-api/"

func thousands(n: int): string = insertSep($n, ',')

type ModRow = tuple[module: string, python, compiled, tests: int]

proc readCounts(file: string): seq[ModRow] =
  for line in readFile(here / "count" / file).splitLines:
    if line.len == 0 or line.startsWith("module") or line.startsWith("#"): continue
    let f = line.split('\t')
    result.add (f[0], parseInt(f[1]), parseInt(f[2]), parseInt(f[3]))

let scipyRows = readCounts("scipy.tsv")
let sklearnRows = readCounts("sklearn.tsv")
func total(rows: seq[ModRow]): (int, int, int) =
  for r in rows: result = (result[0] + r.python, result[1] + r.compiled, result[2] + r.tests)
let (spPy, spC, spT) = total(scipyRows)
let (skPy, skC, skT) = total(sklearnRows)

# ====================================================================== top
nbText: """
# <span class="sp">SciPy</span> and <span class="sk">scikit-learn</span> in Nim: how much work?
"""

nbLede """
Before porting two of the biggest libraries of scientific Python, a measuring tape: how big they
are (counted on their sources, 23 December 2026), what they stand on, which part of SciPy
scikit-learn actually needs, what an array API with Nimony's checked concepts looks like
(a small spike that runs), what Nim already has, and a first split into repositories with an estimate.
"""

nbPrompt("Pietro", "23 Dec 2026", """
Qualcosa che voglio provare a fare, visto che avrò un sacco di token, è portare SciPy e
scikit-learn a NIM. […] entrambe saranno basate su un qualche tipo di tensore o su un qualche
tipo di data frame. Ecco, vorrei avere anche da quel punto di vista una libreria che ti dà una API
generica per l'array, tipo la NumPy array, però per questo sarebbe bello avere gli statically
checked generics, i concept new style […]. Potrebbe essere anche una cosa che non è su un solo
repository […]. Quali sono le altre dipendenze? Cioè, vediamo un attimo di capire quanta veramente
roba, quanto lavoro è.
""")

nbTldr &"""
- **SciPy** (main, just after 2.0.0rc1) has about **{spPy div 1000}k lines of Python code** (no
  docstrings, comments or tests) and **{spC div 1000}k lines of its own C, C++ and Cython**, plus
  about **430k lines of vendored libraries** (HiGHS, UNU.RAN, xsf, SuperLU, Qhull, …) and BLAS/LAPACK.
  Fortran is gone. Its submodules import each other in circles: it is one block, not fifteen.
- **scikit-learn** 1.10 has **{skPy div 1000}k lines of Python** and **{skC div 1000}k of Cython and
  C++**. It needs NumPy, SciPy, joblib, threadpoolctl and, new, **narwhals** (the dataframe part).
- scikit-learn uses a **small slice of SciPy**: sparse arrays, a dozen LAPACK calls, a few
  optimizers, ARPACK, twenty special functions and some distributions. About **60k lines**, a fifth of SciPy.
- The **array API standard** (2025.12) is about 180 functions; ~70% of the NumPy calls in SciPy and
  scikit-learn are already in it. Both libraries now write generic code against it, which is what
  Nim generics constrained by concepts are for.
- **Checked generics exist only in Nimony**: a generic body is type-checked against its concepts
  when it is declared. The spike below is one source that runs on both Nim 2.4 and Nimony (two
  backends, int and float); only Nimony rejects a mistake in a generic body that nothing calls.
  More in the [array deep dive]({arrayDeepDive}).
- Port everything: **~400k lines of Nim**, very roughly **120–160 thread-days**. A first milestone,
  "scikit-learn's core estimators on a Nim array", is **~35–50 thread-days**. Wrap the big C/C++
  libraries instead of porting them.
"""

nbTocHere

# ====================================================================== scipy 2.0
nbText: &"""
## SciPy 2.0, in a paragraph

SciPy 2.0 is not out yet, but close: **2.0.0rc1** was uploaded to [PyPI]({pypiScipy}) on
20 December 2026 (the last stable release is 1.18.1) and `main` already says `2.1.0.dev0`. The
[release notes]({notes20}) explain why it is a major version:

- **Array API support is on by default** (no more `SCIPY_ARRAY_API=1`): nearly all of `linalg` and
  `spatial.distance` and every `special` ufunc accept arrays from other libraries (PyTorch, CuPy,
  JAX…), and functions that support it are now **stricter** about their inputs. That strictness is
  the backwards-incompatible change.
- **No Fortran**: the last Fortran (ARPACK, PROPACK, QUADPACK, MINPACK, ODEPACK, FITPACK…) was
  translated to C over the 1.x series, and the BLAS/LAPACK wrappers are now C++ instead of f2py.
  This matters for a port: what is left is C, C++, Cython and Python, and C reads well into Nim.
- The sparse `*_matrix` classes are deprecated in favour of sparse **arrays**; `scipy.misc` and
  `scipy.odr` are gone; `stats.mstats` is deprecated.

The [Compute Paris 2026 talk]({roadmapTalk}) on the road to 2.0 (the same conference as your
talk) says the same two headlines: alternative array types out of experimental, and no Fortran
compiler needed.
"""

# ====================================================================== scipy size
nbText: """
## How big is SciPy

Counted with a small Nim tool (`src/count/loc.nim`) on a shallow clone of `main` from today.
*Python* is code lines only: no blank lines, comments, docstrings or tests (it agrees with
Python's own tokenizer to 0.1%). *Compiled* is non-blank C, C++, Cython and Fortran lines that
SciPy keeps in its own tree. *Tests* are Python lines under `tests/`.
"""

proc scipyTable(): Tabella =
  var rows = scipyRows.filterIt(it.python + it.compiled >= 1000)
  var small: ModRow = ("(eight small ones)", 0, 0, 0)
  for r in scipyRows:
    if r.python + r.compiled < 1000:
      small = (small.module, small.python + r.python, small.compiled + r.compiled, small.tests + r.tests)
  rows.sort(proc (a, b: ModRow): int = cmp(b.python + b.compiled, a.python + a.compiled))
  rows.add small
  tabella(rows, rownameCol = "module"):
    optCssTheme()
    optRowStriping()
    tabHeader "SciPy, by submodule", "lines of code on main, 23 Dec 2026 (2.1.0.dev0, after 2.0.0rc1)"
    tabStubhead "scipy."
    colsLabel {"python": "Python", "compiled": "C/C++/Cython", "tests": "Tests (Python)"}
    fmtInteger cols("python", "compiled", "tests")
    grandSummaryRows {"Total": agg.sum}, columns = cols("python", "compiled", "tests")
    tabSourceNote "Small ones: constants, fft, _external, conftest, fftpack, differentiate, datasets, build utils."

nbTable scipyTable()

nbNote(nkCareful, """
The compiled column overstates the work. It includes ~16k lines of docstrings kept in C++
(`_special_ufuncs_docs.cpp`, `lapack_docs.cpp`), four copies of ARPACK (single, double and
their complex versions, which one Nim generic would cover) and generated wrappers. A fair guess
is that about **130k** of the 196k are code you would write by hand.
""")

nbText: """
### What SciPy stands on

Under `subprojects/` SciPy vendors whole libraries. These are the real "other dependencies":
"""

proc vendoredTable(): Tabella =
  type Row = tuple[lib, lang: string, lines: int, used, plan: string]
  let rows: seq[Row] = @[
    ("HiGHS", "C++", 177_877, "`optimize.linprog`, `milp`: LP and MIP solver", "**wrap** (it has a C API)"),
    ("UNU.RAN", "C", 103_508, "`stats.sampling`: non-uniform random variates", "**wrap**, or skip for a long time"),
    ("xsf", "C++ (headers)", 53_042, "`special`: SciPy's special functions, split out as its own repo", "**port**: the core of `special` and `stats`"),
    ("SuperLU", "C", 51_730, "`sparse.linalg.spsolve`, `splu`", "**wrap**"),
    ("Qhull", "C", 28_623, "`spatial.ConvexHull`, `Delaunay`, `Voronoi`", "**wrap**"),
    ("ducc (FFT)", "C++", 10_949, "`fft`", "wrap, or port pocketfft-style code"),
    ("biteopt", "C++", 4_500, "`optimize.biteopt` (new in 2.0)", "port or wrap"),
    ("COBYQA, PRIMA", "Python", 6_530, "`optimize.minimize` methods", "port"),
    ("Boost.Math", "C++ (headers)", 0, "distributions and a few special functions used by `stats`", "port what is used"),
    ("BLAS / LAPACK", "external", 0, "everything in `linalg` (OpenBLAS in the wheels)", "**bind** (nimblas/nimlapack exist)"),
    ("array-api-compat/-extra", "Python", 0, "the array API shims", "replaced by the Nim array library")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "Vendored libraries and external dependencies", "non-blank lines; 0 means not counted (headers used in part, or external)"
    colsLabel {"lib": "Library", "lang": "Language", "lines": "Lines", "used": "Used by", "plan": "Port or wrap"}
    fmtInteger cols("lines")
    fmtMarkdown cols("used", "plan")

nbTable vendoredTable()

nbText: """
The in-tree classics (ARPACK, PROPACK, QUADPACK, MINPACK, ODEPACK and LSODA, FITPACK, L-BFGS-B,
TNC, DIRECT, cdflib) are already counted in SciPy's own compiled lines above: they are C
translations of Fortran now, a few thousand lines each.

### One block, not fifteen

I listed the `import`s between submodules (outside tests and docstrings). Almost every
submodule imports four to eight others, and there are cycles (`linalg` ↔ `sparse`, `special` ↔
`optimize`, `stats` → nearly everything), mostly through lazy imports inside functions:
"""

nbFile("Who imports whom inside SciPy (lazy imports included)", "text", """
cluster:       linalg spatial
constants:     -
differentiate: optimize special stats
fft:           special
integrate:     interpolate linalg optimize sparse special stats
interpolate:   integrate linalg optimize sparse spatial special stats
io:            sparse
linalg:        fft optimize sparse special stats
ndimage:       special
optimize:      linalg sparse spatial special stats
signal:        fft interpolate linalg ndimage optimize spatial special stats
sparse:        io linalg special
spatial:       constants interpolate linalg optimize sparse special stats
special:       integrate linalg optimize
stats:         differentiate fft integrate interpolate linalg ndimage optimize sparse spatial special""")

nbNote(nkIdea, &"""
SciPy's submodules are not separable libraries: splitting them into fifteen Nim repositories
would mean fifteen repos that all depend on each other. One repository for SciPy, with one Nim
module per submodule, fits it. The pieces that *are* separable are below it (the array, special
functions, BLAS/LAPACK, the vendored C libraries), and SciPy itself already split one out: [xsf]({xsf}).
""")

# ====================================================================== sklearn
nbText: &"""
## How big is scikit-learn

[scikit-learn]({pypiSklearn}) 1.10.0 is the current release; counted the same way on `main`:
"""

proc sklearnTable(): Tabella =
  var rows = sklearnRows.filterIt(it.python + it.compiled >= 1500 and it.module != "tests")
  var rest: ModRow = ("(the other 34)", 0, 0, 0)
  for r in sklearnRows:
    if r.python + r.compiled < 1500 or r.module == "tests":
      rest = (rest.module, rest.python + r.python, rest.compiled + r.compiled, rest.tests + r.tests)
  rows.sort(proc (a, b: ModRow): int = cmp(b.python + b.compiled, a.python + a.compiled))
  rows.add rest
  tabella(rows, rownameCol = "module"):
    optCssTheme()
    optRowStriping()
    tabHeader "scikit-learn, by subpackage", "lines of code on main, 23 Dec 2026 (after 1.10.0)"
    tabStubhead "sklearn."
    colsLabel {"python": "Python", "compiled": "Cython/C++", "tests": "Tests (Python)"}
    fmtInteger cols("python", "compiled", "tests")
    grandSummaryRows {"Total": agg.sum}, columns = cols("python", "compiled", "tests")
    tabSourceNote "externals is vendored code (array-api-compat and -extra, packaging): it would not be ported. svm's C++ is libsvm and liblinear: wrap them."

nbTable sklearnTable()

nbText: &"""
Its runtime dependencies (`pyproject.toml`) are five:

- **NumPy** and **SciPy**: the arrays and the numerics.
- **joblib**: parallel loops and caching. In Nim, threads (malebolgia, or Nimony's own
  `std/parfor`) and OpenMP for the hot loops.
- **threadpoolctl**: limits the BLAS threads while joblib runs its own. A setting of the BLAS
  binding.
- **narwhals** (new): a thin, dataframe-agnostic layer, so that estimators accept pandas, Polars,
  PyArrow… without depending on any. [narwhals]({narwhals}) is used in a handful of places (column
  transformer, function transformer, feature names, trees and forests). This is your *data frame*:
  a small Nim concept for "a table of named columns", with adapters for nanuq and Datamancer.

The hot loops are Cython: trees (`tree/_tree.pyx`, `_splitter.pyx`), histogram gradient boosting,
coordinate descent and SAG for linear models, k-means and DBSCAN helpers, the pairwise distance
reductions in `metrics`, k-d and ball trees. They are a natural fit for Nim: typed loops over
memory views, without the Python/Cython boundary.
"""

# ====================================================================== sklearn's scipy
nbText: """
## The part of SciPy scikit-learn needs

I collected every `from scipy… import …` and every call through `sp.`, `linalg.`, `sparse.`,
`optimize.`, `special.`, `stats.` in scikit-learn outside its tests:
"""

proc sliceTable(): Tabella =
  type Row = tuple[module, uses: string, imports: int]
  let rows: seq[Row] = @[
    ("sparse", "`csr_array`, `csc_array`, `coo_array`, `dia_array`, `lil_array`, `issparse`, `hstack`/`vstack` (and the old `*_matrix`)", 97),
    ("special", "`expit`, `logit`, `logsumexp`, `xlogy`, `gammaln`, `digamma`, `betaln`, `gammainc`, `erf`, `kv`, `gamma`, `binom`, `comb`, `factorial`, `boxcox`, `inv_boxcox`", 30),
    ("linalg", "`svd`, `eigh`, `qr`, `cholesky`, `cho_solve`, `solve`, `solve_triangular`, `lstsq`, `pinv`, `pinvh`, `norm`, `block_diag`, `get_lapack_funcs`, `cython_blas`", 32),
    ("optimize", "`minimize` (L-BFGS-B, Newton-CG, BFGS, trust-ncg), `minimize_scalar`, `root`, `linprog` (HiGHS), `linear_sum_assignment`, `approx_fprime`, line search", 22),
    ("stats", "`norm`, `expon`, `uniform`, `randint`, `bernoulli`, `chi2`, `rankdata`, `mode`, `boxcox`, `yeojohnson`, `spearmanr`, `kstest`, `gmean`, `f_oneway`, `chisquare`, `entropy`, `gaussian_kde`", 16),
    ("sparse.linalg", "`eigsh`, `svds` (ARPACK, PROPACK), `lobpcg`, `lsqr`, `LinearOperator`", 12),
    ("spatial", "`distance.cdist`, `pdist`, `squareform`, `hamming`", 10),
    ("sparse.csgraph", "`connected_components`, `shortest_path`, `minimum_spanning_tree`, `laplacian`", 8),
    ("cluster", "`hierarchy` (agglomerative clustering, dendrograms)", 3),
    ("interpolate, integrate, fft, io", "`BSpline`, `trapezoid`, `fft`/`ifft`, `loadmat` (datasets)", 5)]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "What scikit-learn imports from SciPy", "outside tests; imports = import statements naming that module"
    colsLabel {"module": "scipy.", "uses": "What", "imports": "Imports"}
    fmtMarkdown cols("uses")

nbTable sliceTable()

nbText: """
Sized against the SciPy table: the sparse array classes and sparsetools (~18k lines of today's
code), three csgraph algorithms (~3k), ARPACK in one precision plus `lsqr`, `lobpcg`, `svds`
(~8k), the LAPACK-backed `linalg` functions (~3k on top of the binding), L-BFGS-B, MINPACK's
`hybr`, the assignment problem and the line searches (~12k), twenty special functions out of
xsf (~5k), a dozen distributions and tests without `stats`' full distribution machinery (~6k),
the distance functions (~3k) and `cluster.hierarchy` (~3k). About **60k lines, a fifth of SciPy**,
plus a wrapper for HiGHS.
"""

nbNote(nkIdea, """
This is the order of work: **the array, then the slice of SciPy scikit-learn needs, then
scikit-learn's core, then the rest of SciPy**. You get something usable early (a Nim scikit-learn
that fits and predicts), and the parts of SciPy nobody asked for yet wait.
""")

# ====================================================================== the array
nbText: &"""
## The array: the array API standard and Nim concepts

### What the standard asks for

The [Python array API standard]({arrayApi}) is the common subset of NumPy, PyTorch, CuPy, JAX and
Dask that SciPy 2.0 and scikit-learn now target. The [2025.12 revision]({arrayApi2025}) is the
current one (it added `isin`, `broadcast_shapes`, `linalg.eig`, `linalg.eigvals`). Counting the
functions in its stubs:
"""

proc apiTable(): Tabella =
  type Row = tuple[group: string, n: int, examples: string]
  let rows: seq[Row] = @[
    ("Element-wise", 67, "`add`, `exp`, `log1p`, `atan2`, `isnan`, `where`-style ops, bitwise, comparisons"),
    ("Linear algebra extension", 25, "`cholesky`, `eigh`, `qr`, `svd`, `solve`, `inv`, `matrix_norm`, `eig` (new)"),
    ("Creation", 16, "`asarray`, `zeros`, `arange`, `linspace`, `eye`, `meshgrid`, `*_like`"),
    ("Manipulation", 15, "`reshape`, `concat`, `stack`, `permute_dims`, `broadcast_to`, `flip`, `repeat`"),
    ("FFT extension", 14, "`fft`, `ifft`, `rfft`, `fftfreq`, …"),
    ("Statistical", 9, "`sum`, `mean`, `std`, `var`, `max`, `cumulative_sum`, `prod`"),
    ("Data types, searching, sets, sorting, utility, indexing, info", 30, "`astype`, `result_type`, `argmax`, `nonzero`, `searchsorted`, `unique_*`, `sort`, `take`, `all`, `any`"),
    ("Linear algebra (main)", 4, "`matmul`, `tensordot`, `vecdot`, `matrix_transpose`")]
  tabella(rows, rownameCol = "group"):
    optCssTheme()
    optRowStriping()
    tabHeader "The array API standard, 2025.12", "functions in data-apis/array-api's stubs, plus the array object's operators and attributes"
    tabStubhead "Group"
    colsLabel {"n": "Functions", "examples": "For example"}
    fmtMarkdown cols("examples")
    grandSummaryRows {"Total": agg.sum}, columns = cols("n")

nbTable apiTable()

nbText: """
SciPy and scikit-learn still call NumPy directly too. Of the NumPy calls outside tests and
docstrings, about **70%** are to names in the standard (15,673 calls to 432 distinct names in
SciPy, 6,475 to 284 in scikit-learn). Much of the rest has a standard spelling under another
name (`concatenate` → `concat`, `unique` → `unique_values`, `linalg.norm` → `vector_norm`) or is
small (`dot`, `hstack`, `atleast_2d`, `diag`, `bincount`). The real extras are `einsum`,
`errstate`, `percentile`/`median`, NumPy's random generators, and Cython typed memory views.
"""

nbNote(nkNim, """
**The random numbers.** scikit-learn's `random_state` means NumPy's `RandomState` (Mersenne
Twister) and SciPy's means `default_rng` (PCG64). To compare a Nim port with the real thing
number for number, the Nim array library needs both generators bit-for-bit, with NumPy's
algorithms for normal, uniform and permutation draws. Without them, tests can only compare
statistics, not values.
""")

nbText: &"""
### How Python does generic code, and how Nim would

In SciPy 2.0 a function starts with `xp = array_namespace(x, y)` and calls `xp.exp(x)`: the
"generic" is a runtime lookup of a module, with the dtype and the device checked at run time.
In Nim the same thing is a generic constrained by a **concept**: the functions an array type must
have, checked by the compiler. Nim has had concepts for a long time; what you remember right is
that only **Nimony** (the compiler that will become Nim 3) checks them properly
([differences]({nimonyDiff})):

> `proc mygeneric[T: <ConceptHere>](...) = ...`. Generic bodies are checked at their
> declaration. Benefit: increased compile-time checking.

In Nim 2 (2.2.4 and 2.4.2, tried today) a concept constrains which types a generic *accepts*,
but the body is only checked when it is instantiated with a concrete type. In Nimony the body must
use only what the concepts promise ([concepts]({nimonyConcepts})): the generic is checked once,
for every type that will ever satisfy it.

### A spike that runs on Nim 2.4 and on Nimony

A tiny array API: a `Number` concept for the element, an `NdArray[T]` container concept, three
generic functions, and two backends that know nothing of each other: a dense array that owns its
data, and a strided view on a buffer (every other element). One source file, built with Nim 2.4.2
and with Nimony at commit {readFile(here / "spike" / "VERSIONS.txt").splitLines[0].split(' ')[1]} of today
(the [array deep dive]({arrayDeepDive}) has more spikes, and what each compiler checks):
"""

nbFile("src/spike/arrayapi.nim", "nim", readFile(here / "spike" / "arrayapi.nim").strip)
nbFile("Its output, the same with both compilers", "text", readFile(here / "spike" / "arrayapi.nimony.txt").strip)

nbText: """
What the checked compiler made me write: `default(T)` and `newSeq[T](n)` need `T` to satisfy
`HasDefault`, Nimony's concept for types with a default value. So `Number` asks for `default`
(zero is a capability too), the dense backend's `emptyLike` is `[T: HasDefault]`, and for Nim 2
the file spells out `HasDefault` itself. Nim 2.2.4 cannot compile it (`cannot instantiate: 'T'`):
the shared code needs Nim 2.4.

And here is a generic with a mistake: it adds and divides `T` values, but its concept only
promises `size` and `at`. Nothing ever calls it.
"""

nbFile("src/spike/checked.nim", "nim", readFile(here / "spike" / "checked.nim").strip)
nbFile("Nimony: rejected at the declaration", "text", readFile(here / "spike" / "checked.nimony.txt").strip)
nbFile("Nim 2.4.2: compiles and runs", "text", readFile(here / "spike" / "checked.nim2.txt").strip)

nbNote(nkIdea, """
This is the property you want for a library of 400k lines: every generic function of the array
API, of special functions and of the estimators is checked against its concepts once, and an
array type (a dense array, an Arraymancer tensor, an Arrow column, a GPU buffer) either satisfies
the concept or is told exactly what it lacks.
""")

nbNote(nkRock, &"""
Nimony moves every day: the stdlib's own `concept of` syntax needs a Nim parser no release has
(its install notes say so), the error messages list every overload they tried (the two errors
above came with 19 lines of candidates), and there is no package ecosystem yet (no Arraymancer,
nimpy or nimble packages built for it). A 400k-line port on a moving compiler is a bet. The
[nimiboth]({nimiboth}) experiment showed the other way: code in the subset that both Nim 2 and
Nimony accept.
""")

nbText: """
### A design that keeps the bet small

Most of SciPy's and scikit-learn's numerical code is not generic over the array library: it is
loops over `float64` (sometimes `float32` or complex) memory, in C or Cython. So:

1. **Kernels** take a concrete strided view: a pointer, a shape, strides and an element type
   `T` (like NumPy's C API, DLPack or Cython's typed memory views). Plain Nim, generic only over
   `T`, written in the subset Nim 2 and Nimony both accept. This is where 90% of the lines go.
2. **The public API** is generic over any array type that satisfies `NdArray[T]` (and can
   lend a strided view without copying): the array API functions, `scipy.special`'s ufuncs,
   the estimators' `fit`/`predict`. Checked by Nimony; on Nim 2 the same concepts still
   document and select overloads.
3. **Backends**: one reference dense array in the array repo; adapters for Arraymancer tensors
   and for Arrow columns (Polars, behind nanuq, keeps its data in Arrow's memory format); later GPU.

The dtype rules of the standard (type promotion, `result_type`) become compile-time functions on
types: `add(int8 array, float32 array)` has a known result type, which is checked at compile time
instead of run time.
"""

nbNote(nkNim, """
**The data frame**, the same way: a `Frame` concept (column names, a column by name as an
`NdArray` or a string column, number of rows), which is what scikit-learn asks of narwhals. nanuq
and Datamancer each get an adapter. scikit-learn's own data stays arrays.
""")

# ====================================================================== what nim has
nbText: &"""
## What Nim already has

From your talk [Sailing Seas of Scientific Nim]({talk}) ([blog post]({talkBlog})), its deep dives
on [the data stack]({ddPenguins}), [nanuq and tabelline]({ddPolars}) and
[interoperability]({ddInterop}), and the Nimble package list today:
"""

proc nimTable(): Tabella =
  type Row = tuple[lib, what, use: string]
  let rows: seq[Row] = @[
    (&"[Arraymancer]({arraymancer})", "tensors up to rank 7, BLAS/LAPACK linear algebra, k-d tree, k-means, DBSCAN, PCA, deep learning; ~29k lines; last release Oct 2024, commits in Nov 2026", "a backend (adapter), and a source for kernels; the array API layer would sit on top"),
    (&"[numericalnim]({numericalnim})", "integration, ODEs, optimization, interpolation, RBF; ~4k lines; last commit Sep 2024", "ideas and tests for `integrate`/`optimize`; too small to build on"),
    (&"[Datamancer]({datamancer}) and [nanuq]({nanuq})", "dataframes: dplyr-like in Nim; Polars through a C ABI (116 of 128 feature groups)", "the two `Frame` adapters"),
    (&"[tabelline]({tabellineGh})", "display tables after gt / Great Tables", "every table of the docs (as here)"),
    (&"[naffprop]({naffprop})", "affinity propagation in Nim, a scikit-learn estimator through nimpy; passes `check_estimator`, 1.1–2.9x faster than scikit-learn", "**the precedent**: one estimator, tested against scikit-learn, shipped as wheels"),
    ("nimblas, nimlapack (andreaferretti)", "BLAS and LAPACK bindings", "the start of the LAPACK binding, or replaced by a futhark-generated one"),
    ("impulse, fftw3, kissfft (SciNim and others)", "FFT", "`fft` until ducc is wrapped or ported"),
    ("spfun (c-blake), gsl, nlopt, mpfit", "a few special functions; wrappers of GSL, NLopt, cMPFIT", "references, or quick wrappers to compare against"),
    ("nimpy, nimlang-pypi", "Python ↔ Nim; wheels for Nim packages", "the test oracle (call the real SciPy), and a way to ship the port back to Python")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "The scientific Nim this would build on", "checked 23 Dec 2026"
    colsLabel {"lib": "Library", "what": "What it has", "use": "Role here"}
    fmtMarkdown cols("lib", "what", "use")

nbTable nimTable()

nbNote(nkRock, &"""
Your talk's rocks, still true: classic ML in Nim "is only seeds: a few algorithms, no
scikit-learn"; there is more than one tensor library; and the stack rests on a few people
(Vindaar, mratsim, Clonkk, HugoGranstrom). A port of this size would be the biggest thing in
[SciNim]({scinim}): worth telling them early, and deciding whether it lives there.
""")

# ====================================================================== repos
nbText: """
## A split into repositories

Following the layers above. The names are placeholders: you will want better ones.
"""

nbRepos(@[
  Repo(name: "nimarray", tag: "base", size: "new · ~15k lines",
       what: "The array API: concepts (`Number`, `NdArray[T]`, `Frame`), dtype promotion, a reference strided array, the ~180 functions, NumPy-compatible RNGs, a conformance suite. Nim 2 + Nimony."),
  Repo(name: "lapack bindings", tag: "wrap", size: "bind · ~4k lines",
       what: "BLAS and LAPACK (OpenBLAS), thread control (threadpoolctl). Adopt nimblas/nimlapack or regenerate with futhark."),
  Repo(name: "xsf port", tag: "base", size: "port · ~50k lines",
       what: "Special functions, mirroring SciPy's own split: gamma, beta, Bessel, erf, elliptic, orthogonal polynomials, distributions' cdfs."),
  Repo(name: "C library wrappers", tag: "wrap", size: "wrap · ~1–2k each",
       what: "HiGHS, SuperLU, Qhull, UNU.RAN, ducc: one small repo each (or one together), each with its library built from source."),
  Repo(name: "scipy port", tag: "scipy", size: "port · ~180k lines",
       what: "One module per submodule: sparse, linalg, optimize, stats, spatial, cluster, interpolate, integrate, signal, ndimage, fft, io. The sklearn slice first."),
  Repo(name: "scikit-learn port", tag: "sklearn", size: "port · ~100k lines",
       what: "Estimator concepts, pipelines, model selection, metrics, and the estimators; libsvm/liblinear wrapped. A nimpy layer can expose it to Python, as naffprop does.")])

nbNote(nkCareful, """
How the estimator API translates is the hardest design question on the scikit-learn side.
`get_params`/`set_params`, `clone`, `Pipeline` of different steps and `GridSearchCV` over dicts
of parameters are runtime reflection in Python. In Nim: parameters as plain objects (with
`fieldPairs` for introspection), estimator concepts for the generic code, and an object
hierarchy or sum type where a pipeline holds steps of different types.
""")

# ====================================================================== estimate
nbText: """
## How much work

Thread-days: one Claude thread working for a day with tests, which is how nanuq (18.6k Nim
lines in 13 active days) and tabelline (54k lines in 9 active days) were made. Numerical ports
need slower, careful checks against the reference, so I assume **~3k lines of Nim a day**,
including the tests that compare with SciPy and scikit-learn. Your reviewing time is not
included, and it will be the bottleneck.
"""

nbBars("Lines of code today, by piece of work", @[
  ("array + RNG", 15_000, 0),
  ("BLAS/LAPACK", 0, 4_000),
  ("sklearn slice", 60_000, 178_000),
  ("rest of SciPy", 190_000, 195_000),
  ("xsf (special)", 53_000, 0),
  ("scikit-learn", 124_000, 8_500)])

proc effortTable(): Tabella =
  type Row = tuple[piece, today, nim, days, depends: string]
  let rows: seq[Row] = @[
    ("1. nimarray", "a spec of ~180 functions", "12–18k", "6–10", "-"),
    ("2. BLAS/LAPACK binding", "external libraries", "3–5k", "2–3", "-"),
    ("3. SciPy slice for scikit-learn", "~60k lines + HiGHS wrapper", "45–55k", "15–20", "1, 2"),
    ("4. scikit-learn core", "~45k of its 132k", "35–45k", "12–15", "3"),
    ("**Milestone: scikit-learn core on a Nim array**", "", "**~100k**", "**~35–50**", ""),
    ("5. the rest of scikit-learn", "~85k lines", "55–65k", "18–25", "4"),
    ("6. special functions (xsf + `special`)", "~80k lines", "50–60k", "15–20", "1"),
    ("7. the rest of SciPy", "~190k lines + 4 C wrappers", "150–180k", "50–65", "3, 6"),
    ("**Everything**", "~510k lines + wrappers", "**~400k**", "**~120–160**", "")]
  tabella(rows):
    optCssTheme()
    optRowStriping()
    tabHeader "An estimate, in thread-days", "very rough: ±50%, more for the parts that need numerical care"
    colsLabel {"piece": "Piece", "today": "Source today", "nim": "Nim lines", "days": "Thread-days", "depends": "Needs"}
    fmtMarkdown cols("piece", "nim", "days")

nbTable effortTable()

nbText: """
Threads can run in parallel once the array exists: special functions, the C wrappers and the
SciPy slice do not wait for each other. So the calendar time depends on how many threads you run
and how fast you can review, not on the thread-days alone.

The tests are the other half of the work and the reason it can be trusted. SciPy has 184k lines
of tests and scikit-learn 127k: rather than porting them line by line, generate **reference values
from the real libraries** (a Python script per module writes inputs and outputs to files; or call
them through nimpy) and port the tests that check behaviour (edge cases, errors, invariants).
scikit-learn's `check_estimator` is a ready conformance suite for every estimator, as naffprop shows.
"""

nbNote(nkRock, """
Where the estimate is most likely wrong:

- **Special functions and distributions** are full of numerical subtleties (asymptotic
  expansions, cancellation, edge cases tested to the last ulp). They port slowly and need the
  reference values most.
- **NumPy behaviour** hides everywhere: broadcasting corner cases, `nan` handling, integer
  overflow, sort stability, the exact random streams. The array library carries all of it.
- **Nimony** may change under the code, and Nim 2 checks less than you want.
""")

# ====================================================================== next
nbText: """
## What I would do first

1. **The array spike, for real**: `nimarray` with the concepts, a strided reference array, 30
   functions of the standard, type promotion, and the Mersenne Twister of `RandomState`, compiled
   by both Nim 2.4 and Nimony in CI. A week of thread work; it decides the shape of everything else.
2. **One vertical slice**: `LogisticRegression` with L-BFGS-B, which needs `special.expit` and
   `logsumexp`, `optimize.minimize`, a few array functions and the estimator API. Checked against
   scikit-learn on the same data, number for number.
3. Then decide, with numbers from those two, how many threads to run on the slice of SciPy.

## How this was measured

- Sources: shallow clones of [scipy/scipy](""" & scipyGh & """) and [scikit-learn](""" & sklearnGh & """) `main`, xsf and unuran (git submodules of SciPy), data-apis/array-api, nim-lang/nimony,
  23 Dec 2026. PyPI for release dates.
- Lines: `src/count/loc.nim` (its outputs are `src/count/*.tsv`); the vendored libraries with the
  same tool.
- Imports between modules and from scikit-learn into SciPy: `grep` on import lines outside tests
  and docstring examples. NumPy names: every `np.name` outside tests and docstring examples,
  compared with the names in the 2025.12 stubs.
- The spike: `src/spike/run.sh` (Nimony built from source, Nim 2.4.2).
- The estimate is a judgement, not a measurement.
"""

nbSave
addToc(nb.doc.filename)

# a one-paragraph description for the artifact gallery's search (claude:search), after <title>
block:
  let path = nb.doc.filename
  const search = """<meta name="claude:search" content="An explainer that sizes a port of SciPy and scikit-learn to the Nim programming language: lines of code by module, vendored libraries, the part of SciPy scikit-learn uses, the Python array API standard, and Nimony checked concepts in a runnable spike. Tables and bars on graph paper, a proposed repository split and an effort estimate.">"""
  writeFile(path, readFile(path).replace("</title>", "</title>\n" & search))
