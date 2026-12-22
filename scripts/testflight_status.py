"""Reports Apple's processing of recent builds and who can install them. Prints no tester details."""
import urllib.parse

from check_apple_setup import connect, fail, find_app


def main():
    call = connect()
    app = find_app(call)
    if not app:
        fail("There is no app record yet.")
    query = {"filter[app]": app, "sort": "-uploadedDate", "limit": 3, "include": "buildBetaDetail"}
    result = call("builds?" + urllib.parse.urlencode(query))
    details = {item["id"]: item["attributes"] for item in result.get("included", [])}
    if not result["data"]:
        print("Apple lists no builds yet. An upload can take a few minutes to appear.")
    for build in result["data"]:
        link = build["relationships"]["buildBetaDetail"].get("data") or {}
        state = details.get(link.get("id"), {}).get("internalBuildState", "unknown")
        about = build["attributes"]
        print(f"Build {about['version']}: processing {about['processingState']}, internal testing {state}")
    groups = call(f"apps/{app}/betaGroups")["data"]
    if not groups:
        print("There are no tester groups yet.")
    for group in groups:
        about = group["attributes"]
        testers = call(f"betaGroups/{group['id']}/betaTesters?limit=200")["data"]
        kind = "internal" if about["isInternalGroup"] else "external"
        print(f"Group '{about['name']}' ({kind}): {len(testers)} tester(s), "
              f"every build automatically: {bool(about.get('hasAccessToAllBuilds'))}")


if __name__ == "__main__":
    main()
