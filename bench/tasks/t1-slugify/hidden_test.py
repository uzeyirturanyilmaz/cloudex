import json, sys
sys.path.insert(0, sys.argv[1])
from text_utils import slugify

CASES = [
    (("Merhaba D\u00fcnya",), {}, "merhaba-dunya"),
    (("  \u0130STANBUL'da \u015ei\u015fli  ",), {}, "istanbul-da-sisli"),
    (("\u00c7a\u011fr\u0131 & G\u00f6k\u00e7e",), {}, "cagri-gokce"),
    (("Café déjà vu",), {}, "cafe-deja-vu"),
    (("I\u011fd\u0131r",), {}, "igdir"),
    (("\u00dc\u00d6\u00c7123",), {}, "uoc123"),
    (("a--b__c",), {}, "a-b-c"),
    (("---",), {}, "n-a"),
    (("",), {}, "n-a"),
    (("merhaba dunya",), {"max_len": 8}, "merhaba"),
    (("merhaba dunya nasilsin",), {"max_len": 10}, "merhaba-du"),
    (("\u0130\u0130\u0130",), {}, "iii"),
]

passed = 0
fails = []
for args, kw, want in CASES:
    try:
        got = slugify(*args, **kw)
        ok = got == want
    except Exception as e:
        got, ok = repr(e), False
    passed += ok
    if not ok:
        fails.append(f"{args!r} {kw} -> {got!r} (expected {want!r})")
print(json.dumps({"passed": passed, "total": len(CASES), "fails": fails[:5]}, ensure_ascii=False))
