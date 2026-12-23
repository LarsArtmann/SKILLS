---
contract: libs-report/v1
module: github.com/larsartmann/cmdguard/v5
slug: cmdguard
tier: A
verdict: ADOPTED
score_leveraged: 17
score_applicable: 32
exports_total: 329
exports_used: 17
lib_tag: v5.1.0
lib_api_hash: fa0d130ba06695dea63acf57e2cf8790e51e028edee07575c8615de595cc2d38
consumer_imports_hash: b4a630e1a6c8bda7ba6455462c8bf8d2aebc895da23f19c1123c3d1110340a54
consumer_files_hash: 9c9ccce5b8b85d88a29b9e84110417503d3e792ef3226ff00ce281bb915a4228
consumer_head: 73147631897d7b04a3d957753ddcf12ea5890d25
reviewed_at: 2026-12-23T16:46:40+01:00
modules:
  - github.com/LarsArtmann/nextd
issues: []
supersedes: fa9b8325564b09b3055c0a59869b2af821e7f698
status: complete
---

<!-- Example report (tier A), filled from assets/libs-report-full.md on 2026-12-23: project nextd, library cmdguard. Not a report of nextd. -->

Tier A report: nextd imports cmdguard, so this file reviews how far the project leverages it. Verified 2026-12-23 against cmdguard v5.1.0 (the checkout is 510 commits past that tag, so the ledger counts the surface at commit `f53ac97`); freshness: see the stamp line at the end.

## Bottom line

- Verdict: ADOPTED, because 15 of the 32 applicable rows of the coverage table are not leveraged and 17 are; not UNDERUSED, since the two pieces nextd hand-writes beside cmdguard have no usable counterpart: the `completion` command (`main.go:231-266`; `rg -n 'InitDefaultCompletionCmd|Gen.*Completion' core pkg/cmdguard/v5 --glob '!*_test.go'` in the cmdguard checkout prints nothing) and the build-stamp `version` (`main.go:789`; cmdguard's own prints the application name and the version string only, `cmdguard/core/version.go:35`).
- Capabilities leveraged: 17 of 32 applicable.
- Action that matters most: make help part of the machine contract (item 1): an example and a long text on every command, then strict and draconian validation so `Build` rejects a command without them.
- Flip trigger: USED when every `no` row is leveraged or re-classed as declined with the line that says so (items 1, 2, 3, 5 and 6); items 4 and 7 carry no row and do not move the verdict.

## What the project imports

- Consumer modules (the `modules` list of the header): `github.com/LarsArtmann/nextd` (`go.mod:1`), the only `go.mod` of the project.
- Library packages imported: `github.com/larsartmann/cmdguard/v5/pkg/cmdguard/v5` (package `v5`, imported under the alias `cmdguard`).
- Import sites: `main.go:19` (`pkg/cmdguard/v5`), the only `.go` site outside tests; `go.mod:8` requires `v5.1.0`; `nextd_test.go:907`, `nextd_test.go:2347`, `nextd_test.go:2400` and `nextd_test.go:2408` name cmdguard in comments only.
- Sub-modules of the library: used none; not used `github.com/larsartmann/cmdguard/core` (the slim engine behind the wrapper, untagged: item 4), `lint` (the usage linter: item 7), `glamour` (markdown help rendering; stdout is machine-consumed), `prompts` (interactive prompts; nextd runs unattended), `spinner` (terminal spinner; no interactive output), `telemetry` (OpenTelemetry middleware; nothing to trace), `flightrecorder` (runtime execution traces; nothing is recorded), `schema` (JSON Schema of a config struct; no config file).

## Usage today

- `pkg/cmdguard/v5` (alias `cmdguard`): raw, no adapter; `buildCLI` constructs the whole tree on every call (`main.go:149-225`) because cobra roots are not safe for concurrent use (`main.go:145-148`). Options set: `WithEnvPrefix("NEXTD")`, `WithFang(false)`, `WithoutSignalHandling`, `WithoutGracefulShutdown`, `WithoutBatteries`, `WithCLIVersion` (`main.go:151-156`). Options left at default: error hints, silenced usage, the hidden `describe` command.

The three most important call sites:

1. `main.go:150`: `NewCLI` over the typed root `AppConfig` (`main.go:77-79`); its one field is the `--state` flag and, through `env:"STATE"` and `WithEnvPrefix`, the `NEXTD_STATE` variable; the five other options switch off what nextd does not want.
2. `main.go:164-211`: ten `NewCommand` calls with typed flag structs (`main.go:81-120`), `values:` enums on `--format`, `--class` and `--kind` (`main.go:91-93`), a positional contract on eight commands; `Try` queues each result and `Build` attaches them in one pass (`main.go:220`).
3. `main.go:613`: `ArgsFromContext` in `transitionCommand`; `done` and `defer` read their keys from the context and park each one (`main.go:610-620`).

## Capability coverage

One row per exported top-level declaration of `pkg/cmdguard/v5`, in the order of `go doc -all` (329 at commit `f53ac97`; 168 of them are `var` re-exports of the `core` module). nextd imports the package as `cmdguard`; the evidence cites that alias.

| `v5.ConfigExplainCommandName` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.DescriptionSchemaVersion` | const | n/a | reached only through the built-in `describe` command, which the golden test pins (`nextd_test.go:2410`) |
| `v5.DiagnosticConfigKeys` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.DiagnosticConfigParse` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.DiagnosticConfigPath` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.DiagnosticConfigSchema` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.Lenient` | const | n/a | mode constants read through the `With*Validation` options (item 1) |
| `v5.PhasePostRun` | const | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.PhasePreRun` | const | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.PhaseRun` | const | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.RedactedValue` | const | n/a | placeholder for secret-tagged values in printed config; nextd has no secret flag and prints no config (`main.go:77-120`) |
| `v5.SourceConfigFile` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.SourceDefault` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.SourceEnvironment` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.SourceFlag` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.SourceUnset` | const | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.AllOutputFormats` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.ArgsFromContext` | var | yes | `main.go:613` |
| `v5.CloneScope` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ConfigKeys` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrCommandPanic` | var | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.ErrCommandTimeout` | var | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.ErrConfigFileLoad` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrConfigFileNotFound` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrConfigFileParse` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrConfigFileRead` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrConfigNil` | var | n/a | guard sentinel of the constructors; nextd always passes the struct (`main.go:150`, `main.go:164`) |
| `v5.ErrConfigNotPointer` | var | n/a | guard sentinel of the constructors; nextd always passes the struct (`main.go:150`, `main.go:164`) |
| `v5.ErrConfigUnknownKey` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrConfigValidation` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ErrDoctorFailed` | var | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.ErrDuplicateCommand` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrFieldNotFound` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrFieldNotSettable` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrFlagInstance` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrFlagNotFound` | var | n/a | parse sentinel raised before a handler runs (AGENTS.md:528-529); no nextd code tests it |
| `v5.ErrFlagParseFailed` | var | n/a | parse sentinel raised before a handler runs (AGENTS.md:528-529); no nextd code tests it |
| `v5.ErrFormatRequiresTypedData` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.ErrInvalidArgRange` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrInvalidCommand` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrInvalidDuration` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidEmail` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidEnum` | var | n/a | raised by cmdguard at parse time; smoke run: `query --class nonsense` exits 1 and lists the allowed values |
| `v5.ErrInvalidExitCode` | var | n/a | returned by `NewExitError` for a code outside 0-255; nextd calls it nowhere (item 5) |
| `v5.ErrInvalidFilePath` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidFlagDefault` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrInvalidFlagType` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrInvalidHostPort` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidPort` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidScope` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ErrInvalidURL` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrInvalidValidatorParam` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrLogFormat` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrLogLevel` | var | n/a | sentinel of a typed flag value; nextd declares no typed flag field (`main.go:77-120`) |
| `v5.ErrMissingExample` | var | n/a | construction sentinel of strict and draconian validation (item 1); surfaced through `Build` (`main.go:220`) |
| `v5.ErrMissingHandler` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrMissingLong` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrMissingName` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrMissingShort` | var | n/a | construction sentinel of strict and draconian validation (item 1); surfaced through `Build` (`main.go:220`) |
| `v5.ErrMissingVersion` | var | n/a | returned by the built-in version commands nextd does not call (`main.go:194`) |
| `v5.ErrNegativeArgCount` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrRequiredFlag` | var | n/a | every flag field declares a default (`main.go:78-119`); none is required |
| `v5.ErrServiceConstruction` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ErrServiceNotFound` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ErrServiceRegistration` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ErrTypeConversion` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrUnknownValidator` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrUnsupportedAuditLogFormat` | var | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.ErrUnsupportedConversion` | var | n/a | construction sentinel surfaced through `Build` (`main.go:220`); no nextd code tests it |
| `v5.ErrUnsupportedFormat` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.ErrValueEmpty` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValueOutOfRange` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValuePatternMismatch` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValueTooLarge` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValueTooLong` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValueTooShort` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrValueTooSmall` | var | n/a | sentinel of a `validate` rule; no nextd code tests it (item 2 adds rules, not `errors.Is` branches) |
| `v5.ErrorCode` | var | n/a | machine error code carried in the JSON error envelope of cmdguard's output formats, which nextd does not route through (`main.go:501`) |
| `v5.ErrorHint` | var | n/a | hint text accessor for tools that render errors themselves; nextd lets cmdguard print the hint (smoke run) |
| `v5.ExitCode` | var | no | item 5: `main.go:68` hardcodes `os.Exit(1)`; the cmdguard linter reports it as CG010, and `ExitCode` is the one fold it asks for |
| `v5.FilterSetFields` | var | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.FromDuration` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.GenerateErrorReference` | var | n/a | generates the library's own `docs/ERROR_REFERENCE.md`; a consumer never calls it |
| `v5.GetBranchingFlowContext` | var | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.IsMachineReadableFormat` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.LoadConfigJSON` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.LoadConfigJSONStrict` | var | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.NewBranchingFlowContext` | var | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.NewCommandError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewConfigError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewDurationError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewEnumError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewExitError` | var | no | item 5: `errUsage` errors are plain (`main.go:126`, `watch.go:232`), so they exit 1 |
| `v5.NewFlagError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewFlagErrorWithSuggestion` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.NewFlagRegistry` | var | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.NewHostPort` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.NewScope` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.NewScopeFromInjector` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.NewScopeWithOpts` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.NewServiceError` | var | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.OutputFormatNames` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.ParseDuration` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseEmail` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseEnum` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseFilePath` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseFlagTags` | var | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.ParseHostPort` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseLogFormat` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseLogLevel` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseOutputFormat` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.ParsePort` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ParseURL` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.PortFromInt` | var | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.PromptConfirm` | var | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.PromptSelect` | var | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.PromptString` | var | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.RegisterGoDurationHandler` | var | n/a | custom flag type registration; nextd declares no custom flag type (`main.go:77-120`) |
| `v5.RegisterPlugin` | var | n/a | plugin registry for extra flag types and validators; nextd's flags use built-in types only (`main.go:77-120`) |
| `v5.RegisterTypeCodec` | var | n/a | custom flag type registration; nextd declares no custom flag type (`main.go:77-120`) |
| `v5.RegisterValidator` | var | no | item 2: `--quiet` is parsed by hand inside the handler (`watch.go:230`) |
| `v5.SetField` | var | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.SetPromptRunner` | var | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.SuggestCommand` | var | n/a | called inside cmdguard; nextd already gets the result (`nextd refreshh` suggests `refresh`, smoke run) |
| `v5.SuggestFlag` | var | n/a | called inside cmdguard; nextd already gets the result (`nextd refreshh` suggests `refresh`, smoke run) |
| `v5.ValidateConfig` | var | n/a | standalone helper to validate a config struct by hand; nextd builds its structs only through `NewCLI` and `NewCommand` (`main.go:150`, `main.go:164`) |
| `v5.WithAliases` | var | n/a | no second spelling is wanted; agents take the names from the `describe` contract (AGENTS.md:169-170) |
| `v5.WithArgs` | var | no | item 3: keys are checked inside the handler loop (`main.go:623`) |
| `v5.WithArgsPassthrough` | var | n/a | opt-out for free-form positionals; every command declares its contract or takes keys (`main.go:166-210`) |
| `v5.WithBatteries` | var | n/a | nextd opts out on purpose (`main.go:155`): the bundle adds the doctor command it declined (AGENTS.md:173); its strict-validation part is item 1 |
| `v5.WithBranchingFlowContext` | var | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.WithCLICommit` | var | n/a | feeds the styled executor's plan, which nextd switches off (`main.go:152`); `describe` carries only the version |
| `v5.WithCLILong` | var | no | item 1: the root passes a short text only (`main.go:150`) |
| `v5.WithCLIScope` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.WithCLIVersion` | var | yes | `main.go:156` |
| `v5.WithCompletion` | var | n/a | dynamic completion of positionals is not planned (TODO_LIST.md has no entry); the keys come from the local queue |
| `v5.WithConfigExplainCommand` | var | n/a | explains where each root flag value came from; nextd has one root flag whose real default is computed outside the tag (`resolveStateDir`, main.go:270), so the answer would be misleading |
| `v5.WithConfigFileLoader` | var | n/a | koanf config-file loading; nextd reads no config file (`main.go:78`) |
| `v5.WithDIExtension` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.WithDILogging` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.WithDeprecated` | var | n/a | no command is deprecated (`main.go:164-211`) |
| `v5.WithDraconianValidation` | var | no | item 1: needs an example on every leaf command (cmdguard/core/command.go:212) |
| `v5.WithEnvPrefix` | var | yes | `main.go:151` |
| `v5.WithErrorHints` | var | n/a | hints are on by default and wanted: `query --class nonsense` prints a Hint line (smoke run) |
| `v5.WithExactArgs` | var | n/a | done and defer take one or more keys since batch parking (`WithMinimumArgs`, main.go:181); no command takes exactly n |
| `v5.WithExample` | var | no | item 1: none of the 10 commands sets an example; `nextd describe` carries one only for the built-in describe command (`main.go:164-211`) |
| `v5.WithExecOption` | var | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.WithExecutor` | var | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.WithExitCodePolicy` | var | no | item 5: usage errors and failures share exit code 1 (smoke runs: `refreshh`, `done`, `done not-a-key`) |
| `v5.WithFlowContextValue` | var | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.WithFlowContextValues` | var | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.WithGracefulShutdown` | var | n/a | declined: there is no DI service to shut down (`main.go:154`) |
| `v5.WithGroup` | var | n/a | a flat list of 12 commands stays readable in `nextd --help` |
| `v5.WithGroupID` | var | n/a | a flat list of 12 commands stays readable in `nextd --help` |
| `v5.WithHelpTransform` | var | n/a | plain-text help is the contract; no markdown rendering |
| `v5.WithHidden` | var | n/a | all ten commands are public contract (pinned by `nextd_test.go:2410`) |
| `v5.WithInjectorHooks` | var | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.WithLong` | var | no | item 1: no command sets a long description (`main.go:164-211`) |
| `v5.WithMaximumArgs` | var | n/a | no command caps its key count (`main.go:605`) |
| `v5.WithMinimumArgs` | var | yes | `main.go:181` and `main.go:186` |
| `v5.WithNoArgs` | var | no | item 3: `version` takes no argument but declares no contract (`main.go:194`) |
| `v5.WithOnError` | var | n/a | the CLI has no log sink; the error prints once on stderr (`main.go:71`) |
| `v5.WithOptions` | var | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.WithOutputFormatName` | var | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.WithPlugin` | var | n/a | plugin registry for extra flag types and validators; nextd's flags use built-in types only (`main.go:77-120`) |
| `v5.WithPromptOnMissing` | var | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.WithRangeArgs` | var | n/a | no command bounds its key count (`main.go:605`) |
| `v5.WithRootCompletion` | var | n/a | completion function for root positionals; the root takes none (`nextd --help` lists commands only) |
| `v5.WithShort` | var | yes | `main.go:165` (10 calls, main.go:165-209) |
| `v5.WithSignalHandling` | var | n/a | declined: `serve` and `watch` install their own signal handling (`main.go:153`, `watch.go:238`) |
| `v5.WithSilenceErrors` | var | n/a | cobra's error printing is wanted: the error prints once on stderr |
| `v5.WithSilenceUsage` | var | n/a | silence-usage is the default (cmdguard/core/cli_options.go:64); the smoke runs print no usage dump |
| `v5.WithStrictConfigKeys` | var | n/a | strict or lenient config-file keys; nextd reads no config file (`main.go:78`) |
| `v5.WithStrictPositionalArgs` | var | yes | `main.go:166` (6 calls: main.go:166, 171, 176, 200, 205, 210) |
| `v5.WithStrictValidation` | var | no | item 1: `WithoutBatteries` leaves validation lenient (`main.go:155`; cmdguard/core/cli_options.go:144) |
| `v5.WithValidArgs` | var | n/a | the keys are dynamic (`OWNER/NAME#NUM`), no closed set |
| `v5.WithoutBatteries` | var | yes | `main.go:155` |
| `v5.WithoutDescribeCommand` | var | n/a | nextd wants the describe command; its golden test pins the output (`nextd_test.go:2410`) |
| `v5.WithoutErrorHints` | var | n/a | hints are on by default and wanted: `query --class nonsense` prints a Hint line (smoke run) |
| `v5.WithoutGracefulShutdown` | var | yes | `main.go:154` |
| `v5.WithoutSignalHandling` | var | yes | `main.go:153` |
| `v5.WithoutSilenceUsage` | var | n/a | silence-usage is the default (cmdguard/core/cli_options.go:64); the smoke runs print no usage dump |
| `v5.WithoutStrictConfigKeys` | var | n/a | strict or lenient config-file keys; nextd reads no config file (`main.go:78`) |
| `v5.WithoutStrictValidation` | var | n/a | nextd wants strict validation; item 1 turns it on |
| `v5.Add` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.AddCommand` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.AddCommands` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.AddParent` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.AuditLog` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFailedServices` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogReport` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogServiceByName` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.ConfigFromContext` | func | n/a | bridge for raw cobra subcommands that need the config; nextd's one raw command (`completion`, main.go:231) needs none |
| `v5.EnsureValid` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ExportAuditLog` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.FlagTypeConstraint` | func | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.GenerateVersionCommand` | func | n/a | prints the application name and the version string only (cmdguard/core/version.go:35); nextd's `version` prints commit, build time and Go version (`main.go:810`) |
| `v5.Get` | func | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.Invoke` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.InvokeNamed` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.MergeConfigs` | func | n/a | merges config sources; nextd has one config struct with one source (`main.go:77`) |
| `v5.OutputResult` | func | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.OutputTable` | func | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.Override` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.OverrideValue` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.Provide` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ProvideNamed` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ProvideValue` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.RecordAuditHealthCheck` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.ScopedProvider` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.Try` | func | yes | `main.go:167` (10 calls, main.go:167-211) |
| `v5.ValueOrDefault` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.AddableCommand` | type | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.AuditLogExportConfig` | type | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormat` | type | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatCSV` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatD2` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatDOT` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatHTML` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatHTMLTree` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatJSON` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatMermaid` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatNDJSON` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatPlantUML` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatTree` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.AuditLogFormatTSV` | const | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.ParseAuditLogFormat` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.BranchingFlowContext` | type | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.Builder` | type | yes | returned by `NewBuilder` (main.go:162); method `Build` (main.go:220) |
| `v5.NewBuilder` | func | yes | `main.go:162` |
| `v5.CLI` | type | yes | type named at `main.go:149`; methods `ExecuteAndExit` (main.go:71), `ExecuteWithArgs` (main.go:142), `RootCommand` (main.go:218); a test calls `Describe` (nextd_test.go:2418) |
| `v5.NewApp` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.NewCLI` | func | yes | `main.go:150` |
| `v5.Package` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.CLIDescription` | type | n/a | reached only through the built-in `describe` command, which the golden test pins (`nextd_test.go:2410`) |
| `v5.CLIOption` | type | n/a | type of the option values passed at `main.go:151-156`; never named in nextd |
| `v5.WithAuditLog` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.WithAuditMiddleware` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.WithCleanup` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.WithConfigFile` | func | n/a | koanf config-file loading; nextd reads no config file (`main.go:78`) |
| `v5.WithConfigValidation` | func | n/a | root config validation; the one root field has a computed default (`main.go:270`), nothing to validate |
| `v5.WithContextMiddleware` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.WithFang` | func | yes | `main.go:152` |
| `v5.WithFangColorScheme` | func | n/a | fang styling is off (`main.go:152`): stdout is machine-consumed |
| `v5.WithFangErrorHandler` | func | n/a | fang styling is off (`main.go:152`): stdout is machine-consumed |
| `v5.WithFangOptions` | func | n/a | fang styling is off (`main.go:152`): stdout is machine-consumed |
| `v5.WithMiddleware` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.WithOutputFormat` | func | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.WithPostFlagParse` | func | n/a | hook between flag parsing and the handlers; nextd needs none (one root flag, `main.go:77`) |
| `v5.WithRootHandler` | func | n/a | a bare `nextd` prints help and exits 0 (smoke run); the root has no work of its own |
| `v5.Command` | type | n/a | type of the values `NewCommand` returns (`main.go:164`); never named in nextd |
| `v5.ConfigExplainCommand` | func | n/a | explains where each root flag value came from; nextd has one root flag whose real default is computed outside the tag (`resolveStateDir`, main.go:270), so the answer would be misleading |
| `v5.DoctorCommand` | func | no | item 6: declined 2026-11-19 (AGENTS.md:173); the 2026-11-20 outage (`main.go:34-40`) is a check it would run |
| `v5.NewCommand` | func | yes | `main.go:164` (10 calls, main.go:164-208) |
| `v5.NewParentCommand` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.VersionCommand` | func | n/a | prints the application name and the version string only (cmdguard/core/version.go:35); nextd's `version` prints commit, build time and Go version (`main.go:810`) |
| `v5.CommandDescription` | type | n/a | reached only through the built-in `describe` command, which the golden test pins (`nextd_test.go:2410`) |
| `v5.CommandError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.CommandMetadata` | type | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.CommandOption` | type | n/a | type of the option values passed at `main.go:165`; never named in nextd |
| `v5.WithPostRunE` | func | n/a | single-phase handlers; nothing runs before or after them (`main.go:279-286`) |
| `v5.WithPreRunE` | func | n/a | single-phase handlers; nothing runs before or after them (`main.go:279-286`) |
| `v5.WithSubcommands` | func | n/a | alternative registration API; nextd registers through `Builder` and `Try` (`main.go:162-211`) |
| `v5.CompletionFunc` | type | n/a | type of the completion function; see `WithCompletion` |
| `v5.Config` | type | n/a | the library's example config with log-level and config-file flags; nextd declares its own `AppConfig` (`main.go:77`) |
| `v5.ConfigDiagnostic` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ConfigError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.ConfigExplanation` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ConfigFileLoader` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ConfigKey` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.ContextMiddleware` | type | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.TimeoutMiddleware` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.DoctorCheck` | type | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.DoctorOption` | type | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.WithDoctorCheck` | func | no | item 6: same decision as `DoctorCommand`; the engine check is the candidate (AGENTS.md:173) |
| `v5.WithDoctorGroupID` | func | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.WithDoctorLong` | func | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.WithDoctorSchemaValidator` | func | n/a | config-schema check of the doctor command; no config file (`main.go:78`) |
| `v5.WithDoctorShort` | func | n/a | option or type of the doctor command; item 6 decides whether doctor exists at all |
| `v5.Duration` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.DurationError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.Email` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.Enum` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.EnumError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.ExecOption` | type | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.Executor` | type | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.ExecutorPlan` | type | n/a | custom-executor plumbing for wrapper modules; nextd runs plain cobra (`WithFang(false)`, main.go:152) |
| `v5.ExitCodePolicy` | type | no | item 5: the type `WithExitCodePolicy` installs |
| `v5.ExitCoder` | type | n/a | interface the executor checks with `errors.As`; nextd defines no error type of its own |
| `v5.ExitError` | type | n/a | the type `NewExitError` returns (item 5); named only in `errors.As` branches nextd does not have |
| `v5.FilePath` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.FlagDescription` | type | n/a | reached only through the built-in `describe` command, which the golden test pins (`nextd_test.go:2410`) |
| `v5.FlagError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.FlagRegistry` | type | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.FlagTag` | type | n/a | building block the constructors nextd calls already run (`NewCommand`, main.go:164) |
| `v5.FlagValidator` | type | no | item 2: the type of the validator `--quiet` would register (`watch.go:108`) |
| `v5.FlowContextOption` | type | n/a | per-branch context for nested command trees; nextd's tree is flat (`main.go:164-211`) |
| `v5.HelpTransformFunc` | type | n/a | plain-text help is the contract; no markdown rendering |
| `v5.HostPort` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.KoanfLoader` | type | n/a | koanf config-file loading; nextd reads no config file (`main.go:78`) |
| `v5.NewKoanfLoader` | func | n/a | koanf config-file loading; nextd reads no config file (`main.go:78`) |
| `v5.LoadedPathReporter` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.LogFormat` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.LogLevel` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.Middleware` | type | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.AuditMiddleware` | func | n/a | audit log over DI services; nextd registers none and keeps no audit trail (single-user CLI) |
| `v5.RecoveryMiddleware` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.TimingMiddleware` | func | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.NoFlags` | type | yes | value at `main.go:179`, parameter type at `main.go:597` |
| `v5.OutputConfig` | type | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.DefaultOutputConfig` | func | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.OutputFormat` | type | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.RegisteredFormats` | func | n/a | nextd renders through go-output directly with two formats fixed by `values` tag (`main.go:91`, `main.go:501`); cmdguard's `--output` layer would advertise 16 |
| `v5.PathConfigurableLoader` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.Phase` | type | n/a | middleware wraps handlers for cross-cutting concerns; nextd has none to intercept (single-user CLI) |
| `v5.Plugin` | type | n/a | plugin registry for extra flag types and validators; nextd's flags use built-in types only (`main.go:77-120`) |
| `v5.PluginRegistrar` | type | n/a | plugin registry for extra flag types and validators; nextd's flags use built-in types only (`main.go:77-120`) |
| `v5.Port` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.PromptRunner` | type | n/a | interactive prompting; nextd runs unattended (agent sessions and a systemd timer, `main.go:203-205`) |
| `v5.ResolvedFlag` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.Scope` | type | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.RegisterInScope` | func | n/a | dependency injection: nextd registers no service, each handler builds its own config and store (`main.go:280`, `main.go:627`, `client.go:183`) |
| `v5.ServiceError` | type | n/a | error wrapper constructor or type of library internals; nextd handlers return plain errors and `errors.Join` (`main.go:619`) |
| `v5.StrictConfigKeyLoader` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |
| `v5.TypeCodec` | type | n/a | custom flag type registration; nextd declares no custom flag type (`main.go:77-120`) |
| `v5.TypeCodecFunc` | type | n/a | custom flag type registration; nextd declares no custom flag type (`main.go:77-120`) |
| `v5.URL` | type | n/a | typed flag value or its parser; nextd's flag fields are plain string, int and bool (`main.go:77-120`), and an empty `--state` or `--ui-addr` is a legal value (`main.go:78`, `main.go:107`) |
| `v5.ValidationMode` | type | n/a | mode constants read through the `With*Validation` options (item 1) |
| `v5.ValueSource` | type | n/a | config-file machinery; nextd reads no config file, state comes from one flag and one env var (`main.go:78`) |

- `yes`: nextd names the symbol outside its tests; 17 rows. Methods count on the row of their type (`CLI` also lists `Describe`, which only `nextd_test.go:2418` calls).
- `no`: the capability applies and nextd does not leverage it; 15 rows, each names its item of Ranked opportunities.
- `n/a`: 297 rows with a reason: declined on purpose with the line that says so, machinery of a feature nextd does not use (config files, DI, audit, output layer, fang), or a symbol nextd reaches only through another symbol.
- Counts for the header: `exports_total` = 329; `exports_used` = 17; `score_leveraged` = 17; `score_applicable` = 32 (17 `yes` and 15 `no` rows).

## Gaps

- `main.go:68`: `main` exits with a hardcoded `os.Exit(1)` when `buildCLI` fails, 1 line. `cmdguard.ExitCode(err)` replaces the literal. What improves: one function decides every exit code of the binary, which is what the cmdguard linter asks for (its only finding on nextd, `CG010` at `main.go:68`). Signal: none.
- `watch.go:229-235`: `--quiet` is validated by hand inside the handler, 7 lines calling the 36-line `parseQuietWindow` (`watch.go:108-143`). `RegisterValidator` plus a `validate:` tag on `WatchFlags.Quiet` (`main.go:117`) replaces the call site. What improves: a bad value is rejected at parse time, before the handler and its signal handling start (`watch.go:238`); the error names the flag and prints a hint, as `--class` does; `nextd describe` lists the rule (`cmdguard/core/describe.go:226`). Signal: none.
- `main.go:194`: `version` is the one command without a positional contract; `nextd version extra-arg` prints the build stamp and exits 0 (smoke run). `WithNoArgs()` replaces the missing option. What improves: one silently ignored argument class is gone; the run exits 1 with cobra's message. Signal: none.
- `main.go:613-625`: `done` and `defer` check each key inside the handler loop (`splitRepoKey` at `main.go:623`), so a bad key errors after the keys before it already changed the ledger (the partial-failure semantics at `main.go:605-609`). `WithArgs` with a validator that runs `splitRepoKey` over every key replaces the in-loop check, about 6 lines. What improves: a typo rejects the whole batch before any write; `done` stays irreversible. Signal: none.
- `main.go:596` and `AGENTS.md:168`: both comments name `WithExactArgs(1)`; the code uses `WithMinimumArgs(1)` (`main.go:181`, `main.go:186`). No symbol to adopt; fix the two comments. What improves: two doc lines stop misnaming the library call. Signal: none.

## Version currency

- Pinned `v5.1.0` in `go.mod:8`; newest tag `v5.1.0` (`git -C /home/lars/projects/cmdguard tag --sort=-v:refname | head -n 3` gives `v5.1.0`, `v5.0.0`, `v4.3.1`); lag 0 tags and 510 commits, from `git -C /home/lars/projects/cmdguard describe --tags --match 'v[0-9]*'` (`v5.1.0-510-gf53ac97`).
- The changelog runs ahead of the tags: `cmdguard/CHANGELOG.md:22` declares `[5.2.0] - 2026-12-09`, and `git -C /home/lars/projects/cmdguard ls-remote --tags origin 'v5*'` lists `v5.0.0` and `v5.1.0` only.

| Version                                | Type    | Notable change                                                                                                                                                           | Relevance to this project                                                                                                                                 |
| -------------------------------------- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `5.2.0` (in the changelog, no tag)     | feature | exit-code policy `WithExitCodePolicy` (`cmdguard/CHANGELOG.md:26`), testable exit seam (`cmdguard/CHANGELOG.md:34`), `pkg/testutil` harness (`cmdguard/CHANGELOG.md:41`) | item 5: `WithExitCodePolicy` is absent at `v5.1.0` (`git -C /home/lars/projects/cmdguard grep -F 'func WithExitCodePolicy' v5.1.0 -- pkg` prints nothing) |
| unreleased (510 commits past `v5.1.0`) | feature | module split into `github.com/larsartmann/cmdguard/core` (`cmdguard/CHANGELOG.md:12`, `cmdguard/docs/adr/002-core-module-split.md`)                                      | item 4: `core/` does not exist at `v5.1.0`; item 7: the `CG010` rule is absent at the tag `lint/v0.4.0`                                                   |

## Fleet argument

52 projects outside the cmdguard checkout name `github.com/larsartmann/cmdguard` in a non-test `.go` file and 46 carry a `docs/review/libs/cmdguard.md` (counted 2026-12-23 with one `rg -l -F -e 'github.com/larsartmann/cmdguard' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' /home/lars/projects` pass and `ls -d /home/lars/projects/*/docs/review/libs/cmdguard.md | wc -l`; 355 project directories in total). What those reports leverage was not read for this file, so no fleet-wide "most leverage, most miss" is claimed. nextd is ahead of its own history (0 of 10 applicable capability rows on 2026-11-17, 17 of 32 applicable declarations today); the project to copy from was not determined.

## Ranked opportunities

1. Make help part of the machine contract: `WithExample` on the ten commands (the `hintDone` text at `main.go:133` is the `done` example), `WithLong` where one line is too short, `WithCLILong` for the root, then `WithStrictValidation` and `WithDraconianValidation` so `Build` rejects a command without them (`cmdguard/core/command.go:212`). Files: `main.go`. Size: about 25 lines, 1 hour. Library improvement needed: no.
2. Reject bad values at parse time: `RegisterValidator("quiet-window", ...)` with a `validate:` tag on `--quiet` (`main.go:117`), and a `regex=` rule on the two `--repo` flags (`main.go:83`, `main.go:94`), which are matched by equality and print an empty table for a typo (`item.go:120`). Files: `main.go`, `watch.go`. Size: about 10 lines, 1 hour. Library improvement needed: no.
3. Close the positional contracts: `WithNoArgs()` on `version` (`main.go:194`) and a `WithArgs` pre-check of every key on `done` and `defer` (`main.go:181`, `main.go:186`). Files: `main.go`. Size: about 8 lines, 30 minutes. Library improvement needed: no (the second request below would remove the per-command repetition).
4. Import the slim engine `github.com/larsartmann/cmdguard/core` instead of the wrapper: nextd switches off or ignores everything the wrapper adds (`main.go:152-155`), and the library documents about 9 net-new modules for `core` against about 80 for the wrapper (`cmdguard/pkg/cmdguard/v5/doc.go:7-8`). Files: `main.go`, `go.mod`. Size: about 6 lines plus the module graph, 1 hour. Library improvement needed: the third request below (a tag that carries `core`).
5. Let one function decide every exit code: `os.Exit(cmdguard.ExitCode(err))` at `main.go:68` (the linter's `CG010`), `NewExitError(2, err)` around `errUsage` (`main.go:126`), and `WithExitCodePolicy` so usage errors exit 2; today `refreshh`, `query --class nonsense`, `done` and `done not-a-key` all exit 1 (smoke runs). Files: `main.go`, `watch.go`. Size: about 6 lines, 30 minutes. Library improvement needed: the third request below, for `WithExitCodePolicy` only.
6. Re-open `doctor` with checks that answer nextd's own failure: `DoctorCommand` with `WithDoctorCheck` for "engine binary resolves" and "state directory writable", the two facts behind the 2026-11-20 queue freeze (`main.go:34-40`); the owner declined doctor on 2026-11-19 (`AGENTS.md:173`). Files: `main.go`, `AGENTS.md`. Size: about 15 lines, 1 hour. Library improvement needed: no.
7. Run `cmdguard-lint` on nextd: the checkout's linter (`lint/v0.4.0-406-gf53ac97`, 11 rules) reports 1 finding, `CG010` at `main.go:68`; nextd runs `go vet` only (`AGENTS.md:25`, `.github/workflows/ci.yml:57`). Files: `.github/workflows/ci.yml`. Size: about 5 lines, 30 minutes. Library improvement needed: the third request below (a `lint` tag that carries `CG010`).

## Library improvements to request

- `v5.WithCompletion`: cmdguard sets completion functions but registers no shell-completion command at construction, so a consumer hand-wires cobra's emitters and keeps a direct cobra import (`main.go:22`, `main.go:231-266`, 36 lines) to avoid the lazy `InitDefaultCompletionCmd` read that raced its tests (`main.go:213-217`). Proposal: a `WithCompletionCommand()` option that registers cobra's completion command at construction, its emitters writing to `cmd.OutOrStdout()`. Issue: not filed.
- `v5.WithStrictPositionalArgs`: opt-in per command (`cmdguard/core/command_options.go:156-162`), so one command can slip (`main.go:194`). Proposal: a CLI-level option that applies it to every command without its own validator, or the default flip the comment announces. Issue: not filed.
- `v5.WithExitCodePolicy`: the changelog declares it released in `[5.2.0] - 2026-12-09` (`cmdguard/CHANGELOG.md:22`), but neither the checkout nor the remote has a `v5.2.0` tag, and the `core` split and the `CG010` rule are untagged too. Proposal: tag the release so items 4, 5 and 7 can pin a version. Issue: not filed.

## How to verify this report

The paths are absolute, so the commands run from any directory; a report inside a project uses paths relative to its root and names its own file under `docs/review/libs/`.

```bash
# import sites: expected 1 line, main.go:19 (go.mod:8 pins v5.1.0)
rg -n -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd
# qualified uses: expected 52 lines, all in main.go
rg -n 'cmdguard\.' --glob '*.go' /home/lars/projects/nextd
# API of the imported package, run in /home/lars/projects/cmdguard: expected 665 lines; 318 declarations start a line, the other 11 are the constants of the AuditLogFormat block
go doc -all ./pkg/cmdguard/v5 | wc -l
go doc -all ./pkg/cmdguard/v5 | rg -c '^(func|type|var|const) [A-Z]'
# cross-check by syntax tree (func 68, type 66, var 168, const 27): expected one stats line ending in total=329
go run /home/lars/.cache/libs-sweep/worker-p5.3/exports.go /home/lars/projects/cmdguard/pkg/cmdguard/v5 2>&1 >/dev/null
# rows of the coverage table, run in /home/lars/projects/SKILLS: expected 329
rg -c '^\| .* \| (func|type|const|var) +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md
# its yes rows: expected 17
rg -c '\| yes +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md
# its no rows: expected 15
rg -c '\| no +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md
# newest tag and distance: expected v5.1.0, v5.0.0, v4.3.1, then v5.1.0-510-gf53ac97
git -C /home/lars/projects/cmdguard tag --sort=-v:refname | head -n 3
git -C /home/lars/projects/cmdguard describe --tags --match 'v[0-9]*'
# API hash of the imported package: expected fa0d130ba06695dea63acf57e2cf8790e51e028edee07575c8615de595cc2d38
(cd /home/lars/projects/cmdguard && go doc -all ./pkg/cmdguard/v5 | sha256sum)
# consumer evidence: expected b4a630e1a6c8bda7ba6455462c8bf8d2aebc895da23f19c1123c3d1110340a54, 9c9ccce5b8b85d88a29b9e84110417503d3e792ef3226ff00ce281bb915a4228, 73147631897d7b04a3d957753ddcf12ea5890d25
rg -N -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd | sort | sha256sum
rg -l -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd | sort | while read -r f; do cat "$f"; done | sha256sum
git -C /home/lars/projects/nextd rev-parse HEAD
# behaviors of the built binary: expected exit 0, then exit 1 three times
nextd version extra-arg; echo "exit=$?"
nextd refreshh; echo "exit=$?"
nextd query --class nonsense; echo "exit=$?"
nextd done; echo "exit=$?"
# the linter, run in /home/lars/projects/cmdguard/lint: expected 1 finding, CG010 at main.go:68, exit 1
go run ./cmd/cmdguard-lint lint --dir /home/lars/projects/nextd
```

## Re-review history

| Date       | Commit                                   | Change                                                                                                                                                                                                      |
| ---------- | ---------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-12-23 | 73147631897d7b04a3d957753ddcf12ea5890d25 | first report in this format; it replaces the free-text report last changed in commit `fa9b8325564b09b3055c0a59869b2af821e7f698` (audit 2026-11-17, re-review 2026-11-18, deep-dive and adoption 2026-11-19) |

<!-- stamp: bash scripts/libs.sh fresh --stamp writes the dated re-verification line here -->
