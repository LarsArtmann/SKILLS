# Domain Language

A **Unified Language** for `lintkit` — shared across Customer, Product Owner, Developer, and AI.

## Glossary

| Term     | Definition                                                     | Context                          |
| -------- | -------------------------------------------------------------- | -------------------------------- |
| Rule     | One named check; it inspects a Target                          | `Rule` in `lintkit.go`           |
| Target   | One file or package handed to every Rule                       | `Target` in `lintkit.go`         |
| Run      | One pass of every Rule over every Target                       | `Run` in `lintkit.go`            |
| Baseline | The stored result of an earlier Run, used to tell new from old | planned, not built yet           |
