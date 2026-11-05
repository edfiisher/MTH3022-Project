# Lean graph assessment template

A Lean project for editing graphs, exploring greedy colourings and running
benchmarks. The Lean version is pinned in `lean-toolchain`; no additional Lean
packages are required.

## Getting started

1. Sign in to GitHub and select **Use this template → Create a new repository**.
   Choose your account, a repository name and **Private**, then create it.
2. In your new repository, select **Code → Codespaces → Create codespace on main**.
   Wait for setup and the initial build to finish. The configuration installs
   Lean and the VS Code Lean extension automatically.
3. Open `LeanGraphAssessment.lean`. Open the command palette with
   **Ctrl+Shift+P** (**Cmd+Shift+P** on macOS) and select
   **Lean 4: Toggle Infoview** if Infoview is hidden. Place the cursor on a
   `#eval` command to see its result, or inside a proof to see its current goal.
   Errors also appear in the editor and **Problems** panel.

## Repository structure

| Path | Contents |
| --- | --- |
| `LeanGraphAssessment.lean` | Start here: editable graph, vertex orders, evaluations and widgets. |
| `LeanGraphAssessment/Graph.lean` | `FinGraph`, vertices, colourings and graph families. |
| `LeanGraphAssessment/GreedyColouring.lean` | Greedy colouring algorithm and `runGreedy` entry point. |
| `LeanGraphAssessment/Observers.lean` | Traces, operation profiles, weighted costs and support lemmas. |
| `LeanGraphAssessment/Visualisation.lean` | Data and checks for the interactive viewer. |
| `LeanGraphAssessment/colouringStepper.js` | Viewer display and controls. |
| `Benchmarks.lean` | Native timing workloads. |
| `BenchmarkReporting/` | CSV reporting, dataset handling, metadata and reporting tests. |
| `results/` | Generated benchmark datasets; created when you run benchmarks and ignored by Git. |
| `lakefile.toml`, `lean-toolchain` | Build targets and pinned Lean version. |

## Working with the example

Edit `myGraph`, `myOrder` and `alternativeOrder` in `LeanGraphAssessment.lean`.
`FinGraph n` stores a neighbour list for each of `n` vertices. `Verts n`
abbreviates `Fin n`: vertices are numbered `0` through `n - 1`.
For example, `| 0 => [1, 2]` lists the neighbours of vertex 0. For an undirected
edge, update both endpoint lists. To change processing order, rearrange the
vertices in either order list.

Save the file and inspect the existing `#eval` commands in Infoview. They show
the resulting colourings, numbers of colours, operation profiles and costs.
Colour identifiers start at zero; `none` means uncoloured and `some k` means
colour `k`. The `by decide` checks recompute concrete properties: an edit can
make a check fail. The permutation checks require each vertex exactly once.

To open the visualisation, put the cursor on
`#widget colouringStepper with (Lean.toJson myViewer)`. In Infoview, select a
vertex order and use **Previous**, **Next** and **Reset** to replay the colouring process event by event. Expand **Vertex colour classes** to inspect exact colour identifiers.
The other two widgets show supplied path and complete graphs.

`myViewer` uses the graph and orders you edited. Its two `by decide` arguments
check that the graph is symmetric and has no loops; if either fails, check the
neighbour lists. For a textual trace, uncomment the full `view` evaluation in
the main file.

## Building and testing

Open **Terminal → New Terminal**. Run commands from the repository root, where
`lakefile.toml` lives. Lake is Lean's build tool.

```sh
lake build
lake build benchmarks
lake exe reportingTests
```

- `lake build` compiles and checks the Lean library, including the main example.
- `lake build benchmarks` compiles the native benchmark executable without
  running timing experiments.
- `lake exe reportingTests` builds and runs the reporting tests using temporary
  datasets; it does not run colouring benchmarks.

## Running benchmarks

Running the benchmark executable performs native timing experiments. It prints
operation counts, timing samples and medians, then reports the saved CSV path.
The workloads are defined in `Benchmarks.lean`; editing `myGraph` in the main
example does not change them.

```sh
lake exe benchmarks
```

The first run creates a timestamped CSV under `results/`. Later ordinary runs
append to that active dataset. To start a new active dataset and keep the old one:

```sh
lake exe benchmarks --fresh
```

To create or append to an explicitly named dataset without changing the active
dataset:

```sh
lake exe benchmarks --output results/my-experiment.csv
```

For usage help without running experiments:

```sh
lake exe benchmarks --help
```

Expand `results/` in the VS Code Explorer and open a CSV to inspect it. Right-click
the desired CSV and select **Download** to save it locally; you can then import
it into a spreadsheet or another analysis tool. Benchmark CSVs are Git-ignored,
so committing and pushing does not save them to GitHub. Download them separately
to retain them outside Codespaces, especially before deleting a Codespace.

## Saving your work

Save your files, review your changes and commit the source files you want to keep:

```sh
git status
git diff
git add LeanGraphAssessment.lean
git commit -m "Update colouring example"
git push
```

You can also create or modify other Lean modules and benchmark workloads as needed.
Add any other edited source files explicitly with `git add` before committing.
You can also commit and push using VS Code's **Source Control** panel.

After pushing and downloading any results you want to keep, open the command
palette and select **Codespaces: Stop Current Codespace**. Alternatively, visit
<https://github.com/codespaces> and choose **Stop codespace** from its menu.
Closing the browser tab alone does not immediately stop a Codespace.
