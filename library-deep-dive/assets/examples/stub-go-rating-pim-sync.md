---
contract: libs-report/v1
module: github.com/larsartmann/go-rating
slug: go-rating
tier: C
lib_tag: none
reviewed_at: 2026-12-23T22:19:43+01:00
supersedes: 4b83b71cc37f77ef6e7987895a9cd26c77ecaaa2
status: complete
---

# go-rating: not used here

## Why this project does not use it

Rating algorithms behind one contract (Elo, Glicko, Glicko-2, TrueSkill, OpenSkill, WHR, Bradley-Terry, Plackett-Luce) is not part of this project and nothing hand-writes it.

## Evidence

| Check        | Command                                                                                                                                                  | Result                                       |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| Not imported | `rg -n -i -F -e 'github.com/larsartmann/go-rating' --glob '*.go' --glob 'go.mod' .`                                                                      | no match in 262 Go files and 1 go.mod file   |
| No signal    | `rg -n -e '(?i)\belo\b\|glicko\|trueskill\|openskill\|bradley.terry\|plackett' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' .`           | no match                                     |

Both commands were re-run on 2026-12-23 by the script; a reader re-runs them from the project root.

## When this changes

The project records pairwise outcomes (player versus player, agent versus agent) and ranks by them; wait for the first tag

The library becomes an adoption case when a signal fires; the stub is then replaced by a candidate report.

## If the need appears

Never when: No outcome data exists (collision counts, merge verdicts without a recorded winner), or a sort or an average score is the need.
Covered by: nothing first-party.

## Open issues

none: https://github.com/LarsArtmann/go-rating/issues
