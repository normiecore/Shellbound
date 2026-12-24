"""Stops a TestFlight build unless its code is on main and the Play test checks passed on that exact commit.

COMMIT is an earlier one on main to build in place of the newest. Only runs that a merge to main started count, so no
other commit can get through. Run by the TestFlight workflow, before any Mac time is used. It only reads. By hand, for any commit:

    GITHUB_REPOSITORY=normiecore/teacuptide GITHUB_REF=refs/heads/main GITHUB_SHA=... python3 scripts/check_tested.py
"""
import json
import os
import re
import urllib.request

CHECKS = "check.yml"


def fail(message):
    raise SystemExit("::error::" + message)


def verdict(ref, runs):
    """Why this commit can't be built, or nothing if it can. `runs` are its test runs on main, as GitHub lists them."""
    if ref != "refs/heads/main":
        return f"Builds are made from main, and this is {ref}. Merge it first, then run the workflow on main."
    if not runs:
        return "The tests have not run on this commit. Open Actions > Check game, wait for main's run, then start again."
    newest = max(runs, key=lambda run: run["id"])
    if newest["status"] != "completed":
        return f"The tests are still running. Wait until they pass, then start again: {newest['html_url']}"
    if newest["conclusion"] != "success":
        return f"The tests ended with {newest['conclusion']}, so nothing was built: {newest['html_url']}"
    return ""


def main():
    ref, sha = os.environ["GITHUB_REF"], os.environ.get("COMMIT") or os.environ["GITHUB_SHA"]
    if not re.fullmatch(r"[0-9a-f]{40}", sha):
        fail("Give the commit by its whole name, 40 letters and digits.")
    headers = {"Accept": "application/vnd.github+json"}
    if os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    request = urllib.request.Request(
        f"https://api.github.com/repos/{os.environ['GITHUB_REPOSITORY']}/actions/workflows/{CHECKS}/runs"
        f"?head_sha={sha}&branch=main&event=push&per_page=100", headers=headers)
    with urllib.request.urlopen(request, timeout=45) as response:
        runs = json.load(response)["workflow_runs"]
    why = verdict(ref, runs)
    if why:
        fail(why)
    print(f"The tests passed on {sha[:8]}")


if __name__ == "__main__":
    main()
