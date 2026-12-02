#!/usr/bin/env python3
"""Submit an Alt-F web UI form like a browser would, for scripted tests.

  altf-form.py [-n N] [-q] URL JAR [BUTTON] [name=value ...]

Loads the page at URL with the cookies in JAR (curl format, updated in place),
takes form number N (default: the first form with a submit button), fills every
field with its default (checked checkboxes/radios, selected options, textareas),
applies the name=value overrides (an empty value clears; 'name=' with a leading
'-' as in '-name' removes the field, like an unchecked checkbox), and posts it
with the submit button whose value is BUTTON. Prints the HTTP status, the
redirect location and the response body (-q: status and location only).
"""
import sys, urllib.error, urllib.parse, urllib.request
from html.parser import HTMLParser


class Forms(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.forms, self.cur, self.select, self.textarea = [], None, None, None

    def handle_starttag(self, tag, attrs):
        a = {k: (v if v is not None else "") for k, v in attrs}
        if tag == "form":
            self.cur = {"action": a.get("action", ""), "method": a.get("method", "get").lower(),
                        "fields": [], "buttons": []}
            self.forms.append(self.cur)
        elif self.cur is None:
            return
        elif tag in ("input", "button"):
            t = a.get("type", "text" if tag == "input" else "submit").lower()
            name = a.get("name")
            if t in ("submit", "image"):
                self.cur["buttons"].append((name, a.get("value", "")))
            elif not name or t in ("reset", "file", "button"):
                return
            elif t in ("checkbox", "radio"):
                if "checked" in a:
                    self.cur["fields"].append([name, a.get("value", "on")])
            else:
                self.cur["fields"].append([name, a.get("value", "")])
        elif tag == "select" and a.get("name"):
            self.select = {"name": a["name"], "opt": None}
        elif tag == "option" and self.select is not None:
            # without a value attribute the option's text is its value
            self.select["opt"] = {"value": a.get("value"), "text": "", "selected": "selected" in a}
            self.select.setdefault("opts", []).append(self.select["opt"])
        elif tag == "textarea" and a.get("name"):
            self.textarea = [a["name"], ""]

    def handle_data(self, data):
        if self.select is not None and self.select.get("opt") is not None:
            self.select["opt"]["text"] += data
        if self.textarea is not None:
            self.textarea[1] += data

    def handle_endtag(self, tag):
        if tag == "option" and self.select is not None:
            self.select["opt"] = None
        elif tag == "select" and self.select is not None and self.cur is not None:
            opts = self.select.get("opts", [])
            sel = [o for o in opts if o["selected"]] or opts[:1]
            if sel:
                o = sel[-1]
                v = o["value"] if o["value"] is not None else o["text"].strip()
                self.cur["fields"].append([self.select["name"], v])
            self.select = None
        elif tag == "textarea" and self.textarea is not None and self.cur is not None:
            self.cur["fields"].append(self.textarea)
            self.textarea = None
        elif tag == "form":
            self.cur = None


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def main():
    args, n, quiet = sys.argv[1:], None, False
    while args and args[0].startswith("-") and args[0] in ("-n", "-q"):
        if args[0] == "-n":
            n = int(args[1]); args = args[2:]
        else:
            quiet = True; args = args[1:]
    url, jarf, rest = args[0], args[1], args[2:]
    button = rest.pop(0) if rest and "=" not in rest[0] and not rest[0].startswith("-") else None

    # the session cookie from the curl jar (session cookies there have expiry 0,
    # which python's cookiejar treats as expired, so send it by hand)
    cookie = ""
    with open(jarf) as fh:
        for l in fh:
            f = l.rstrip("\n").split("\t")
            if len(f) == 7 and f[5] == "ALTFID":
                cookie = "ALTFID=" + f[6]
    op = urllib.request.build_opener(NoRedirect)
    op.addheaders = [("Cookie", cookie)]
    page = op.open(url, timeout=120).read().decode("utf-8", "replace")
    p = Forms(); p.feed(page)
    forms = [f for f in p.forms if f["buttons"]] if n is None else [p.forms[n]]
    if not forms:
        sys.exit("no form with a submit button at " + url)
    f = forms[0]
    # BUTTON is the button's value, or "@name" for the button with that name
    def is_btn(b):
        return b[0] == button[1:] if button.startswith("@") else b[1] == button
    if button is not None:
        cands = [f2 for f2 in ([f] + p.forms) if any(is_btn(b) for b in f2["buttons"])]
        if not cands:
            sys.exit("no submit button '%s'; buttons: %s" % (button, [b for f2 in p.forms for b in f2["buttons"]]))
        f = cands[0]
    fields = [list(x) for x in f["fields"]]
    for o in rest:
        if o.startswith("-"):
            fields = [x for x in fields if x[0] != o[1:]]
            continue
        k, v = o.split("=", 1)
        found = False
        for x in fields:
            if x[0] == k:
                x[1] = v; found = True
        if not found:
            fields.append([k, v])
    b = [x for x in f["buttons"] if is_btn(x)] if button is not None else f["buttons"][:1]
    if b and b[0][0]:
        fields.append([b[0][0], b[0][1]])
    data = urllib.parse.urlencode([tuple(x) for x in fields]).encode()
    action = urllib.parse.urljoin(url, f["action"])
    req = urllib.request.Request(action, data=data if f["method"] == "post" else None)
    if f["method"] != "post":
        req = urllib.request.Request(action + "?" + data.decode())
    try:
        r = op.open(req, timeout=3600)
        code, loc, body = r.status, r.headers.get("Location", ""), r.read()
    except urllib.error.HTTPError as e:
        code, loc, body = e.code, e.headers.get("Location", ""), e.read()
    print("HTTP %s %s" % (code, loc))
    if not quiet:
        sys.stdout.write(body.decode("utf-8", "replace"))


if __name__ == "__main__":
    main()
