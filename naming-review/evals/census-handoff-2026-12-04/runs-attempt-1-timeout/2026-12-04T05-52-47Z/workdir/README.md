# lintkit

A tiny lint engine: every `Rule` checks each `Target` in a `Run`.

```go
vs := lintkit.Run(rules, targets)
lintkit.ReportViolations(vs)
```
