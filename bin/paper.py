# for bin/printing and bin/scan: finds devices nearby, and writes small PDFs
import re, shutil, socket, subprocess, urllib.request
from concurrent.futures import ThreadPoolExecutor


class Problem(Exception):
    """something to tell the user"""


def ask(*words, timeout=6):
    try:
        return subprocess.run(words, capture_output=True, text=True, timeout=timeout, errors="replace").stdout
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return ""


def unescape(name):
    """Brother\\032DCP"""
    raw, at = b"", 0
    while at < len(name):
        if re.match(r"\\\d{3}", name[at:]):
            raw += bytes([int(name[at + 1:at + 4]) % 256])
            at += 4
        elif name[at] == "\\" and at + 1 < len(name):
            raw += name[at + 1].encode()
            at += 2
        else:
            raw += name[at].encode()
            at += 1
    return raw.decode(errors="replace")


def service(name, kind):
    text = ask("resolvectl", "service", name, kind, "local")
    m = re.search(r"local: (\S+?)\.?:(\d+) \[", text)
    if not m:
        return None
    txt = dict(line.strip().split("=", 1) for line in text.splitlines()[1:] if re.match(r"\s+[\w-]+=", line))
    return {"name": name, "host": m[1], "port": int(m[2]), "txt": txt}


def browse(*kinds):
    """{kind: what announces itself as this in the network}, for example _ipp._tcp. Asked through systemd-resolved, which the firewall lets hear the answers at home"""
    def names(kind):
        text = ask("resolvectl", "query", "-p", "mdns", "-t", "PTR", kind + ".local", timeout=2.5)   # no answer at all means nobody is there
        return [(kind, unescape(m[1])) for m in re.finditer(r"IN PTR (.+)\." + re.escape(kind) + r"\.local\b", text)]
    with ThreadPoolExecutor(8) as pool:
        found = sorted({n for some in pool.map(names, kinds) for n in some})[:40]
        answers = list(pool.map(lambda n: service(n[1], n[0]), found))
    return {k: [s for (kind, _), s in zip(found, answers) if s and kind == k] for k in kinds}


def usb_ports():
    """[(port, name)] of devices on USB that ipp-usb makes reachable like network ones"""
    out = []
    for port in range(60000, 60008):
        try:
            socket.create_connection(("127.0.0.1", port), 0.2).close()
        except OSError:
            continue
        title = "Printer on USB"
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{port}/eSCL/ScannerCapabilities", timeout=4) as answer:
                m = re.search(rb"MakeAndModel>([^<]+)<", answer.read(200000))
                title = m[1].decode(errors="replace") if m else title
        except OSError:
            pass
        out.append((port, title))
    return out


def installed(command):
    return shutil.which(command) is not None


def pdf(pages, path):
    """pages: [(width, height, what to draw, {name: (dictionary entries, bytes)})], sizes in 1/72 inch"""
    objects = [b"<< /Type /Catalog /Pages 2 0 R >>", b"", b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]

    def stream(head, data):
        objects.append(b"<< " + head.encode() + b" /Length %d >>\nstream\n" % len(data) + data + b"\nendstream")
        return len(objects)
    kids = []
    for width, height, draw, pictures in pages:
        names = " ".join(f"/{name} {stream(head, data)} 0 R" for name, (head, data) in pictures.items())
        content = stream("", draw.encode("latin-1", "replace"))
        objects.append(f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {width:.2f} {height:.2f}] /Contents {content} 0 R /Resources << /Font << /F1 3 0 R >> /XObject << {names} >> >> >>".encode())
        kids.append(len(objects))
    objects[1] = f"<< /Type /Pages /Count {len(kids)} /Kids [{' '.join(f'{k} 0 R' for k in kids)}] >>".encode()
    with open(path, "wb") as f:
        f.write(b"%PDF-1.5\n%\xe2\xe3\xcf\xd3\n")
        places = []
        for i, body in enumerate(objects, 1):
            places.append(f.tell())
            f.write(b"%d 0 obj\n" % i + body + b"\nendobj\n")
        table = f.tell()
        f.write(b"xref\n0 %d\n0000000000 65535 f \n" % (len(objects) + 1) + b"".join(b"%010d 00000 n \n" % p for p in places))
        f.write(b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objects) + 1, table))
