package lintkit

import "fmt"

// Violation is one problem a Rule found in a Target during a Run.
type Violation struct {
	Rule    string
	Target  string
	Message string
}

// Violations is what a Run produces, in the order the Rules reported them.
type Violations []Violation

// CountViolations returns how many Violations one Rule contributed.
func (v Violations) CountViolations(rule string) int {
	n := 0
	for _, x := range v {
		if x.Rule == rule {
			n++
		}
	}
	return n
}

// ReportViolations prints every Violation, one per line.
func ReportViolations(v Violations) {
	for _, x := range v {
		fmt.Printf("%s: %s: %s\n", x.Target, x.Rule, x.Message)
	}
}
