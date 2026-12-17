# The conflicts protocol

How the R package `jupyter.conflicted` tells a Jupyter frontend which
conflicts [conflicted](https://conflicted.r-lib.org/) would report in the
kernel, and how the frontend asks R to resolve one. The R package and the
frontend extensions that implement this protocol, starting with
[jupyterlab-r-conflicted](https://github.com/r-jupyter/jupyterlab-r-conflicted),
are released separately: this document is the contract between them.

The protocol says what the conflicts are, not how to show them. What a
conflict is, and what resolving it does, is decided in R, by conflicted:
the frontend has no rules of its own.

## Transport

The state of a kernel's conflicts is a
[comm](https://jupyter-client.readthedocs.io/en/latest/messaging.html#custom-messages)
to the target `r-jupyter.conflicted`, opened by R when jupyter.conflicted
loads. There is one comm for each kernel at a time.

- **R never waits for the frontend.** It sends the state when it changes,
  after a top-level expression, whether or not a frontend is listening.
- **No cell output.** Comm messages are not outputs, so the state leaves
  nothing in the notebook.
- **Every frontend connected to the kernel** receives the comm. A frontend
  without the extension closes it: R ignores that, and keeps sending to the
  others, as long as the kernel passes messages on a comm a frontend has
  closed.
- **A new comm replaces the state.** R opens a new comm with the whole
  state, and closes the previous one, when a frontend announces the
  protocol (see "Pages opened later"). A frontend keeps the state of the
  latest comm, and ignores messages on earlier ones.

## Versions

R opens the comm with the version of the protocol it speaks, in `version`.
A frontend that doesn't know that version shows nothing for the kernel, and
closes the comm with `{"reason": "unsupported-version", "versions": [...]}`,
the versions it speaks.

Fields a side doesn't know are ignored, so adding an optional field doesn't
need a new version. A change that an older side would misunderstand does.

## Version 1

### The state

R opens the comm with:

```json
{
  "version": 1,
  "active": true,
  "attach": "library(conflicted)",
  "conflicts": [
    {
      "name": "filter",
      "packages": ["dplyr", "stats"],
      "declarations": [
        "conflicted::conflicts_prefer(dplyr::filter)",
        "conflicted::conflicts_prefer(stats::filter)"
      ]
    }
  ],
  "resolved": [
    {"name": "select", "package": "dplyr", "others": ["MASS"]}
  ]
}
```

| Field | Type | Meaning |
| --- | --- | --- |
| `version` | integer | The protocol version, `1`. |
| `active` | boolean | Whether conflicted is attached. Until then, conflicts don't error: R uses the function of the first package, which masks the others. |
| `attach` | string | The R code that attaches conflicted, as a user would write it in a notebook. |
| `conflicts` | array | The unresolved conflicts, sorted by name, as `conflicted::conflict_scout()` reports them, whether or not conflicted is attached. Empty when there are none. |
| `resolved` | array | Optional. The conflicts that a preference resolved, sorted by name. Empty until conflicted is attached. |

Each conflict:

| Field | Type | Meaning |
| --- | --- | --- |
| `name` | string | The name of the function, or other object. |
| `packages` | array of strings | The packages that export it, in conflicted's order: the order of the search path, so that before conflicted is attached, the first masks the others. |
| `declarations` | array of strings | For each package, the R code that declares the preference, as a user would write it in a notebook. |

Each resolved conflict:

| Field | Type | Meaning |
| --- | --- | --- |
| `name` | string | The name of the function, or other object. |
| `package` | string | The package whose function R uses. |
| `others` | array of strings | The other attached packages that have it. |

R doesn't say where the preference comes from, the notebook or a request of
the frontend.

### Updating the state

When the state changes, R sends the whole state on the comm:

```json
{"method": "update", "active": true, "conflicts": [], "resolved": []}
```

`active`, `conflicts` and `resolved` replace the frontend's. R checks for changes after
each top-level expression, and sends an update only when the state has
changed.

### Preferring a function

The frontend asks R to resolve a conflict, for the rest of the session:

```json
{"method": "prefer", "name": "filter", "package": "dplyr"}
```

R calls `conflicted::conflicts_prefer(dplyr::filter)`, only if `filter` is
an unresolved conflict and `dplyr` one of its packages: the frontend can't
make R run anything else. R then sends the state, if it changed, and the
result:

```json
{"method": "preferred", "name": "filter", "package": "dplyr"}
```

or, when R refused or conflicted failed:

```json
{"method": "error", "name": "filter", "package": "MASS", "message": "..."}
```

`message` is plain text, for the user. Messages from frontends reach R only
between cells: a request made while a cell runs is handled when it ends.

A preference made this way lives in the kernel only. To keep it with the
notebook, a frontend can instead write the conflict's declaration in a
cell, and run it: that needs nothing from this protocol.

## The choice, in the cell's output

When a cell fails because a function is ambiguous, R displays the choice in
the cell's output, just before the error, with the MIME type
`application/vnd.r-jupyter.conflicted.ambiguity+json`:

```json
{
  "version": 1,
  "name": "filter",
  "packages": ["dplyr", "stats"],
  "titles": ["Keep or drop rows that match a condition", "Linear Filtering on a Time Series"],
  "declarations": [
    "conflicted::conflicts_prefer(dplyr::filter)",
    "conflicted::conflicts_prefer(stats::filter)"
  ]
}
```

`titles` are the titles of the packages' help pages, `""` when there is
none. The bundle has `text/plain` too, for frontends without the extension.
R displays it only when a frontend announces this protocol (see "Pages
opened later").

The output is a record: it carries no comm, and choosing a package goes
through the kernel's comm, as from the explorer, or writes the declaration
in the notebook. A frontend lets the user choose only while the output's
kernel still reports the conflict.

## Lifecycle

- **Restart and shutdown.** A frontend forgets a kernel's state when the
  kernel restarts, dies or shuts down. A restarted kernel sends a new state
  once jupyter.conflicted is loaded again.
- **Pages opened later** don't see the comm opened before they connected. A
  frontend with
  [jupyterlab-frontend-capabilities](https://github.com/r-jupyter/jupyterlab-frontend-capabilities)
  announces this protocol, under the name of its comm target,
  `r-jupyter.conflicted`, with the versions it speaks: R then opens a new
  comm with the state, and closes the old one.
