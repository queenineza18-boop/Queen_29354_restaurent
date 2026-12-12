# Innovation

The Phase 0 choice and its justification are in
[`docs/innovation/innovation.md`](../docs/innovation/innovation.md).

This folder holds the working tool: source files, connection steps and
screenshots of the tool reading the live PDB.

| Item | Content |
|---|---|
| `README.md` | What the tool does, tool and version, how to connect, how to run |
| `src/` | Source files of the tool |
| `screenshots/` | The tool running against the PDB |

Rules:

- The tool reads and calls the database only through the PL/SQL objects; it
  never bypasses the Phase VI triggers.
- No passwords or connection strings in the repository. Use placeholders
  such as `<your_password>`.
