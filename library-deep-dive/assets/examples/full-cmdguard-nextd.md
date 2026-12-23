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
reviewed_at: 2026-12-23T20:25:32+01:00
modules:
  - github.com/LarsArtmann/nextd
issues: []
supersedes: fa9b8325564b09b3055c0a59869b2af821e7f698
status: complete
---

<!-- Example report (tier A), filled from assets/libs-report-full.md on 2026-12-23: project nextd, library cmdguard. Not a report of nextd; its commands use absolute paths, a report inside a project uses paths relative to its root and names its own file under docs/review/libs/. -->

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

One row per exported top-level declaration of `pkg/cmdguard/v5` that nextd uses (`yes`, 17 rows) or could use (`no`, 15 rows, each naming its item of Ranked opportunities), in the order of `go doc -all`; methods count on the row of their type (`CLI` also lists `Describe`, which only `nextd_test.go:2418` calls). The other 297 of the 329 declarations at commit `f53ac97` (168 of them `var` re-exports of the `core` module) cannot apply and sit on a group line, one per reason: declined on purpose with the line that says so, machinery of a feature nextd does not use (config files, DI, audit, output layer, fang), or a declaration nextd reaches only through another one. nextd imports the package as `cmdguard`; the evidence cites that alias.

| Symbol | Kind | Used | Evidence or reason |
| ----- | ---- | ---- | ------------------ |
| `v5.ArgsFromContext` | var | yes | `main.go:613` |
| `v5.ExitCode` | var | no | item 5: `main.go:68` hardcodes `os.Exit(1)`; the cmdguard linter reports it as CG010, and `ExitCode` is the one fold it asks for |
| `v5.NewExitError` | var | no | item 5: `errUsage` errors are plain (`main.go:126`, `watch.go:232`), so they exit 1 |
| `v5.RegisterValidator` | var | no | item 2: `--quiet` is parsed by hand inside the handler (`watch.go:230`) |
| `v5.WithArgs` | var | no | item 3: keys are checked inside the handler loop (`main.go:623`) |
| `v5.WithCLILong` | var | no | item 1: the root passes a short text only (`main.go:150`) |
| `v5.WithCLIVersion` | var | yes | `main.go:156` |
| `v5.WithDraconianValidation` | var | no | item 1: needs an example on every leaf command (cmdguard/core/command.go:212) |
| `v5.WithEnvPrefix` | var | yes | `main.go:151` |
| `v5.WithExample` | var | no | item 1: none of the 10 commands sets an example; `nextd describe` carries one only for the built-in describe command (`main.go:164-211`) |
| `v5.WithExitCodePolicy` | var | no | item 5: usage errors and failures share exit code 1 (smoke runs: `refreshh`, `done`, `done not-a-key`) |
| `v5.WithLong` | var | no | item 1: no command sets a long description (`main.go:164-211`) |
| `v5.WithMinimumArgs` | var | yes | `main.go:181` and `main.go:186` |
| `v5.WithNoArgs` | var | no | item 3: `version` takes no argument but declares no contract (`main.go:194`) |
| `v5.WithShort` | var | yes | `main.go:165` (10 calls, main.go:165-209) |
| `v5.WithStrictPositionalArgs` | var | yes | `main.go:166` (6 calls: main.go:166, 171, 176, 200, 205, 210) |
| `v5.WithStrictValidation` | var | no | item 1: `WithoutBatteries` leaves validation lenient (`main.go:155`; cmdguard/core/cli_options.go:144) |
| `v5.WithoutBatteries` | var | yes | `main.go:155` |
| `v5.WithoutGracefulShutdown` | var | yes | `main.go:154` |
| `v5.WithoutSignalHandling` | var | yes | `main.go:153` |
| `v5.Try` | func | yes | `main.go:167` (10 calls, main.go:167-211) |
| `v5.Builder` | type | yes | returned by `NewBuilder` (main.go:162); method `Build` (main.go:220) |
| `v5.NewBuilder` | func | yes | `main.go:162` |
| `v5.CLI` | type | yes | type named at `main.go:149`; methods `ExecuteAndExit` (main.go:71), `ExecuteWithArgs` (main.go:142), `RootCommand` (main.go:218); a test calls `Describe` (nextd_test.go:2418) |
| `v5.NewCLI` | func | yes | `main.go:150` |
| `v5.WithFang` | func | yes | `main.go:152` |
| `v5.DoctorCommand` | func | no | item 6: declined 2026-11-19 (AGENTS.md:173); the 2026-11-20 outage (`main.go:34-40`) is a check it would run |
| `v5.NewCommand` | func | yes | `main.go:164` (10 calls, main.go:164-208) |
| `v5.WithDoctorCheck` | func | no | item 6: same decision as `DoctorCommand`; the engine check is the candidate (AGENTS.md:173) |
| `v5.ExitCodePolicy` | type | no | item 5: the type `WithExitCodePolicy` installs |
| `v5.FlagValidator` | type | no | item 2: the type of the validator `--quiet` would register (`watch.go:108`) |
| `v5.NoFlags` | type | yes | value at `main.go:179`, parameter type at `main.go:597` |

- n/a (55): typed flag value with its parser and sentinel, custom flag type registration, the plugin registry for extra flag types and validators, and the building blocks and parse-time sentinels of flag handling; nextd's flag fields are plain string, int and bool (main.go:77-120), an empty --state or --ui-addr is a legal value (main.go:78, main.go:107) and every field declares a default (main.go:78-119), the constructors nextd calls run the building blocks themselves (NewCommand, main.go:164), cmdguard raises ErrInvalidEnum at parse time (smoke run, query --class nonsense exits 1 and lists the allowed values) and the parse sentinels before a handler runs (AGENTS.md:528-529), and no nextd code tests a sentinel with errors.Is (item 2 adds rules, not branches): `v5.Duration`, `v5.Email`, `v5.Enum`, `v5.ErrFlagNotFound`, `v5.ErrFlagParseFailed`, `v5.ErrInvalidDuration`, `v5.ErrInvalidEmail`, `v5.ErrInvalidEnum`, `v5.ErrInvalidFilePath`, `v5.ErrInvalidHostPort`, `v5.ErrInvalidPort`, `v5.ErrInvalidURL`, `v5.ErrLogFormat`, `v5.ErrLogLevel`, `v5.ErrRequiredFlag`, `v5.ErrValueEmpty`, `v5.ErrValueOutOfRange`, `v5.ErrValuePatternMismatch`, `v5.ErrValueTooLarge`, `v5.ErrValueTooLong`, `v5.ErrValueTooShort`, `v5.ErrValueTooSmall`, `v5.FilePath`, `v5.FilterSetFields`, `v5.FlagRegistry`, `v5.FlagTag`, `v5.FlagTypeConstraint`, `v5.FromDuration`, `v5.HostPort`, `v5.LogFormat`, `v5.LogLevel`, `v5.NewFlagRegistry`, `v5.NewHostPort`, `v5.ParseDuration`, `v5.ParseEmail`, `v5.ParseEnum`, `v5.ParseFilePath`, `v5.ParseFlagTags`, `v5.ParseHostPort`, `v5.ParseLogFormat`, `v5.ParseLogLevel`, `v5.ParsePort`, `v5.ParseURL`, `v5.Plugin`, `v5.PluginRegistrar`, `v5.Port`, `v5.PortFromInt`, `v5.RegisterGoDurationHandler`, `v5.RegisterPlugin`, `v5.RegisterTypeCodec`, `v5.SetField`, `v5.TypeCodec`, `v5.TypeCodecFunc`, `v5.URL`, `v5.WithPlugin`
- n/a (49): dependency injection and the audit log over its services; nextd registers no service and keeps no audit trail (single-user CLI), each handler builds its own config and store (main.go:280, main.go:627, client.go:183): `v5.AuditLog`, `v5.AuditLogExportConfig`, `v5.AuditLogFailedServices`, `v5.AuditLogFormat`, `v5.AuditLogFormatCSV`, `v5.AuditLogFormatD2`, `v5.AuditLogFormatDOT`, `v5.AuditLogFormatHTML`, `v5.AuditLogFormatHTMLTree`, `v5.AuditLogFormatJSON`, `v5.AuditLogFormatMermaid`, `v5.AuditLogFormatNDJSON`, `v5.AuditLogFormatPlantUML`, `v5.AuditLogFormatTSV`, `v5.AuditLogFormatTree`, `v5.AuditLogReport`, `v5.AuditLogServiceByName`, `v5.AuditMiddleware`, `v5.CloneScope`, `v5.EnsureValid`, `v5.ErrInvalidScope`, `v5.ErrServiceConstruction`, `v5.ErrServiceNotFound`, `v5.ErrServiceRegistration`, `v5.ErrUnsupportedAuditLogFormat`, `v5.ExportAuditLog`, `v5.Invoke`, `v5.InvokeNamed`, `v5.NewScope`, `v5.NewScopeFromInjector`, `v5.NewScopeWithOpts`, `v5.Override`, `v5.OverrideValue`, `v5.Package`, `v5.ParseAuditLogFormat`, `v5.Provide`, `v5.ProvideNamed`, `v5.ProvideValue`, `v5.RecordAuditHealthCheck`, `v5.RegisterInScope`, `v5.Scope`, `v5.ScopedProvider`, `v5.ValueOrDefault`, `v5.WithAuditLog`, `v5.WithAuditMiddleware`, `v5.WithCLIScope`, `v5.WithDIExtension`, `v5.WithDILogging`, `v5.WithInjectorHooks`
- n/a (41): config-file machinery, that is loaders, key sets, value sources, explain, merge, validation, redaction and the example Config; nextd reads no config file, state comes from one flag and one env var (main.go:78) into its own AppConfig, one struct with one source (main.go:77), built only through NewCLI and NewCommand (main.go:150, main.go:164); its one root field has a computed default (resolveStateDir, main.go:270), so there is nothing to validate and the explain command would mislead, and no flag is secret (main.go:77-120): `v5.Config`, `v5.ConfigDiagnostic`, `v5.ConfigExplainCommand`, `v5.ConfigExplainCommandName`, `v5.ConfigExplanation`, `v5.ConfigFileLoader`, `v5.ConfigKey`, `v5.ConfigKeys`, `v5.DiagnosticConfigKeys`, `v5.DiagnosticConfigParse`, `v5.DiagnosticConfigPath`, `v5.DiagnosticConfigSchema`, `v5.ErrConfigFileLoad`, `v5.ErrConfigFileNotFound`, `v5.ErrConfigFileParse`, `v5.ErrConfigFileRead`, `v5.ErrConfigUnknownKey`, `v5.ErrConfigValidation`, `v5.KoanfLoader`, `v5.LoadConfigJSON`, `v5.LoadConfigJSONStrict`, `v5.LoadedPathReporter`, `v5.MergeConfigs`, `v5.NewKoanfLoader`, `v5.PathConfigurableLoader`, `v5.RedactedValue`, `v5.ResolvedFlag`, `v5.SourceConfigFile`, `v5.SourceDefault`, `v5.SourceEnvironment`, `v5.SourceFlag`, `v5.SourceUnset`, `v5.StrictConfigKeyLoader`, `v5.ValidateConfig`, `v5.ValueSource`, `v5.WithConfigExplainCommand`, `v5.WithConfigFile`, `v5.WithConfigFileLoader`, `v5.WithConfigValidation`, `v5.WithStrictConfigKeys`, `v5.WithoutStrictConfigKeys`
- n/a (37): construction guard or sentinel and error type of library internals; nextd always passes the struct (main.go:150, main.go:164), the construction sentinels surface only through Build (main.go:220), no nextd code tests them or reads ExitError with errors.As, the handlers return plain errors and errors.Join (main.go:619), the sentinel for an exit code outside 0-255 is never returned (item 5), and a consumer never generates the library's docs/ERROR_REFERENCE.md: `v5.CommandError`, `v5.ConfigError`, `v5.DurationError`, `v5.EnumError`, `v5.ErrConfigNil`, `v5.ErrConfigNotPointer`, `v5.ErrDuplicateCommand`, `v5.ErrFieldNotFound`, `v5.ErrFieldNotSettable`, `v5.ErrFlagInstance`, `v5.ErrInvalidArgRange`, `v5.ErrInvalidCommand`, `v5.ErrInvalidExitCode`, `v5.ErrInvalidFlagDefault`, `v5.ErrInvalidFlagType`, `v5.ErrInvalidValidatorParam`, `v5.ErrMissingExample`, `v5.ErrMissingHandler`, `v5.ErrMissingLong`, `v5.ErrMissingName`, `v5.ErrMissingShort`, `v5.ErrNegativeArgCount`, `v5.ErrTypeConversion`, `v5.ErrUnknownValidator`, `v5.ErrUnsupportedConversion`, `v5.ExitCoder`, `v5.ExitError`, `v5.FlagError`, `v5.GenerateErrorReference`, `v5.NewCommandError`, `v5.NewConfigError`, `v5.NewDurationError`, `v5.NewEnumError`, `v5.NewFlagError`, `v5.NewFlagErrorWithSuggestion`, `v5.NewServiceError`, `v5.ServiceError`
- n/a (18): middleware, hook and phase for work around a handler; nextd's handlers are single-phase, nothing runs before or after them (main.go:279-286), it has no cross-cutting concern to intercept (single-user CLI) and needs no hook between flag parsing and the handlers (one root flag, main.go:77): `v5.CommandMetadata`, `v5.ContextMiddleware`, `v5.ErrCommandPanic`, `v5.ErrCommandTimeout`, `v5.Middleware`, `v5.Phase`, `v5.PhasePostRun`, `v5.PhasePreRun`, `v5.PhaseRun`, `v5.RecoveryMiddleware`, `v5.TimeoutMiddleware`, `v5.TimingMiddleware`, `v5.WithCleanup`, `v5.WithContextMiddleware`, `v5.WithMiddleware`, `v5.WithPostFlagParse`, `v5.WithPostRunE`, `v5.WithPreRunE`
- n/a (17): alternative registration API and tree plumbing; nextd registers through Builder and Try (main.go:162-211), its tree is flat (main.go:164-211), and its one raw cobra command (completion, main.go:231) needs no config from the context: `v5.Add`, `v5.AddCommand`, `v5.AddCommands`, `v5.AddParent`, `v5.AddableCommand`, `v5.BranchingFlowContext`, `v5.ConfigFromContext`, `v5.FlowContextOption`, `v5.Get`, `v5.GetBranchingFlowContext`, `v5.NewApp`, `v5.NewBranchingFlowContext`, `v5.NewParentCommand`, `v5.WithBranchingFlowContext`, `v5.WithFlowContextValue`, `v5.WithFlowContextValues`, `v5.WithSubcommands`
- n/a (16): command option no command of nextd needs; the flat list of 12 commands stays readable in nextd --help and all ten commands are public contract (golden test nextd_test.go:2410), so no group, hidden command, alias (agents take the names from the describe contract, AGENTS.md:169-170) or deprecation (main.go:164-211); the bare root prints help and exits 0 (smoke run) and takes no positional; the keys are dynamic (OWNER/NAME#NUM) and come from the local queue, so there is no closed set and dynamic completion is not planned (TODO_LIST.md has no entry), and suggestions already work inside cmdguard (nextd refreshh suggests refresh, smoke run); every command declares its contract or takes one or more keys since batch parking (WithMinimumArgs, main.go:181; main.go:166-210) and none caps or bounds its key count (main.go:605): `v5.CompletionFunc`, `v5.SuggestCommand`, `v5.SuggestFlag`, `v5.WithAliases`, `v5.WithArgsPassthrough`, `v5.WithCompletion`, `v5.WithDeprecated`, `v5.WithExactArgs`, `v5.WithGroup`, `v5.WithGroupID`, `v5.WithHidden`, `v5.WithMaximumArgs`, `v5.WithRangeArgs`, `v5.WithRootCompletion`, `v5.WithRootHandler`, `v5.WithValidArgs`
- n/a (15): output layer; nextd renders through go-output directly with two formats fixed by values tag (main.go:91, main.go:501), cmdguard's --output layer would advertise 16 formats, and the machine error code of its JSON error envelope is not routed through either: `v5.AllOutputFormats`, `v5.DefaultOutputConfig`, `v5.ErrFormatRequiresTypedData`, `v5.ErrUnsupportedFormat`, `v5.ErrorCode`, `v5.IsMachineReadableFormat`, `v5.OutputConfig`, `v5.OutputFormat`, `v5.OutputFormatNames`, `v5.OutputResult`, `v5.OutputTable`, `v5.ParseOutputFormat`, `v5.RegisteredFormats`, `v5.WithOutputFormat`, `v5.WithOutputFormatName`
- n/a (14): switch or mode constant whose wanted state is the default or is decided elsewhere; nextd switches the feature off (signal handling, serve and watch install their own, main.go:153 and watch.go:238; graceful shutdown, no service to shut down, main.go:154; the batteries bundle, main.go:155, which adds the doctor declined in AGENTS.md:173, its strict-validation part is item 1), keeps strict validation (item 1) and describe (golden test nextd_test.go:2410), reads the validation mode only through WithStrictValidation and WithDraconianValidation, and keeps cmdguard's printing (the error once on stderr, main.go:71; usage silenced by default, cmdguard/core/cli_options.go:64; hints on, query --class nonsense prints a Hint line in a smoke run): `v5.ErrorHint`, `v5.Lenient`, `v5.ValidationMode`, `v5.WithBatteries`, `v5.WithErrorHints`, `v5.WithGracefulShutdown`, `v5.WithOnError`, `v5.WithSignalHandling`, `v5.WithSilenceErrors`, `v5.WithSilenceUsage`, `v5.WithoutDescribeCommand`, `v5.WithoutErrorHints`, `v5.WithoutSilenceUsage`, `v5.WithoutStrictValidation`
- n/a (12): wrapper plumbing nextd switches off or never names; the styled executor and its fang styling are off (WithFang(false), main.go:152, stdout is machine-consumed), and the types of the option values (main.go:151-156, main.go:165) and of the values NewCommand returns (main.go:164) are never named in nextd: `v5.CLIOption`, `v5.Command`, `v5.CommandOption`, `v5.ExecOption`, `v5.Executor`, `v5.ExecutorPlan`, `v5.WithExecOption`, `v5.WithExecutor`, `v5.WithFangColorScheme`, `v5.WithFangErrorHandler`, `v5.WithFangOptions`, `v5.WithOptions`
- n/a (10): generated description, help and version text; the descriptions surface only through the built-in describe command, which the golden test pins (nextd_test.go:2410), plain-text help is the contract so nothing renders or transforms it as markdown, the styled executor that would consume the commit stamp is off (main.go:152, describe carries only the version), and the built-in version commands nextd does not call (main.go:194) print the application name and the version string only (cmdguard/core/version.go:35) where nextd's version prints commit, build time and Go version (main.go:810): `v5.CLIDescription`, `v5.CommandDescription`, `v5.DescriptionSchemaVersion`, `v5.ErrMissingVersion`, `v5.FlagDescription`, `v5.GenerateVersionCommand`, `v5.HelpTransformFunc`, `v5.VersionCommand`, `v5.WithCLICommit`, `v5.WithHelpTransform`
- n/a (7): option or type of the doctor command, its config-schema check included (nextd has no config file, main.go:78); item 6 decides whether doctor exists at all: `v5.DoctorCheck`, `v5.DoctorOption`, `v5.ErrDoctorFailed`, `v5.WithDoctorGroupID`, `v5.WithDoctorLong`, `v5.WithDoctorSchemaValidator`, `v5.WithDoctorShort`
- n/a (6): interactive prompting; nextd runs unattended (agent sessions and a systemd timer, main.go:203-205): `v5.PromptConfirm`, `v5.PromptRunner`, `v5.PromptSelect`, `v5.PromptString`, `v5.SetPromptRunner`, `v5.WithPromptOnMissing`

## Gaps

- `main.go:68`: `main` exits with a hardcoded `os.Exit(1)` when `buildCLI` fails, 1 line. `cmdguard.ExitCode(err)` replaces the literal. What improves: one function decides every exit code of the binary, which is what the cmdguard linter asks for (its only finding on nextd, `CG010` at `main.go:68`). Signal: none.
- `watch.go:229-235`: `--quiet` is validated by hand inside the handler, 7 lines calling the 36-line `parseQuietWindow` (`watch.go:108-143`). `RegisterValidator` plus a `validate:` tag on `WatchFlags.Quiet` (`main.go:117`) replaces the call site. What improves: a bad value is rejected at parse time, before the handler and its signal handling start (`watch.go:238`); the error names the flag and prints a hint, as `--class` does; `nextd describe` lists the rule (`cmdguard/core/describe.go:226`). Signal: none.
- `main.go:194`: `version` is the one command without a positional contract; `nextd version extra-arg` prints the build stamp and exits 0 (smoke run). `WithNoArgs()` replaces the missing option. What improves: one silently ignored argument class is gone; the run exits 1 with cobra's message. Signal: none.
- `main.go:613-625`: `done` and `defer` check each key inside the handler loop (`splitRepoKey` at `main.go:623`), so a bad key errors after the keys before it already changed the ledger (the partial-failure semantics at `main.go:605-609`). `WithArgs` with a validator that runs `splitRepoKey` over every key replaces the in-loop check, about 6 lines. What improves: a typo rejects the whole batch before any write; `done` stays irreversible. Signal: none.
- `main.go:596` and `AGENTS.md:168`: both comments name `WithExactArgs(1)`; the code uses `WithMinimumArgs(1)` (`main.go:181`, `main.go:186`). No symbol to adopt; fix the two comments. What improves: two doc lines stop misnaming the library call. Signal: none.

## Version currency

- Pinned `v5.1.0` in `go.mod:8`; newest tag `v5.1.0` (`git -C /home/lars/projects/cmdguard tag --sort=-v:refname | head -n 3` gives `v5.1.0`, `v5.0.0`, `v4.3.1`); lag 0 tags and 510 commits, from `git -C /home/lars/projects/cmdguard describe --tags --match 'v[0-9]*'` (`v5.1.0-510-gf53ac97`).
- The changelog runs ahead of the tags: `cmdguard/CHANGELOG.md:22` declares `[5.2.0] - 2026-12-09`, and `git -C /home/lars/projects/cmdguard ls-remote --tags origin 'v5*'` lists `v5.0.0` and `v5.1.0` only.

| Version | Type | Notable change | Relevance to this project |
| --- | --- | --- | --- |
| `5.2.0` (in the changelog, no tag) | feature | exit-code policy `WithExitCodePolicy` (`cmdguard/CHANGELOG.md:26`), testable exit seam (`cmdguard/CHANGELOG.md:34`), `pkg/testutil` harness (`cmdguard/CHANGELOG.md:41`) | item 5: `WithExitCodePolicy` is absent at `v5.1.0` (`git -C /home/lars/projects/cmdguard grep -F 'func WithExitCodePolicy' v5.1.0 -- pkg` prints nothing) |
| unreleased (510 commits past `v5.1.0`) | feature | module split into `github.com/larsartmann/cmdguard/core` (`cmdguard/CHANGELOG.md:12`, `cmdguard/docs/adr/002-core-module-split.md`) | item 4: `core/` does not exist at `v5.1.0`; item 7: the `CG010` rule is absent at the tag `lint/v0.4.0` |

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

```bash
# import sites: expected 1 line, main.go:19 (go.mod:8 pins v5.1.0); qualified uses: expected 52 lines, all in main.go
rg -n -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd; rg -n 'cmdguard\.' --glob '*.go' /home/lars/projects/nextd
# API of the imported package, run in /home/lars/projects/cmdguard: expected 665 lines, then 318 (the declarations that start a line; the other 11 are the constants of the AuditLogFormat block), then one stats line ending in total=329 (func 68, type 66, var 168, const 27)
go doc -all ./pkg/cmdguard/v5 | wc -l; go doc -all ./pkg/cmdguard/v5 | rg -c '^(func|type|var|const) [A-Z]'
go run /home/lars/.cache/libs-sweep/worker-p5.3/exports.go /home/lars/projects/cmdguard/pkg/cmdguard/v5 2>&1 >/dev/null
# ledger of this file, run in /home/lars/projects/SKILLS: expected 32 table rows (yes and no), then 297 names on the group lines, then 17 yes rows and 15 no rows
rg -c '^\| .* \| (yes|no) +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md; rg -o '^- n/a \([0-9]+\): .*' library-deep-dive/assets/examples/full-cmdguard-nextd.md | rg -o '`[^`]+`' | wc -l
rg -c '\| yes +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md; rg -c '\| no +\| ' library-deep-dive/assets/examples/full-cmdguard-nextd.md
# newest tags, then the distance, then the API hash of the imported package: expected v5.1.0, v5.0.0, v4.3.1, then v5.1.0-510-gf53ac97, then fa0d130ba06695dea63acf57e2cf8790e51e028edee07575c8615de595cc2d38
git -C /home/lars/projects/cmdguard tag --sort=-v:refname | head -n 3; git -C /home/lars/projects/cmdguard describe --tags --match 'v[0-9]*'; (cd /home/lars/projects/cmdguard && go doc -all ./pkg/cmdguard/v5 | sha256sum)
# consumer evidence, in this order the import lines, the files and HEAD: expected b4a630e1a6c8bda7ba6455462c8bf8d2aebc895da23f19c1123c3d1110340a54, 9c9ccce5b8b85d88a29b9e84110417503d3e792ef3226ff00ce281bb915a4228, 73147631897d7b04a3d957753ddcf12ea5890d25
rg -N -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd | sort | sha256sum; rg -l -F 'github.com/larsartmann/cmdguard' --glob '*.go' /home/lars/projects/nextd | sort | while read -r f; do cat "$f"; done | sha256sum; git -C /home/lars/projects/nextd rev-parse HEAD
# behaviors of the built binary: expected exit 0, then exit 1 three times
nextd version extra-arg; echo "exit=$?"; nextd refreshh; echo "exit=$?"; nextd query --class nonsense; echo "exit=$?"; nextd done; echo "exit=$?"
# the linter, run in /home/lars/projects/cmdguard/lint: expected 1 finding, CG010 at main.go:68, exit 1
go run ./cmd/cmdguard-lint lint --dir /home/lars/projects/nextd
```

## Re-review history

| Date | Commit | Change |
| --- | --- | --- |
| 2026-12-23 | 73147631897d7b04a3d957753ddcf12ea5890d25 | first report in this format; it replaces the free-text report last changed in commit `fa9b8325564b09b3055c0a59869b2af821e7f698` (audit 2026-11-17, re-review 2026-11-18, deep-dive and adoption 2026-11-19) |

<!-- stamp: bash scripts/libs.sh fresh --stamp writes the dated re-verification line here -->
