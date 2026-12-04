package lintkit

// Rule checks one Target and reports the problems it finds.
type Rule struct {
	Name  string
	Check func(Target) []Violation
}

// Target is one file or package a Run hands to every Rule.
type Target struct {
	Path    string
	Content string
}

// Run executes every Rule against every Target and collects the results.
func Run(rules []Rule, targets []Target) Violations {
	var out Violations
	for _, t := range targets {
		for _, r := range rules {
			out = append(out, r.Check(t)...)
		}
	}
	return out
}
