"""Print one Markdown guide for agents without skill discovery."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
ORDER = ("shared", "accessibility", "ios", "tablet", "watch", "mac", "web", "components", "studio",
         "liquid", "preflight", "report", "sources")


def render():
    sections = [
        "# Apple UI Design Skill",
        "Portable edition by Developr Studio. Apply the following instructions to the user's task. "
        "All reference chapters appear below. The local checker and component lab are separate "
        "[repository files](https://github.com/developrstudio-xyz/Apple-Design-Agent/tree/main/skills/apple-ui-design). "
        "If you cannot use them, explain the manual checks and report which tests remain unverified.",
    ]
    entry = (ROOT / "SKILL.md").read_text(encoding="utf-8").split("---", 2)[2]
    entry = entry.split("# Apple UI Design Skill", 1)[1]
    chapters = [entry] + [(ROOT / "references" / (name + ".md")).read_text(encoding="utf-8")
                          for name in ORDER]
    for chapter in chapters:
        # Remove file links in the offline copy while keeping primary sources.
        text = re.sub(r"\[([^\]]+)\]\((?!https?://)[^)]+\)", r"\1", chapter)
        if text.startswith("# "):
            text = re.sub(r"^(#+) ", r"#\1 ", text, flags=re.MULTILINE)
        sections.append(text.strip())
    sections.extend(["## License", (ROOT / "LICENSE").read_text(encoding="utf-8").strip()])
    return "\n\n".join(sections) + "\n"


if __name__ == "__main__":
    sys.stdout.buffer.write(render().encode("utf-8"))
