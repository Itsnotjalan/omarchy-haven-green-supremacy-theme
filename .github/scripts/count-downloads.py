"""Keeps a lasting total of downloads, which GitHub itself forgets after 14 days.

It reads the daily clone counts, stores them on the `stats` branch and writes the
badge shown at the top of the README. Only numbers are kept: GitHub never says
who downloaded. It talks to the API alone, never clones, so it does not count itself.
"""
import base64, json, os, sys, urllib.error, urllib.request

REPO = os.environ["GITHUB_REPOSITORY"]
API = "https://api.github.com/repos/" + REPO
BRANCH = "stats"


def call(method, path, token, body=None):
    request = urllib.request.Request(API + path, method=method, data=None if body is None else json.dumps(body).encode())
    request.add_header("Authorization", "Bearer " + token)
    request.add_header("Accept", "application/vnd.github+json")
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        sys.exit(f"{method} {path}: {error.code} {error.read().decode()[:300]}")


def merge(days, clones):
    # Today's numbers are still growing, so a day seen again keeps its highest count.
    for day in clones:
        date = day["timestamp"][:10]
        old = days.get(date, {"count": 0, "uniques": 0})
        days[date] = {"count": max(old["count"], day["count"]), "uniques": max(old["uniques"], day["uniques"])}
    return days


def badge(days):
    # Each computer counts once a day: a fair guess at downloads, not at people.
    total = sum(day["uniques"] for day in days.values())
    return {"schemaVersion": 1, "label": "downloads", "message": f"{total:,}".replace(",", " "), "color": "6fd863"}


def main():
    traffic = os.environ.get("TRAFFIC_TOKEN", "").strip()
    token = os.environ["GITHUB_TOKEN"]
    if not traffic:
        sys.exit("The TRAFFIC_TOKEN secret is missing: see the comment at the top of the workflow.")
    if not traffic.isascii() or " " in traffic:
        sys.exit("The TRAFFIC_TOKEN secret is not a token: something else was pasted with it. Set it again.")
    clones = call("GET", "/traffic/clones?per=day", traffic)["clones"]

    if call("GET", f"/branches/{BRANCH}", token) is None:
        main_sha = call("GET", "/git/ref/heads/" + call("GET", "", token)["default_branch"], token)["object"]["sha"]
        call("POST", "/git/refs", token, {"ref": "refs/heads/" + BRANCH, "sha": main_sha})

    stored = call("GET", f"/contents/downloads.json?ref={BRANCH}", token)
    days = json.loads(base64.b64decode(stored["content"])) if stored else {}
    days = merge(days, clones)

    for name, content in (("downloads.json", days), ("badge.json", badge(days))):
        old = call("GET", f"/contents/{name}?ref={BRANCH}", token)
        text = json.dumps(content, indent=1, sort_keys=True) + "\n"
        if old and base64.b64decode(old["content"]).decode() == text:
            continue
        body = {"message": "Count downloads", "branch": BRANCH, "content": base64.b64encode(text.encode()).decode()}
        if old:
            body["sha"] = old["sha"]
        call("PUT", f"/contents/{name}", token, body)
    print(badge(days)["message"], "downloads")


if __name__ == "__main__":
    main()
