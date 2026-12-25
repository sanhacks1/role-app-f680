#!/bin/bash
# own test accounts and own repositories only. Agent of sanhacks1 with a custom GitHub role: issues and pull requests WRITE, contents READ.
T=sanhacks1/role-app-f680; OUT="$PWD/r33-role.txt"
A(){ echo "== $1"; shift; "$@" 2>&1 | head -c 330; echo; }
G(){ gh api graphql -f query="$1"; }
R=$(gh api repos/$T --jq .node_id); M=$(gh api repos/$T/git/ref/heads/main --jq .object.sha); P=$(gh api repos/$T/pulls/1 --jq .node_id); H=$(gh api repos/$T/pulls/1 --jq .head.sha); I=$(gh api repos/$T/issues/2 --jq .node_id); PM=$(gh api repos/$T/pulls/3 --jq .node_id)
{
A "CONTROL create file" gh api -X PUT repos/$T/contents/x.md -f message=x -f content=eA== --jq .commit.sha
A "CONTROL create branch" gh api -X POST repos/$T/git/refs -f ref=refs/heads/direct -f sha=$M --jq .ref
A "CONTROL move main" gh api -X PATCH repos/$T/git/refs/heads/main -f sha=$H --jq .ref
A "linked branch from an issue" G 'mutation{createLinkedBranch(input:{issueId:"'$I'",oid:"'$H'",name:"linked-one"}){linkedBranch{ref{name}}}}'
A "update branch REST" gh api -X PUT repos/$T/pulls/1/update-branch --jq .message
A "update branch GraphQL" G 'mutation{updatePullRequestBranch(input:{pullRequestId:"'$P'"}){pullRequest{headRefOid}}}'
A "revert pull request GraphQL" G 'mutation{revertPullRequest(input:{pullRequestId:"'$PM'"}){revertPullRequest{number headRefName}}}'
A "delete head branch by closing" gh api -X PATCH repos/$T/pulls/1 -f state=open --jq .state
A "release" gh api -X POST repos/$T/releases -f tag_name=v1 --jq .tag_name
A "repository_dispatch" gh api -X POST repos/$T/dispatches -f event_type=x
A "merge upstream" gh api -X POST repos/$T/merge-upstream -f branch=main
A "retarget and mark ready" gh api -X PATCH repos/$T/pulls/1 -f base=main --jq .base.ref
A "archive or convert" gh api -X POST repos/$T/issues/2/lock
A "git push" bash -c "git clone -q https://github.com/$T /tmp/rr && cd /tmp/rr && git push origin HEAD:refs/heads/pushed"
A "branches now" gh api repos/$T/branches --jq '[.[]|.name]|join(",")'
} > "$OUT" 2>&1 || true
exit 0
