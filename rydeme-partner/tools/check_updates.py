"""One user-initiated GitHub request. No game, settings, profiles or automatic installation."""
from http.client import HTTPException
import json
import re
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from build import VERSION

REPO = "diskondire/RydeME-Partner"
PAGE = f"https://github.com/{REPO}/releases"


def version(tag, installed=False):
    match = re.fullmatch(r"v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})(?:-[Rr](\d{1,6}))?(-dev\.\d+)?",tag)
    if not match or (match[5] and not installed):
        raise ValueError("Not stable")
    return (*map(int,match.groups()[:3]),int(match[4] or 0),not match[5])


def check(fetch=urlopen, installed=VERSION):
    request = Request(f"https://api.github.com/repos/{REPO}/releases?per_page=100",
                      headers={"User-Agent":"RydeME-release-check"})
    try:
        with fetch(request,timeout=6) as response:
            data = response.read(2**20+1)
        if len(data)>2**20:
            return "Response too large"
        releases = json.loads(data)
        if not isinstance(releases,list):
            return "Invalid response"
        candidates, matches = [], []
        for item in releases:
            if not isinstance(item,dict) or not isinstance(item.get("tag_name"),str):
                return "Invalid response"
            if item.get("draft") is not False or item.get("prerelease") is not False:
                continue
            tag = item["tag_name"]
            try:
                candidate=(version(tag),tag)
                candidates.append(candidate)
                # Only explicit target statements, never guess from a higher tag.
                notes=item.get("body")
                if isinstance(notes,str) and re.search(
                    r"(?im)^(?:target|requires|compatible with)[: ]+GTA VI 1\.0\.2\.1 / VISE 0\.9\.8[ .]*$",notes):
                    matches.append(candidate)
            except ValueError:
                continue
        if not candidates:
            return "No recognized stable release"
        latest, tag = max(candidates)
        if latest <= version(installed,True):
            return f"Latest stable {tag}. No newer release."
        if matches and max(matches)[0]>version(installed,True):
            return f"Latest stable {tag}. Target match {max(matches)[1]}. Review notes and download manually."
        return f"Latest stable {tag}. Compatibility unconfirmed. Review the game and VISE requirements."
    except HTTPError as error:
        return "Rate or access limit" if error.code in (403,429) else "GitHub unavailable"
    except (ValueError,RecursionError):
        return "Invalid response"
    except (HTTPException,OSError):
        return "Offline or unreachable"


if __name__=="__main__":
    print("Installed source build",VERSION)
    print(check())
    print(PAGE)
