"""Takes icons out of a copy of https://github.com/game-icons/icons and makes them ours: no background, white, our file name.
Run from the root: python -I tools/fetch_icons.py <folder of the copy> name=author/original [...]
What is taken goes by hand into CREDITS.txt (CC BY 3.0)."""
import re, sys, pathlib

copy = pathlib.Path(sys.argv[1])
for pair in sys.argv[2:]:
    name, source = pair.split("=")
    text = (copy / (source + ".svg")).read_text(encoding="utf-8")
    paths = [d for d in re.findall(r'<path[^>]*?\sd="([^"]+)"', text) if d.replace(" ", "") not in ("M00h512v512H0z", "M00h512v512H0V0z")]
    assert paths, source
    body = "".join('<path fill="#fff" d="%s"/>' % d for d in paths)
    pathlib.Path("game/assets/icons/%s.svg" % name).write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">%s</svg>' % body, encoding="utf-8", newline="\n")
print(len(sys.argv) - 2, "icons")
