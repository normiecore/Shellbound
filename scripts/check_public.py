"""Stops private things from reaching main, because anyone can read this repository. Run by the Check game workflow.

    python3 scripts/check_public.py BASE        looks at what was added since BASE, a commit or branch

It looks only at added lines and files. It prints where the trouble is and never the words themselves, since the log is
public too. It can't know people's names: a check on the computer where a commit is made looks for those.
"""
import re
import subprocess
import sys

FILES = re.compile(r"(^|/)(private|chats|screenshots|handover)/|WHERE-WE-ARE|DECISIONS\.md|START-HERE\.md"
                   r"|\.(p8|p12|pem|mobileprovision|jsonl|zip|bundle)$", re.I)
# Written so that this file does not look like what it searches for.
WORDS = {
    "a key": r"BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20}|github[_]pat[_][A-Za-z0-9]|sk[-]ant[-][A-Za-z0-9]",
    "a private link": r"claude\.ai/(code|artifact|public)/|\bcmsg[_][A-Za-z0-9]",
    "a personal email address": r"[A-Za-z0-9._%+-]+@(gmail|outlook|hotmail|icloud|me|live|yahoo)\.[a-z]",
}


def trouble(names, diff):
    """What looks private, as file:line and why."""
    out = [f"{name}: this kind of file is private" for name in names if FILES.search(name)]
    name, line, ahead = "", 0, False
    for text in diff.splitlines():
        if text.startswith("diff --git "):
            ahead = True  # Until the first @@, lines with +++ name the file. After it, they are what was added.
        elif ahead and text.startswith("+++ "):
            name = text[4:].removeprefix("b/")
        elif text.startswith("@@"):
            ahead, line = False, int(re.search(r"\+(\d+)", text).group(1))
        elif not ahead and text.startswith("+"):
            out += [f"{name}:{line}: looks like {what}" for what, pattern in WORDS.items() if re.search(pattern, text[1:])]
            line += 1
    return out


def git(*words):
    return subprocess.run(["git", "-c", "core.quotepath=off", *words], check=True, capture_output=True, encoding="utf-8", errors="replace").stdout


def main():
    base = sys.argv[1]
    found = trouble(git("diff", "--name-only", "--diff-filter=ACR", base, "HEAD").splitlines(),
                    git("diff", "--no-color", "--no-ext-diff", "-U0", "--diff-filter=ACMR", base, "HEAD"))
    for one in found:
        print("::error::" + one)
    if found:
        raise SystemExit("This repository is public. Take these out, and out of the branch's history too.")
    print("Nothing that looks private was added")


if __name__ == "__main__":
    main()
