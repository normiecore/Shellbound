"""Says whether testers have the newest TestFlight build, how often each recent one crashed, and where. Changes nothing at Apple.

    python3 scripts/tester_crashes.py        run by the TestFlight and Tester crashes workflows

Apple counts every crash of a build, but gives a crash report only when a tester chose to send one. The log of a public
repository can be read by anyone. So this asks Apple for nothing about the tester or the phone, and prints only the build,
the day, what went wrong and where in the code.
"""
import json
import re
import urllib.error
import urllib.parse
import urllib.request

from check_apple_setup import BUNDLE, fail, token

BUILDS = 8  # How many of the newest builds to look at.
REPORTS = 10  # How many of the newest reports to open.
FRAMES = 12  # How many lines of the place it crashed in.


def usage(answer):
    """(crashes, sessions) of a build, added up over what Apple lists."""
    points = [p.get("values", {}) for group in answer.get("data", []) for p in group.get("dataPoints", [])]
    return tuple(sum(int(p.get(name) or 0) for p in points) for name in ("crashCount", "sessionCount"))


def newest(builds):
    """The newest build and how far Apple is with it. VALID and IN_BETA_TESTING mean that testers can install it."""
    if not builds["data"]:
        return "none"
    build = builds["data"][0]
    detail = (build.get("relationships", {}).get("buildBetaDetail", {}).get("data") or {}).get("id")
    team = next((d["attributes"].get("internalBuildState") for d in builds.get("included", []) if d["id"] == detail), "unknown")
    return f"{build['attributes']['version']}, processing {build['attributes'].get('processingState')}, for the team {team}"


def place(log):
    """What went wrong and the top of the thread it happened in, from Apple's report, which also holds much that is private."""
    what = [line.strip() for line in log.splitlines() if re.match(r"(Exception Type|Termination Reason):", line)]
    thread = re.search(r"^Thread \d+[^\n]* Crashed:[^\n]*\n((?:\d+ [^\n]*\n?)+)", log, re.M)
    frames = thread.group(1).splitlines()[:FRAMES] if thread else ["(the report does not say where)"]
    return what + [re.sub(r"\s+", " ", frame) for frame in frames]


def report(call):
    app = next((a for a in call("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"]
                if a["attributes"]["bundleId"] == BUNDLE), None) or fail("There is no app record yet.")
    query = {"filter[app]": app["id"], "sort": "-uploadedDate", "limit": BUILDS, "include": "buildBetaDetail",
             "fields[builds]": "version,processingState,buildBetaDetail", "fields[buildBetaDetails]": "internalBuildState"}
    builds = call("builds?" + urllib.parse.urlencode(query))
    names = {b["id"]: b["attributes"]["version"] for b in builds["data"]}
    print(f"Newest build: {newest(builds)}\n")
    crashed = 0
    for build, name in names.items():
        crashes, sessions = usage(call(f"builds/{build}/metrics/betaBuildUsages"))
        crashed += crashes
        print(f"Build {name}: {crashes} crash(es) in {sessions} session(s)")
    if crashed:
        print(f"::warning::Testers' newest {len(names)} builds crashed {crashed} time(s). See the log of this step.")
    query = {"sort": "-createdDate", "limit": REPORTS, "include": "build", "fields[builds]": "version",
             "fields[betaFeedbackCrashSubmissions]": "createdDate,build"}
    sent = call(f"apps/{app['id']}/betaFeedbackCrashSubmissions?" + urllib.parse.urlencode(query))
    names.update({b["id"]: b["attributes"]["version"] for b in sent.get("included", []) if b["type"] == "builds"})
    print(f"\nReports that testers sent, newest first: {len(sent['data'])}")
    for one in sent["data"]:
        build = (one.get("relationships", {}).get("build", {}).get("data") or {}).get("id")
        print(f"\nBuild {names.get(build, 'unknown')}, {one['attributes']['createdDate'][:10]}")
        log = call(f"betaFeedbackCrashSubmissions/{one['id']}/crashLog", missing={})
        for line in place(((log.get("data") or {}).get("attributes") or {}).get("logText") or ""):
            print("  " + line)


def apple():
    authorization = "Bearer " + token()

    def call(path, missing=None):
        request = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path,
                                         headers={"Authorization": authorization})
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if error.code == 404 and missing is not None:
                return missing
            fail(f"Apple refused {path.split('?')[0]} with {error.code}.")
    return call


if __name__ == "__main__":
    report(apple())
