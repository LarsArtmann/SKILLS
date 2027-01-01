#!/usr/bin/env bash
# reply.sh — one owner-run command for a threaded reply (2026-12-31, #10).
# Chains probe → export → spec rewrite → stage: the three networked steps run
# as inboxclean under sudo (this wrapper is run by the owner directly, never
# by an agent shell), the spec rewrite (reply_spec.go) is offline and runs as
# the calling user. A thread that lives in the other mailbox aborts in the
# helper with exit 3 BEFORE any drafts.create call — nothing is staged.
# Doctrine and derived-facts meaning: gmail-drafts/SKILL.md
# "Threaded reply in one step".
set -euo pipefail

die() {
	echo "ERROR: $*" >&2
	exit 1
}
usage() {
	echo "usage: reply.sh --account main|work --spec <one-entry-spec.json> --from-domain <d> --subject <base> [--after <date>] [--outdir <dir>]" >&2
	echo "       the spec carries body_formal/body_informal; the helper picks one by the sender's register" >&2
	echo "       and rewrites entry 0 to to/from/subject/headers/body before staging" >&2
	exit 2
}

REPO_SCRIPTS=/home/lars/projects/SKILLS/gmail-drafts/scripts
ACCOUNT="" SPEC="" DOMAIN="" SUBJECT="" AFTER="" OUTDIR=""
while (($#)); do
	case $1 in
	--account)
		[[ $# -ge 2 ]] || usage
		ACCOUNT=$2
		shift 2
		;;
	--spec)
		[[ $# -ge 2 ]] || usage
		SPEC=$2
		shift 2
		;;
	--from-domain)
		[[ $# -ge 2 ]] || usage
		DOMAIN=$2
		shift 2
		;;
	--subject)
		[[ $# -ge 2 ]] || usage
		SUBJECT=$2
		shift 2
		;;
	--after)
		[[ $# -ge 2 ]] || usage
		AFTER=$2
		shift 2
		;;
	--outdir)
		[[ $# -ge 2 ]] || usage
		OUTDIR=$2
		shift 2
		;;
	*) usage ;;
	esac
done
[[ -n $ACCOUNT && -n $SPEC && -n $DOMAIN && -n $SUBJECT ]] || usage
[[ -r $SPEC ]] || die "spec not readable: $SPEC"
command -v jq >/dev/null || die "jq is required"
command -v go >/dev/null || die "go is required (reply_spec.go runs via go run)"
[[ $(jq 'length' "$SPEC") == 1 ]] || die "the spec must carry exactly one entry (one reply per wave)"

# /tmp staging: inboxclean cannot read under /home/lars, and the spec must
# have a unique per-wave name (SKILL.md "Rules earned the hard way").
stamp=$(date +%Y%m%d-%H%M%S)
cp "$REPO_SCRIPTS/gmail_drafts.sh" /tmp/gmail_drafts.sh
cp "$REPO_SCRIPTS/gmail_eml_export.sh" /tmp/gmail_eml_export.sh
spec_out=/tmp/gmail-drafts-spec-reply-$stamp.json
cp "$SPEC" "$spec_out"
chmod 644 "$spec_out"
[[ -n $OUTDIR ]] || OUTDIR=/tmp/gmail-reply-eml-$stamp

echo "== probe ($ACCOUNT)"
probe_out=$(sudo -u inboxclean /tmp/gmail_drafts.sh --account "$ACCOUNT" --probe)
mailbox=$(grep -o '^mailbox: [^ ]*' <<<"$probe_out" | awk '{print $2}')
[[ -n $mailbox ]] || die "probe printed no mailbox line: $probe_out"

echo "== export (from:$DOMAIN${AFTER:+ after:$AFTER}) into $OUTDIR"
query="from:$DOMAIN"
[[ -n $AFTER ]] && query="$query after:$AFTER"
sudo -u inboxclean /tmp/gmail_eml_export.sh --account "$ACCOUNT" --query "$query" --outdir "$OUTDIR"

echo "== spec rewrite (offline)"
go run "$REPO_SCRIPTS/reply_spec.go" "$OUTDIR" "$spec_out" "$mailbox" --from-domain "$DOMAIN" --subject "$SUBJECT"

echo "== stage"
sudo -u inboxclean /tmp/gmail_drafts.sh --account "$ACCOUNT" --spec "$spec_out"
